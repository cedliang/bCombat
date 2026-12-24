# The first seconds of contact

[Research queue](README.md#current-gameplay-investigations) · 23 December 2026 · **Reviewed and extended the same day** on `claude/first_contact_review`, build v1.29 (`67a037c`) unmodified · The study under review: `claude/first_contact` from `c1302e7` (bCombat 1.28), [below](#the-studys-answer-as-corrected) with its corrections marked · Arma 3 2.22.154089 Linux x64 dedicated, CBA 3.20.0.261124 · [Benchmark](../../tools/test_harness/bcombat_test.VR/bench/bench_first_contact.sqf) · [Arms probe](probes/first_contact/arms/run.py)

## What the maintainer should know

**What a player sees.** A bCombat squad caught walking at 200 m goes flat or breaks for the nearest low wall within a few seconds, mostly before it knows where the fire comes from. For ten seconds it fires half as much as Arma's own soldiers would (2.3 rounds a man against 4.6 to 4.8). Against an enemy it cannot beat this pays: half as many of its men die in the first twenty seconds. Against one it can beat, the fight takes much longer, because much of the squad lies flat behind the wall and cannot see over it. In 60 s it clears a three-man ambush in 47 to 52% of fights. With **Reactive Cover** off it does so in 77 to 83% and loses no more men.

| Finding | Fault or design | How sure | What I would try next |
| --- | --- | --- | --- |
| **"Enable bCombat" off is not Arma.** Soldiers still run bCombat's fallback, which halts them for 4 to 8 s to shoot. They fire a fifth more than Arma's and hit half as often again. The same goes for sides or groups a mission leaves out | **Fault.** The setting's description says it disables all bCombat infantry behaviour | Measured at 30 and 60 fps, 288 squads each way; cause isolated | One condition in [one function](#the-smallest-change-that-would-make-off-mean-arma), and the same for the gesture |
| **Under fire a soldier lies down before he has looked.** That costs 1.7 rounds a man in ten seconds, more than a second on the first shot, and 2.7 rounds a man in smoke | **Design, and it costs something.** It saves few hits: 0.09 ±0.06 a man in 20 s | Measured at both rates; in smoke at 30 fps only | Crouch and face the sound first. Go flat when hit, when rounds land very close, or once he knows the shooter |
| **Reactive Cover at 200 m behind a low wall costs kills**: 0.7 (0.6 to 0.8) of three in 60 s, for no fewer dead | **Design, and it costs something.** The cost is the hold: 12 s of each minute lying still with no sight of the enemy, against 2 s without | Measured at 30 and 60 fps, 240 squads each way. Why the hold stays blind is inferred | Leave the move alone and look at the hold. A soldier in hold may rise to fire only after [seconds of quiet](#does-reactive-cover-cost-kills), and under steady fire the quiet never comes |
| **At rest bCombat's soldiers do not fire more slowly.** They start later and then fire alike | The study's claim is **withdrawn** | Measured at both rates; nothing left unexplained | Nothing |
| **Benchmarks run with 0.2 s bursts, not the shipped 1.5 s** | **Fault in the harness.** It made [no measurable difference](#the-02-s-burst) here | Measured in three scenes | [Proposal](#where-benchmarks-should-get-the-shipped-defaults), not built |

Two of these bear on the standing wish for restraint in YELLOW and aggression in RED. Every squad here fought in YELLOW. Lying down at once and waiting for quiet behind a wall are the same in both modes (*read in code*: neither `bcombat_fnc_stance_set` nor the quiet rule in `lib/initiative.sqf` asks for the combat mode). The mode is therefore a natural place to let a squad in RED stay up and shoot, if the two are meant to differ.

**What this rests on.** Flat ground, one kind of wall (0.78 m), one enemy (three riflemen who hold their ground), one distance for most of it. Rounds and hits are per soldier in the seconds after the ambushers' first round. ± is one standard error over missions.

## What a switched-off bCombat does

**Added 23 December, v1.29 (`67a037c`), unmodified. Set A of the [arms runs](#how-the-review-measured-it): 40 missions at each frame rate.**

Arma gives its soldiers no scripted danger handling. `CAManBase` has `fsmDanger = "-"` (read in the game's `characters_f` config, and printed by the missions with no mod loaded: `B_Soldier_F=-`). bCombat's [`config.cpp`](../../addons/main/config.cpp) puts its own [`danger.fsm`](../../addons/main/fsm/danger.fsm) on every soldier in the game, and a config entry cannot be switched by a setting. Its first state, `Reacting_on_danger`, asks whether bCombat runs this soldier. If not, the soldier gets what the file calls the vanilla fallback. That is a copy of an older Arma danger FSM. The game still ships the original (`A3\characters_f\scripts\danger.fsm`) and no longer assigns it to any soldier. The fallback gives two orders: a freeze gesture (`Signal_enemy`, a 30% chance, at most every 25 s) and a stop (`Stop_to_fire`): `forceSpeed 0` for 4 to 8 s when the engine reports that he can fire (danger cause 8).

| State | Danger handling | What else bCombat does to him |
| --- | --- | --- |
| No mod loaded | Arma's own, in the engine | Nothing |
| bCombat on | bCombat's | Everything |
| **Enable bCombat off** | Fallback: gesture and stop | Nothing. He is never set up (`bcombat_fnc_on_unit_init_post`) |
| Left out by the allowed sides, groups or units | Fallback | He is still set up, which writes his aiming accuracy and spotting distance back at their own values. No orders |
| Captive, fleeing, unconscious, or controlled by Zeus | Fallback; the stop also asks that he is conscious and on foot | bCombat gives back what it held |
| Beyond the detail distance (1,250 m from the nearest player), or on a server with nobody connected | Fallback | When a round *hits* him: suppression, stance and the return-fire task still run (`bcombat_fnc_eh_hit`) |

*Read in code: `Reacting_on_danger` in `danger.fsm`; `bcombat_fnc_is_ai_unit`, `bcombat_fnc_in_scope` and `bcombat_fnc_is_in_detail_range` in `lib/predicates.sqf`; `bcombat_fnc_danger_fallback_may_stop` in `lib/fsm.sqf`.*

**Measured, `cover_200`, first ten seconds.** Mean ± standard error over missions. The arms inside one mission share its ground and load. The last two rows are missions of their own.

| | Squads | Rounds per soldier, 30 fps | 60 fps | Stopped by the fallback, s | Enemy hit, per squad | Hits taken, per soldier |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Arma's danger handling, bCombat loaded | 192 | 4.61 ±0.11 | 4.79 ±0.13 | 0 | 3.1 / 3.4 | 0.83 / 0.83 |
| Left out of bCombat | 192 | 5.16 ±0.12 | 5.25 ±0.16 | 3.6 / 3.6 | 4.6 / 4.5 | 0.86 / 0.85 |
| The same without the stop | 96 | 4.45 ±0.19 | 4.34 ±0.11 | 0 | 2.1 / 3.5 | 0.86 / 0.94 |
| Beyond the detail distance | 96 | 5.37 ±0.17 | 5.38 ±0.20 | 3.9 / 4.2 | 5.0 / 5.2 | 0.78 / 0.82 |
| bCombat on | 192 | 2.31 ±0.10 | 2.38 ±0.14 | — | 1.8 / 1.9 | 0.54 / 0.60 |
| **No mod loaded** | 288 | **4.84 ±0.13** | **4.60 ±0.13** | 0 | 3.3 / 3.2 | 0.82 / 0.78 |
| **Enable bCombat off** | 288 | **5.76 ±0.09** | **5.47 ±0.10** | 3.9 / 4.0 | 5.2 / 4.6 | 0.84 / 0.85 |

- **Off is not Arma.** With the setting off, soldiers fire 0.92 ±0.16 more rounds in ten seconds than with no mod at 30 fps and 0.87 ±0.16 more at 60: about a fifth more, at both frame rates. They hit the ambushers half as often again. By 20 s the lead is 1.2 and 1.1 rounds.
- **The stop is the cause.** Taking it out takes back 0.72 ±0.24 and 0.91 ±0.23 rounds, which is all of the difference inside those missions. A stopped soldier does not shoot faster. He shoots at Arma's rate (0.97 to 1.04 rounds a second against 0.97 to 0.99) and spends half a second to a second more standing where he can.
- **What it looks like:** on contact, some soldiers of a squad that bCombat is supposed to leave alone halt for four to eight seconds in the open and shoot, although they are walking under a move order. They were hit no more often for it in ten seconds.
- **It is not a rate-of-fire fault.** I looked for one, because the study described the fallback as slower at rest. There is none. A soldier who is still, knows his enemy and sees him fires 0.97 and 1.00 rounds a second when left out, 0.93 and 0.91 beyond the detail distance, and 0.99 and 0.98 on Arma's own handling (30 and 60 fps).

**Against the criteria written beforehand.** Squads on Arma's danger handling inside mixed missions match the missions with no mod loaded at both rates (1.3 and 1.0 standard errors), so they stand for Arma. The left-out squads do *not* match the missions with the setting off at 30 fps: 5.16 against 5.76, four standard errors. At 60 they do (5.25 against 5.47). Inside mixed missions the difference from Arma is therefore 0.56 ±0.17 and 0.46 ±0.20, which passes the three-error criterion at 30 fps and misses it at 60 (2.4). Pooled over the two it is 0.51 ±0.13. The separate missions pass at both (5.8 and 5.3). So the direction and the cause are settled, and the size is between half a round and one. I did not find what lowers the left-out squads inside a mixed mission.

### The smallest change that would make "off" mean Arma

*Described, not made.* The FSM entry has to stay, because bCombat needs it when it is on. What can change is what the FSM does for a soldier who is out of scope:

1. `bcombat_fnc_danger_fallback_may_stop` (`lib/fsm.sqf`) returns false unless `bcombat_fnc_in_scope` is true. That covers the setting and the allowed lists in one line. The stop stays for a soldier beyond the detail distance, where the setting's description promises lighter checks, not Arma.
2. The gesture in `Signal_enemy` gets the same condition. It costs no measurable fire (squads without the stop but with the gesture fired 0.30 ±0.15 rounds fewer than Arma's in set A and 0.03 ±0.15 more in set C), but Arma's soldiers do not make it.

The arm "without the stop" behaves as change 1 would, so its rows above are what the change gives. A test for it: a soldier left out of bCombat and one with the setting off, both in contact, never get `forceSpeed 0`.

### Has the fallback itself a fault?

For soldiers it is meant for (beyond the detail distance, nobody connected) it works as built: it makes them stop and shoot. Three things in it look wrong. All three are *read in code* and none was seen in a run:

- **A fleeing soldier can be stopped.** `bcombat_fnc_is_ai_unit` is false while a soldier flees, so with bCombat on and at its defaults he falls to the fallback, and `bcombat_fnc_danger_fallback_may_stop` does not ask whether he is fleeing. He would stand still for 4 to 8 s in the middle of running away. I tried twice to make squads flee in the probe, the second time with half of each squad killed at contact and courage at 0. No soldier fled in four missions, so this is *verify*.
- **The stop does not notice orders.** It ends by the clock. A move order given during the stop waits up to 8 s.
- **It can undo a mission's stop.** `Continue_after_stop` sets `forceSpeed -1` if the forced speed is 0. A mission that gives `forceSpeed 0` during those seconds loses it.

## Where the rounds at rest go

**Added 23 December, v1.29, Reactive Cover off so that every squad stays where it was caught. Set C of the [arms runs](#how-the-review-measured-it), 40 missions at each frame rate, about 130 squads an arm and 260 on bCombat.**

**Withdrawn: "bCombat soldiers at rest fire under half as fast as Arma's."** The study counted a soldier as standing still only when he had no bCombat task, and a bCombat soldier who is firing usually has one, the fire task. Counted by what he can do (stationary, knows his enemy, sees him), a bCombat soldier fires 0.85 rounds a second against Arma's 0.98 at 30 fps, and 0.87 against 0.96 at 60. Once he is lying down he fires as fast as an Arma soldier lying down.

**What is real is a late start.** In the first ten seconds bCombat fires 0.96 ±0.25 rounds fewer per soldier than Arma at 30 fps and 0.57 ±0.19 at 60, out of 4.8 and 4.5. Almost all of it is lost in the first six seconds. From then on they fire alike, and by 20 s bCombat has nearly caught up (0.31 ±0.25 rounds behind, both rates).

One thing was taken out of bCombat at a time, for whole squads. The share is what the squad gets back, as part of the gap. Shares do not add to 100%, because two of bCombat's own habits pull in opposite directions.

| Taken out | Rounds given back, 30 fps | 60 fps | Share of the gap, both rates | Verdict |
| --- | ---: | ---: | ---: | --- |
| Its stance orders | +1.70 ±0.22 | +1.66 ±0.18 | 220% ±19% | **The cause** |
| The suppression level (and so the stance orders) | +1.71 ±0.21 | +1.81 ±0.22 | 230% ±20% | The same cause, one step earlier |
| Fire tasks and suppressive bursts | −0.63 ±0.15 | −0.75 ±0.18 | −90% ±15% | They *add* rounds |
| The skill a suppressed soldier loses | +0.02 ±0.23 | +0.11 ±0.20 | 8% ±20% | Nothing measurable |
| The switch to COMBAT | +0.13 ±0.21 | −0.23 ±0.22 | −7% ±20% | Nothing measurable |
| 1.5 s bursts (0.2 s instead) | −0.10 ±0.21 | +0.05 ±0.23 | −3% ±20% | Nothing measurable |
| All of these, tasks and reveals | +0.84 ±0.23 | +0.88 ±0.21 | 113% ±20% | Level with Arma |

**Nothing is left unexplained.** With all of it taken out, bCombat's squads fire as much as Arma's: 0.11 ±0.27 fewer at 30 fps, 0.31 ±0.25 more at 60.

**How the rounds are lost**, medians from the ambushers' first round (30 fps, 263 squads on bCombat and 132 in each other column; at 60 fps every figure is within 0.5 s of these and in the same order):

| | bCombat | Without its stance orders | Arma |
| --- | ---: | ---: | ---: |
| First round passes close | 1.5 s | 1.5 s | 1.5 s |
| Told to lie down | 1.6 s | — | — |
| Lying down within 6 s | 91% | 37% | 25% |
| Knows who is shooting | 3.3 s | 3.3 s | 2.8 s |
| First shot | 5.7 s | 4.4 s | 4.5 s |

The first round to pass opens bCombat's suppression window for five to ten seconds, and `bcombat_fnc_stance_set` answers with *Down* for as long as the window is open, unless his muzzle would be blocked. That happens a tenth of a second after the round and almost two seconds before he knows who is shooting. Two soldiers in three then learn where the enemy is while already lying down, with the weapon 34° off, and 15% of those cannot see him from there. They need 2.1 s from knowing to the first shot. Arma's standing soldier needs 1.2 s, though his weapon is further off (48°). He goes to ground after he has fired. *Measured, except the reading of the code (`lib/suppression.sqf`, `bcombat_fnc_stance_set`), which the arm without stance orders confirms.*

- **Suppressed skill** is not a cause. Holding a soldier's aiming accuracy at its normal value changed the rounds by 0.06 ±0.15 a soldier. The [stored-skill fault](#handoff) that another branch is fixing is present here too (the stored normal value was lowered in 2 to 6% of samples from the tenth second on) and costs no rounds in this scene. It may still cost hits; this run was not built to see that.
- **The suppression level** is a cause only through the stance. Without a level there is no window, so no order to lie down: the two arms give back the same.
- **bCombat's own fire tasks and bursts are worth having.** Without them the squad fires 0.69 ±0.11 rounds fewer in ten seconds and about two fewer in twenty, and hits less.
- **Knowledge** is not a cause. bCombat's soldiers know the shooter half a second later at 30 fps and a quarter of a second later at 60, and those without the stance orders, who know no sooner, fire first.
- **The switch to COMBAT** costs nothing measurable.

**What it buys.** Compared with the same squad left to stand, lying down at once cost 2.7 ±0.3 rounds a soldier in twenty seconds and 2.0 ±0.5 hits on the enemy a squad, and saved 0.09 ±0.06 hits taken and 0.03 ±0.01 deaths a soldier (both rates). It is the design working: a man under fire goes to ground. The bill is that he does it before he has looked.

### In smoke

**The largest gap of all is where nobody can be seen, and it has the same two causes.** `hidden_120`: the ambushers are 120 m away behind smoke and fire bursts at the squad. Two runs, 28 missions at 30 fps, 14 of them with Reactive Cover switched off for some squads.

| Rounds per soldier fired with no enemy in sight | First 10 s | First 20 s |
| --- | ---: | ---: |
| Arma | 6.6 | 13.2 |
| bCombat | 3.1 | 5.5 |
| bCombat, Reactive Cover off | 4.9 | 10.3 |
| bCombat, Reactive Cover off, no stance orders | 7.6 | 15.3 |
| bCombat, Reactive Cover off, no fire tasks or bursts | 4.9 | 10.7 |
| bCombat, Reactive Cover off, no switch to COMBAT | 4.9 | 9.0 |
| bCombat, Reactive Cover off, 0.2 s bursts | 4.8 | 10.7 |

*Second run, 62 to 64 squads a row. The first run gives 6.8 against 3.2 and 13.9 against 5.6.* Of the 7.7 ±0.5 rounds missing in 20 s, the cover move and hold take 4.9 ±0.6, and with those gone lying down takes 5.0 ±0.5. Together that is more than all of it. Nothing else moves the figure. The ambushers feel it: bCombat puts 28 rounds close past them in 20 s against Arma's 79, and their suppression averages 0.06 against 0.25. In return bCombat's soldiers take fewer hits (0.40 ±0.07 fewer each, both runs) and die less (0.06 ±0.02 fewer, about one man in three squads). One frame rate, so a lead and not a finding to build on.

## Does Reactive Cover cost kills

**Added 23 December. It does, at 200 m behind a low wall.** `cover_200_lethal`: as `cover_200`, but the three ambushers can die, and the fight runs for 60 s. The setting was switched for one squad at a time, so squads with it on and off fight in the same missions. 40 missions at each frame rate, 240 squads an arm (120 for the last two rows).

| | Ambushers killed by 10 / 30 / 60 s, of 3, 30 fps | 60 fps | Cleared in 60 s, 30 / 60 fps | Dead in 60 s, of 6, 30 / 60 fps | Hits taken per soldier, 30 / 60 fps |
| --- | --- | --- | --- | --- | --- |
| bCombat | 0.2 / 1.0 / **1.85** | 0.2 / 1.0 / **1.89** | 47 / 52% | 1.4 / 1.3 | 1.34 / 1.31 |
| bCombat, Reactive Cover off | 0.3 / 2.0 / **2.54** | 0.3 / 2.0 / **2.63** | 77 / 83% | 1.3 / 1.2 | 1.53 / 1.43 |
| Arma | 0.3 / 2.3 / **2.77** | 0.4 / 2.2 / **2.66** | 89 / 85% | 1.4 / 1.5 | 1.41 / 1.48 |
| bCombat without stance orders | 0.3 / 1.2 / 2.02 | 0.2 / 1.3 / 1.91 | 56 / 55% | 1.3 / 1.5 | 1.36 / 1.50 |
| bCombat, neither | 0.5 / 2.3 / 2.67 | 0.5 / 2.6 / 2.87 | 86 / 93% | 1.4 / 1.2 | 1.47 / 1.27 |

- **Kills.** Without Reactive Cover the squad kills 0.69 ±0.09 more ambushers in 60 s at 30 fps and 0.74 ±0.10 more at 60. The study's three bodies of evidence said "between none and one"; with order, ground and load shared it is 0.71 ±0.07, a 95% interval of 0.6 to 0.8. By 30 s it is a whole ambusher (1.03 ±0.06), and three squads in ten that clear the ambush without Reactive Cover do not clear it with it.
- **Lives.** The same number die (−0.02 ±0.01 and −0.01 ±0.02 deaths a soldier more with it off). Its soldiers do take fewer hits (0.19 ±0.07 and 0.13 ±0.11 fewer each), which is the shelter working, but over a minute the longer fight uses that up: the ambushers get off 100 rounds instead of 76 to 79.
- **Where the time goes.** Not in the move. In a minute a soldier with Reactive Cover on lies or kneels still for 12.3 s knowing of an enemy he cannot see, against 1.6 to 1.9 s with it off, at both frame rates. For 85% of that time he is flat, and for four fifths of it he has no bCombat task. In 77% of it a round had passed close within the last 3 s. That is the catch: **a soldier in hold may rise to fire only after a lull** (`lib/initiative.sqf`: 3 to 9 s without a shot, a near round or a task, 6 s for a steady soldier; 2 s at the first look after landing; and only with his suppression below 30 to 60), and the enemy he has stopped shooting at does not give him one. His suppression is moderate for all but a seventh of that time (65 or less, the level up to which bCombat lets a soldier who is already firing stay up). *The times are measured. That this rule is what holds him down is inferred from the two together; an arm without it would show it.*
- **Lying down at once** matters less over a minute than in the first ten seconds. Without its stance orders a squad kills 0.15 to 0.20 more in the first ten seconds, and by 60 s the difference is 0.09 ±0.10 with Reactive Cover on and 0.19 ±0.06 with it off (both rates). With neither habit the squad does as well as Arma's.

**So: Reactive Cover costs kills here, by the rule set beforehand, at both frame rates (7.7 and 7.8 standard errors). It does not save lives.** It is not a fault, because each step does what it was built for. The scene is the worst case for it: a wall a man lying down cannot shoot over, and an enemy who never moves and never stops firing. Against ambushers who could not be hurt, the same habits lost bCombat half as many men as Arma in 20 s.

## The 0.2 s burst

**Added 23 December.** Every harness mission forces suppressive bursts of 0.2 s, and 1.5 s ships. Both were run side by side in the same missions. The difference is 0.2 s minus 1.5 s, per soldier except where noted.

| | Rounds fired, 10 s | Rounds with no enemy in sight, 10 s | 20 s | Rounds passing close to the ambushers, per squad, 20 s | Their suppression (0 to 1), 20 s |
| --- | ---: | ---: | ---: | ---: | ---: |
| `cover_200`, 30 and 60 fps (384 squads on 1.5 s, 192 on 0.2 s) | 2.35, +0.05 ±0.15 | 0.19, −0.05 ±0.03 | −0.10 ±0.05 | −0.0 ±1.3 | −0.003 ±0.004 |
| The same, Reactive Cover off (526 and 260) | 3.85, −0.02 ±0.15 | 0.07, −0.01 ±0.02 | −0.03 ±0.05 | +0.2 ±1.4 | −0.001 ±0.005 |
| `hidden_120` (smoke), 30 fps (202 and 101) | 3.26, −0.23 ±0.24 | 3.23, −0.24 ±0.24 | −0.76 ±0.47 of 5.62 | −3.8 ±3.0 of 30 | −0.009 ±0.008 of 0.07 |
| The same, Reactive Cover off (64 and 62) | 4.91, −0.12 ±0.28 | 4.88, −0.13 ±0.28 | +0.20 ±0.51 of 10.3 | +0.2 ±3.2 of 59 | −0.00 ±0.01 of 0.13 |

**No measurable difference by the rule set beforehand (2.5 standard errors), in any scene or measure.** The largest effects these runs leave open are about a quarter fewer rounds out of sight in smoke. The setting rarely gets to act: a soldier starts 0.2 to 0.5 bursts in a whole scene where he can see the enemy and 1.3 in smoke. A benchmark made with 0.2 s is not wrong on this account. One that stages many bursts (covering fire) should still say which value it used.

## Where benchmarks should get the shipped defaults

*A proposal. Nothing here is built, and neither the harness nor `cba_settings.sqf` changed on this branch.*

**The fault.** Every mission the harness packs carries [`cba_settings.sqf`](../../tools/test_harness/bcombat_test.VR/cba_settings.sqf) with one line, `force bcombat_suppressive_fire_duration_infantry = 0.2;`. The shipped default is 1.5 s. `test_settings_init` needs a forced value to prove that a mission's setting reaches the array the code reads. Every `ab` benchmark since `4166325` has inherited it, and no report prints it. [Benchmark reliability](benchmark_reliability.md) mentions the line; the tables made with it do not.

**What I would do**, in this order:

1. **Pack benchmarks without the line.** `pack_pbo` already takes overrides (the shards use one for their manifest). `ab` passes `{"cba_settings.sqf": b""}` for every benchmark mission. The self-test, the full suite and any shard that holds `test_settings_init` keep the file. No benchmark needs to know.
2. **Make every benchmark say what it changed.** At the start of each scenario, after its own setup, the shared helper prints one line with every `bcombat_*` setting whose value differs from `cba_settings_default`, and the report puts it under the scenario's name. "None" is printed too. That catches the next one, whoever adds it.
3. **Fail on the ones nobody declared.** A benchmark lists the settings it means to change, next to its description. A difference it did not list is a fixture failure. I would add this only after 2 has run for a while, because most benchmarks would fail it today.

The alternative is to have `init.sqf` put the default back after `test_settings_init` has read the array. It is one file instead of two, but the benchmark then depends on the order of two scripts, which is how this went unnoticed.

**What the test mission and the scenes change today without saying so in their reports** (*read in the scripts*; settings a test sets for itself are left out):

| Setting (shipped) | Set to | Where |
| --- | --- | --- |
| Suppressive burst (1.5 s) | 0.2 s | Every mission the harness packs |
| Detail distance (1,250 m) | off (−1) | Practically every benchmark. With nobody connected the shipped value would leave every soldier on the fallback, so this one is needed and should be said |
| Danger event distance (1,250 m) | off (−1) | `advance`, `attack`, `attack_authority`, `contact`, `detour`, `fighting_from_cover`, `lull`, `prefire`, `teamfight`, `teamfight_altis`, `teamfight_cal` |
| Smoke grenades (on) | off | `attack_authority`, `attack_codex`, `fighting_from_cover`, `steady_travel`, `waypoint_shelter` |
| Halt Cover (on) | off | `attack_authority`, `attack_codex`, `detour`, `fire_pause_ownership`, `launch_reaction`, `launch_repeat`, `prefire`, `waypoint_shelter`, some scenes of `fighting_from_cover`, the control of `cover_reassessment` |
| Initiative (on) | off | `detour`, `fire_pause_ownership`, `launch_reaction`, `prefire`, `waypoint_shelter`, some scenes of `fighting_from_cover` |
| Direct hop (on) | off | `detour`, `search_mask`, some scenes of `attack_authority` |
| Leaning (off) | on | `lean`, by design |
| Allowed sides (all) | one side | `attack_authority`, `attack_codex`, `fighting_from_cover`, `lean`. `contact`, `lull` and `first_contact` say so in their headers |
| Cover search limits | narrower | `successive_cover` |

## Which "plain Arma" references were not Arma

*Read in the scripts. Not rerun.* A squad kept out of bCombat inside a mission that loads bCombat runs the fallback above. In this scene that is worth 0.5 to 0.9 rounds per soldier in the first ten seconds, in the reference's favour. How much it is worth over a whole fight or in another scene was not measured.

| Reference | What it really ran |
| --- | --- |
| The combat hand-back's plain squads (`bench_combat_order`, `*_vanilla`): "63 rounds against 127", "474 m against 505 m" | Fallback. The rounds are flattered by the stop. Metres are if anything held back by it (*inferred*) |
| `_plain` in this study | Fallback |
| `_bare` in this study | Fallback without the stop. Matches Arma here (see the table above), against bCombat opponents |
| `bench_contact` `vanilla_200m`, `bench_lull` `vanilla_180m_damage`, the plain opponents in `bench_fighting_from_cover` | Fallback |
| Probes: the *excluded* mode of `docs/research/probes/run.py` (native formation, formation audits), `events`, `movement_execution`, `cover_freeze/probe.sqf`, the western side in `contact_opportunities/natural.sqf`, the switched-off lanes of `suite_reliability` | Fallback |
| The 24 against 24 panels with plain Arma of 23 December (`2e7063c`: `ab1-1124d144f0c0`, `ab1-e10d20edb2b3`), quoted in the [larger fights baseline](larger_fights_baseline.md) and the 1.29 release record | **Arma.** The build has the config entry removed |
| `fire_effect`'s plain arm, the *native* mode of `docs/research/probes/run.py`, `movement_authority`, `town_fluidity`, the unloaded launches of `cover_freeze` and of the perceived-evidence studies | **Arma.** No mod loaded, by the scripts or, for the last, by the report's own description |

The hand-back's 63 against 127 rounds therefore stands as a direction and not as a size.

## What I would do next

1. **Make "off" mean off.** [One condition](#the-smallest-change-that-would-make-off-mean-arma), a small test, no new behaviour. Decide at the same time what a fleeing soldier should do there.
2. **Try a crouch first.** Under fire from an unknown shooter, `bcombat_fnc_stance_set` returns *Middle* where it now returns *Down*, until the soldier knows an enemy, is hit, or a second or two has passed. The arm without stance orders is the upper bound for what that can win: 1.7 rounds in ten seconds in sight, 2.7 in smoke. Success: at least half of that back, with hits taken within 0.1 a soldier. The setting **Prone Stance Min Distance** already keeps him crouched when a known enemy is within 50 m, so the change is one more case.
3. **Then the blind hold.** One arm in which a soldier in hold, under moderate suppression, may rise to fire without waiting for quiet. The scene is `cover_200_lethal` and the number to beat is the kill gap above. It exposes him, so hits taken decide it as much as kills. Taller cover and moving enemies need a look before anything ships: this wall is the worst case for the hold.
4. **Benchmarks:** steps 1 and 2 of [the proposal](#where-benchmarks-should-get-the-shipped-defaults).

**Done since, on 24 December.** Step 1 is on `claude/fallback_scope`. Steps 2 and 3 are two prototypes, measured here (`docs/plans/contact_posture.md` on `claude/close_contact`): rising from the hold won back 0.39 of the 0.73 kills at no cost in lives, and the crouch did nothing at 200 m with cover and gained 0.2 kills on open ground.

I would not reopen the first cover decision. The prototype did not move it, and neither its timing nor its frequency is where the time goes.

## How the review measured it

**The check of the study.** I recounted the cells its four main findings rest on from the raw traces, and they reproduce. I read the benchmark and the reader. What I would not sign was the reading: no arm was plain Arma, "standing still" left out the fire task, the scenes always ran in one order on one piece of ground, and eight trials that share a mission were counted as independent. The runs below remove all four.

**The probe.** [`run.py`](probes/first_contact/arms/run.py) builds v1.29 as shipped, packs a mission of its own without the harness's forced setting, and runs it with no mod loaded, with the setting off, or with one arm per squad side by side. Soldiers on Arma's own danger handling come from a tiny extra config with `fsmDanger = "-"`. One thing is taken out of bCombat by wrapping one function for the squads of that arm. Nothing under `addons/` changed.

| Run | Id | Missions | Frame rate, lowest mission mean |
| --- | --- | ---: | --- |
| Set A, 30 fps | `fca-7f72352a` | 40 | 30.0 |
| Set A, 60 fps | `fca-6e3467bb` | 40 | 58.1 |
| Set C, 30 fps | `fca-1e5ce7e7` | 40 | 29.9 |
| Set C, 60 fps | `fca-18f732e1`, seven missions replaced from `fca-d8542b22` | 40 | 56.0 |
| Killable ambushers, 30 fps | `fca-b5b2a03f` | 40 | 30.0 |
| Killable ambushers, 60 fps | `fca-f4a4bb7a` | 40 | 61.1 |
| Smoke, 30 fps, two servers | `fca-f3db37b5`, `fca-104952c0` | 14 + 14 | 29.1 |

Every mission passed with no script error, and simulated time ran at 0.999 of real time or better. The logs are in `.claude/worktrees/agent-aa9a55ef847646ee3/.hemttout/test/first_contact_arms/`. The machine was shared with other agents' runs throughout. Seven missions of set C at 60 fps averaged 46 to 53 fps and were run again, as the plan says. With them left in, the gap at rest is 0.69 ±0.20 instead of 0.57 ±0.19 and every verdict is the same.

**Against the criteria set beforehand:**

| | Criterion | Result |
| --- | --- | --- |
| 1 | Squads on Arma's handling match missions with no mod | Met at both rates |
| 1 | Left-out squads match missions with the setting off | **Failed at 30 fps** (0.60 rounds lower), met at 60. Cause not found |
| 2 | Off differs from Arma by three standard errors at both rates | Met between the separate missions (5.8 and 5.3). Inside mixed missions met at 30 fps (3.2) and missed at 60 (2.4) |
| 2 | Taking out the stop returns three quarters of it | Met (all of it) |
| 3 | A gap at rest of three standard errors | Met at 30 fps (3.8), at the line at 60 (3.0) |
| 3 | A cause gives back 2.5 standard errors at both rates | Stance orders and, through them, the suppression level. Nothing else |
| 4 | 28 or 55 fps | Met after the seven repeats |
| 5 | Reactive Cover costs kills by three standard errors at both rates | Met (7.7 and 7.8). The stance orders do not meet it (1.4 and 2.9 with Reactive Cover off) |
| 5 | It saves lives by the same standard | Not met. Deaths are level at both |
| 6 | The burst matters by 2.5 standard errors | Not met anywhere |
| 7 | In smoke, a cause gives back 2.5 standard errors | The cover move and the stance orders |

**Read it again.** `read_arms.py` takes several folders and pools them, and `--ref` and `--base` choose what is compared:

```sh
P=docs/research/probes/first_contact/arms
python3 $P/run.py mixed:40 --set C --fps 30 --out <folder>             # one run; see run.py for the launches, arms and scenes
python3 -I $P/read_arms.py <folder> [<folder> ...]                     # rounds, states, rates, shares of the gap
python3 -I $P/read_arms.py <folder> --window 60 --ref B-cover          # killable ambushers: kills, clears, deaths
python3 -I $P/sequence.py <folder> N,B,B-stance                        # second by second, and the chain to the first shot
python3 -I $P/blind.py <folder> B                                      # what a soldier with no sight of the enemy is doing
```

### The plan, written before the runs

*Written before the runs it describes. Build under test: v1.29 (`67a037c`), unmodified.* The review of this study found that no arm of it is plain Arma, that its scenes always run in the same order on the same ground, and that its "standing still" state leaves out the time a bCombat soldier spends in a fire task. The [arms probe](probes/first_contact/arms/run.py) repeats the `cover_200` scene with those three faults removed.

**Design.** Every mission fights four waves of nine squads on nine fields 2.9 km apart. Each field holds one squad of one arm, and the arms rotate over fields and waves, so load, time and ground are shared. The ambushers are Arma's own soldiers (`fsmDanger "-"`, outside bCombat's allowed groups) in every arm, held in place, not killable. bCombat runs at its shipped defaults, in particular 1.5 s bursts instead of the 0.2 s the benchmark missions force. The unit is the squad. Arms are compared inside a mission, and standard errors are those of the per-mission differences. The main measure is **rounds per soldier in the 10 s after the ambushers' first round**.

| Run | Missions | Arms |
| --- | --- | --- |
| Set A, 30 and 60 fps | 24 mixed, 8 with no mod loaded, 8 with `bcombat_enable` off from the start | N (Arma's danger handling), X (outside bCombat's scope), XB (X without the fallback's stop), FAR (beyond the detail distance), B (bCombat), B with 0.2 s bursts |
| Set C, 30 and 60 fps, Reactive Cover off | 40 mixed | B, N, XB and B with one thing cut out: suppressed skill, stance requests, fire tasks and bursts, the switch to COMBAT, the suppression level, and all of them; B with 0.2 s bursts |

**What counts.**

1. *The instrument is sound* if N squads inside mixed missions match the missions with no mod loaded, and X squads match the missions with the setting off: within 2 standard errors, each no larger than 0.35 rounds. If N does not match, only the missions with no mod loaded stand for Arma.
2. *"Switched off is not Arma" is confirmed* if X differs from N by 3 standard errors or more at both frame rates. The fallback's stop is named as the cause only if taking it out (XB) returns at least three quarters of the difference.
3. *The gap at rest.* The gap is N − B with Reactive Cover off. A cut explains part of it if it gives back rounds by 2.5 standard errors or more at both frame rates; its share is (cut − B) / (N − B). What the arm with everything cut does not give back is unexplained by these causes. If the gap itself is below 3 standard errors, there is nothing to share out and the study's item is withdrawn.
4. A mission below 28 or 55 fps, or slower than 0.97 of real time, is run again.

**Added after set A and set C at 30 fps, before the runs it describes.** Those two runs say that Reactive Cover and bCombat's own drop to the ground each cost rounds in the first ten seconds. Whether that buys anything is a separate question, which needs ambushers who can be killed.

| Run | Missions | Arms |
| --- | --- | --- |
| `cover_200_lethal`, 60 s, 30 and 60 fps | 40 mixed, three waves | B and B with the Reactive Cover setting off for that squad alone, B without stance requests, B with neither, N, XB |
| `hidden_120` (smoke), 20 s, 30 fps, two servers | as many as fit in 40 minutes | B, B with 0.2 s bursts, N |

5. *Reactive Cover costs kills* if B kills fewer ambushers in 60 s than B with it off by 3 standard errors or more at both frame rates. It *buys lives* if fewer of B's soldiers die by the same standard. The size is quoted with its 95% interval. The same rule is applied to the stance requests.
6. *The 0.2 s burst matters* if rounds fired while no enemy is in sight, or close passes and suppression at the ambushers, differ between B and B with 0.2 s bursts by 2.5 standard errors or more.

**Added after the first smoke run, before the run it describes.** That run shows the largest gap of all where nobody can be seen: in 20 s Arma's soldiers fire 14 rounds each through the smoke and bCombat's 6, and lying down explains only part of it. One more run says what does, because rounds fired at an enemy out of sight matter to other work.

| Run | Missions | Arms |
| --- | --- | --- |
| `hidden_120`, 20 s, 30 fps, two servers | 14 mixed, six waves of six fields | N, B, B with Reactive Cover off, and that with one thing more cut: stance requests, fire tasks and bursts, the switch to COMBAT, 0.2 s bursts; everything cut |

7. *Rounds out of sight.* The gap is N − B in rounds fired with no enemy in sight, in 10 and in 20 s. A cut explains part of it if it gives back rounds by 2.5 standard errors or more against the arm it was cut from. One frame rate, so a cause named here is a lead to check and not a finding to build on.

By rule 4, the seven missions of set C at 60 fps that averaged under 55 fps (46 to 53, while other runs shared the machine) are run again on two servers and replaced.

## Handoff

- **Last verified revision:** v1.29 (`67a037c`), unmodified. This branch changes only documents and probes.
- **Open:**
  - Why left-out squads fire less inside a mixed mission than with the setting off.
  - Whether the fallback stops a fleeing soldier (*verify*: no squad fled in the probe).
  - RED, moving enemies, taller cover, 80 m and more than three enemies.
  - Smoke at 60 fps.
  - What the stored-skill fault costs. The stored normal aiming skill was lowered in 2 to 6% of samples from the tenth second on, with no effect on rounds. `claude/skill_baseline_fix` is on it.
- **Next bounded step:** the crouch-first arm, item 2 [above](#what-i-would-do-next). `run.py` needs one more cut for it.

## The study's answer, as corrected

**Most of the missing fire is two things, and only one of them is a fault.** The figures are rounds per soldier in the first 10 s, pooled over two same-build runs at the harness's 30 server frames a second (40 or 32 trials of six soldiers per scene). In the scene closest to the hand-back's (a squad caught walking, a low barrier a few metres toward three riflemen at 200 m), Arma's soldiers fire 6.2 rounds and bCombat's 2.0.

1. **About 1.8 of those rounds are not Arma's.** The reference squad in the hand-back benchmark, and in `_plain` here, runs bCombat's own fallback danger FSM, which stops a soldier for 4 to 8 s when he could fire. Arma's soldiers run no danger FSM at all. With that one stop switched off (`_bare`), Arma fires 4.3. Part of the hand-back's gap is likely the same artefact (*inferred*: its scene was not rerun). At 60 fps the difference did not show. The rest of this answer compares with `_bare`. *[Corrected 23 December, in review: the fallback is real and shows at both frame rates, but it is worth 0.5 to 0.9 rounds here, not 1.8. This design could not settle the size: one order of scenes, one piece of ground, and trials that share a mission. See [what a switched-off bCombat does](#what-a-switched-off-bcombat-does).]*
2. **About 2.4 rounds go to the cover move at first contact.** With Reactive Cover off, bCombat fires 4.4, the same as `_bare`. With it on, the squad starts 0.84 cover moves per soldier in the first 10 s. In 194 of 201 moves the soldier had a line of sight to an ambusher, though fewer than half had yet placed one. A move lasts 3.7 s on average and yields 0.01 rounds. Behind a 0.78 m barrier, 71 of the 201 movers lose sight of every ambusher. Half the squad has fired its first round by 8.8 s, against 5.1 s with Reactive Cover off and 4.8 s for `_bare`. *[Corrected 23 December, in review: with Reactive Cover off bCombat does not match Arma in the first ten seconds. It is 0.6 to 1.0 rounds short, because its soldiers lie down before they know who is shooting. It catches up by 20 s.]*
3. **In the open, bCombat returns as much fire as Arma** (4.1 against 3.8 rounds; 170 against 155 over 60 s). bCombat soldiers detect the ambushers as fast as Arma's (median 4.0 s against 3.8 s). Neither perception, the fire task, nor a decision forbidding fire costs rounds.

**Whether the cover move pays depends on whether the squad can win the exchange.** Against ambushers who cannot be hurt, it does: with Reactive Cover on the squad takes 13 hits in 60 s against 21 with it off, and loses 2.2 soldiers of 6 against 3.8. Against ambushers who can be killed, at 200 m it costs fire for certain and kills probably, by an uncertain amount. Three bodies of evidence, [kept apart](#at-200-m-three-bodies-of-evidence), agree that Reactive Cover on kills fewer ambushers in 60 s, with no consistent difference in losses, but not on how many fewer: 0.97 [0.47, 1.44] fewer of 3 in the eight-server run (32 trials), 0.21 [−0.38, 0.79] in three two-server checks (24 trials) and 1.44 [0.69, 2.12] at 60 fps (16 trials). The kill gap is therefore somewhere between none and one ambusher; a [quiet-machine run](#the-studys-open-checks) is the first open check. *[Corrected 23 December, in review: settled at 0.71 ±0.07 of three, at both frame rates, with no lives saved. See [does Reactive Cover cost kills](#does-reactive-cover-cost-kills).]* **The lost fire is a fault, but not in the first decision alone.** *[Corrected 23 December, in review: I would call it a cost of the design. Nothing misfires: the soldier goes to cover and lies behind it, as he is told to.]* Most soldiers decide on the incoming rounds before they have placed the shooter, so moving to cover is a fair choice on what they perceive. The cost in fire runs on long after the move and holds in all three: between 10 and 30 s a soldier with Reactive Cover on spends 4.8 to 5.6 s lying blind behind the barrier and fires 5.9 to 6.3 rounds, against 9.6 to 11.3 with it off. At 80 m the move is neutral: the same kills (1.6 against 1.7) and the same losses (3.5 against 3.5). In smoke it costs no measurable kills.

A second, smaller gap is not about cover. bCombat soldiers who stand or lie still without a bCombat task, seeing an ambusher, fire under half as fast as Arma's in the same state (0.3 against 0.75 rounds a second at 200 m, mostly lying down). bCombat's own fire task makes up the difference at 200 m. At 80 m with killable ambushers this shows as a slower start (first round median 3.3 s against 2.3 s, 0.4 against 1.5 kills in 10 s) whether or not cover is on. In smoke Arma's soldiers keep firing at where the ambushers were and kill more (2.8 against 1.6 with cover off) for the same losses. The rounds behind that are load-sensitive: Arma's 8.2 blind rounds in 10 s against bCombat's 3.4 in the eight-server run, whose smoke scenes were short of CPU, but 7.6 against 5.9 with two servers, where kills were 3.0 against 2.0. This study did not trace why. *[Corrected 23 December, in review: traced, and withdrawn as stated. The study's state leaves out the time in a fire task. See [where the rounds at rest go](#where-the-rounds-at-rest-go). The gap in smoke is real and larger than any here; see [in smoke](#in-smoke).]*

**What a player sees.** A squad caught walking at 200 m mostly breaks for the nearest low wall within a couple of seconds and is slow to answer: half the soldiers have fired by 8.8 s, against 4.8 s for Arma's. Several end up lying blind behind it while the enemy keeps firing. Against an enemy it could have beaten, the fight tends to last longer and end with ambushers still alive (by how much is the open question).

**The prototype did not help, and is not on this branch.** Two versions gave carrying on a value for being able to fire back from where the soldier stands, behind an experimental setting. Neither changed the fight beyond the noise of a same-build control in two A/B runs each: at the first decision the value was open for only 13 to 21 of 95 soldiers at 200 m. The patches are kept for the record ([prototype](#a-prototype-fight-back-before-cover)).

**At 60 frames a second the cover finding holds** (one run, 16 trials a scene): with killable ambushers at 200 m Reactive Cover on killed 1.4 of 3 against 2.8 off and lost 1.6 soldiers against 0.9. The fallback's extra fire in the reference did not show at 60, so item 1 may hold only at the harness's 30 fps ([60 fps check](#the-same-scenes-at-60-frames-a-second)). *[Corrected 23 December, in review: it holds at 60 too.]* Everything else here ran at 30.1 to 30.2 fps.

**The smoke scenes cost the server over three cores, and bCombat is not why.** A squad lying behind its barrier, facing ambushers it cannot see through smoke, costs each server 3.1 to 3.2 cores, and Arma's own squad in the same scene costs 3.0 to 3.7. Without smoke the same squads cost about half a core. With eight servers at once that left the smoke scenes short of CPU, which is why their rounds-fired figures are quoted with a two-server check ([Runs](#runs)).

## The study's question and scope

The combat hand-back benchmark (branch `claude/combat_handback`, `docs/plans/combat_handback.md`, scene `lull_ambush`) caught a bCombat squad walking in AWARE with a second ambush. Its soldiers fired 63 rounds against plain Arma's 127 and hit 2.8 times against 6.3. Deaths were 3.7 against 4.35, within the noise. That plan left the cause untraced. This study asks what bCombat's soldiers do in the first ten seconds after a squad walking in AWARE on a MOVE waypoint is fired on by enemies it has not seen, where the missing fire goes, and whether what they get for it is worth it.

Out of scope: vehicles, group orders and anything the charter rules out. Production code was to change only if the traces showed a clear fault, behind an experimental setting.

## The study's method

### The scene

[`bench_first_contact`](../../tools/test_harness/bcombat_test.VR/bench/bench_first_contact.sqf) builds the scene in VR. A team leader, an autorifleman and four riflemen (NATO, default skill) walk north in WEDGE on a MOVE waypoint 1.4 km away, AWARE and YELLOW. After 8 s three CSAT riflemen appear at the given range, 35° right of the route, 6 m apart. They know the squad (`reveal` 4), the squad does not know them. They hold their ground (`disableAI "PATH"`), fight in COMBAT and RED with skill 0.3 and aiming accuracy 0.15, and keep firing for 60 s. Rounds that strike the squad count and can kill. The ambushers cannot be hurt except in the lethal scenes, so in most scenes returned fire can only suppress them, never end the ambush.

| Scene | What is there |
| --- | --- |
| `open_80`, `open_200` | Flat ground, nothing to hide behind within 40 m |
| `cover_80`, `cover_200` | As open, and when the ambush starts each soldier gets a concrete barrier (`Land_CncBarrier_F`) 6 m toward the ambushers and 1.5 m to the side |
| `hidden_120` | As cover, and a line of smoke 12 m in front of the ambushers, laid 5 s before they fire and renewed every 25 s. They cannot see the squad either, so each lays a scripted suppressive burst every 3–6 s at a living soldier |

The barrier is 2.62 m long, 0.36 m thick and **0.78 m high** (`boundingBoxReal`, logged by the benchmark). It covers a soldier lying behind it. A kneeling soldier's chest stays above it.

### Arms

| Suffix | The squad |
| --- | --- |
| none | bCombat, defaults |
| `_plain` | Arma's own soldiers: `bcombat_allowed_sides = [east]`, the hand-back benchmark's reference. bCombat's danger FSM override stays installed on every `CAManBase` and runs its fallback for soldiers outside its scope. That fallback stops a soldier for 4–8 s when he could fire (`Stop_to_fire`, `forceSpeed 0`) |
| `_bare` | As `_plain` with that stop switched off (`bcombat_fnc_danger_fallback_may_stop` returns false). Closer to Arma without the mod. *[Review: it matches Arma's rounds in this scene, though it still runs bCombat's FSM and gesture]* |
| `_lethal` | The ambushers can be killed |
| `_nocover` | bCombat with Reactive Cover Under Fire off (`bcombat_allow_cover` false): no cover moves and no ducking behind cover, everything else bCombat |

**Why `_bare`.** Arma's own soldiers run no scripted danger FSM: `CAManBase` sets `fsmDanger = "-"` in `characters_f` (unpacked from the server's `addons/characters_f.pbo`, `config.bin` line 1577 after derapification). Only civilians get `formationCDanger.fsm`. bCombat replaces `fsmDanger` for every soldier, so the reference squad in `_plain` runs bCombat's fallback, not Arma's behaviour. `_bare` removes the one fallback state that commands the soldier. The `Signal_enemy` gesture remains. A native arm with no mod loaded was not possible here because the trace uses the harness helpers, which need CBA.

The ambushers are CSAT, so they are bCombat soldiers in every arm and follow the same rules whichever squad they fight. In `_plain` and `_bare` the squad is outside bCombat's suppression effects (stance, aiming accuracy and spot distance) while its opponents are not.

### What was recorded

Every 0.25 s for the first 12 s, then every second, one line per soldier: stance, speed, current command, bCombat task, whether the cover hold owns his movement, the last cover decision, forced speed, danger state, behaviour, suppression, whether he can see an ambusher (`checkVisibility` VIEW from his eyes to the ambusher's aim point above 0.5), whether an ambusher could hit him (the harness's `BCB_isExposed`: a FIRE ray from the ambusher's eyes to a point 1.0 m above the ground, 0.35 m when prone), knowledge, rounds fired, rounds passing and rounds taken. Each round fired, passing (`Suppressed`), taking (`HitPart`) and each death is logged with its time. While a bCombat scene runs, pass-through wrappers log every task request (`bcombat_fnc_task_set`), cover decision (`bcombat_fnc_evasive_cover` with the scores), return-fire check and suppressive burst, and return the original result. At the end the soldier's [decision log](../../addons/main/lib/owner.sqf) is printed, kept to 80 entries for the scene. Times are seconds from the ambushers' first round.

The [reader](probes/first_contact/trace.py) splits each soldier's first ten seconds into one state per sample, in order of what governs him: dead, bCombat cover move, fire task, other task, the fallback's stop to fire, bCombat cover hold, walking (1 m/s or more), standing still. It counts the rounds fired in each state, separately for samples in which he could see an ambusher.

### Runs

Every run compares `c1302e7` with a working tree whose addon is identical, so each is a same-build control and its two halves are pooled. *[Corrected 23 December, in review: eight trials of a scene share one mission, its ground and its place in the running order. The intervals below are over trials and are too narrow for a comparison between scenes. The scenes always ran in the same order on the same ground. Every mission also forced suppressive bursts of 0.2 s, where 1.5 s ships; that made [no measurable difference](#the-02-s-burst).]*

| Run | Command | Scenes | Trials per scene |
| --- | --- | --- | --- |
| `ab1-27e4cff26dd2` (pilot) | `ab --base c1302e7 --head . -k bench_first_contact -j 2` | the twelve `open`, `cover`, `hidden` and `_plain` scenes | 8 |
| `ab1-3ee993a5b749` | `ab --base c1302e7 --head . -k bench_first_contact --repeat 4 -j 8` | all 27 | 32 |
| `ab1-95b436557ed3` | `ab --base c1302e7 --head . -k bench_first_contact --scenario hidden_120,cover_200_lethal -j 2` | the six smoke scenes and the three `cover_200_lethal` scenes, two servers, machine shared | 8 |
| `ab1-facf9c44e9e6` | `ab --base c1302e7 --head . -k bench_first_contact --scenario cover_200_lethal -j 2` | the three `cover_200_lethal` scenes, two servers, machine shared (`PERF` 30.1 fps, minima 20.4 and 22.7) | 8 |
| `ab1-76a101f0976e` | the same | the same (`PERF` 30.1 fps, minima 21.7 and 17.9) | 8 |

**Frame rate.** Every mission in these runs averaged 30.1 to 30.2 server frames a second (the benchmark's `PERF` line; minima 12 to 21), because a dedicated server with no client is capped at 30 by default (`idleFPSLimit`). Real servers run faster, so the [60 fps check](#the-same-scenes-at-60-frames-a-second) repeats the headline scenes once. Figures at the two rates are never pooled. The two-server run shared the machine with three other agents' runs (load average about 9). Its `PERF` lines (30.2 fps, minima 18.5 and 12.0, lowest sim/real ratio 0.93) match the pilot's, which had the machine to itself (30.1 and 30.2, minima 18.2 and 18.5, ratio 0.93 and 0.94).

**The smoke scenes cost each server over three cores, whoever the squad is.** Every shard plays the scenes in the same order at the same moment, so in the eight-server run all eight servers played each smoke scene together. During the last smoke scene of a later eight-server run (`hidden_120_lethal_fix`, prototype runs below) the machine's monitor saw 26 of 32 CPUs busy, about 3.3 per server, with 34% of CPU time spent waiting. The smoke scenes were therefore run again with two servers (`ab1-95b436557ed3`, 8 trials per scene, with the three `cover_200_lethal` scenes as a reference without smoke), sampling `docker stats` every 5 s. Cores per server over the middle 60 s of each scene, mean of the two servers:

| Scene | bCombat squad | Arma's squad (`_plain`, `_bare`) |
| --- | --- | --- |
| Smoke, invulnerable ambushers | 3.2 (`hidden_120`) | 3.7 (`_plain`), 3.3 (`_bare`) |
| Smoke, killable ambushers | 3.1 (`hidden_120_lethal`), 3.2 (`_nocover`) | 3.0 (`_lethal_bare`) |
| No smoke, killable ambushers, 200 m | 0.6 (`cover_200_lethal`), 0.4 (`_nocover`) | 0.5 (`_lethal_bare`) |

A squad lying behind its barrier, facing ambushers it cannot see through smoke, costs the server over three cores, but bCombat's squad is not the cause: Arma's own squad in the same scene costs as much, and both cost about half a core in the scene without smoke. What the smoke scenes add is the smoke itself, renewed every 25 s, ambushers who cannot see the squad, and the benchmark's scripted bursts from them. The ambushers are bCombat in every arm. That the cores go to the engine's handling of smoke is *inferred*, not isolated (*verify* with a smoke-only scene and with the ambushers outside bCombat).

The mission-wide `PERF` line cannot separate scenes, but the trace's own sampler shows the load per scene ([`cadence.py`](probes/first_contact/cadence.py)): it sleeps 0.25 s and resumes on the next frame the scheduler gives it, so its interval grows when frames or scheduled scripts slow. Mean interval in the first 12 s of each trial:

| Run | Smoke scenes | Other scenes |
| --- | --- | --- |
| Pilot, 2 servers, machine to itself | 0.291 (bCombat), 0.301 (`_plain`) | 0.268–0.296 |
| 8 servers | 0.320–0.339, all six arms | 0.270–0.303 |
| 2 servers, machine shared (`ab1-95b436557ed3`) | 0.302–0.342 | 0.276–0.303 |
| 60 fps check, 8 servers | not run | 0.260–0.272 |

The smoke findings below come from the eight-server run. At two servers they mostly hold: ambushers killed in 60 s were 1.8 [1.2, 2.4] with cover on, 2.0 [1.0, 2.8] with it off and 3.0 for `_bare`, against 1.8, 1.6 and 2.8 at eight. The exception is rounds: with cover off the squad fired 36 [31, 42] rounds in the first 10 s at two servers against 24 [18, 29] at eight, so the smoke claim below is limited to kills and losses. The invulnerable smoke scenes agree within their intervals across all three runs (pilot, eight servers, two servers shared).

The original twelve scenes are pooled over the first two runs (40 trials, 240 soldiers). The rest have 32 trials (192 soldiers). The two-server checks are reported on their own and pooled only where stated. Every container passed with no script errors and no fixture failures. Brackets are 95% bootstrap intervals over trials. Each figure below holds in both builds of the control unless it says otherwise. The noise between halves is large for squad totals at 60 s (for example 121 against 151 rounds in `open_80`), so only differences well outside it are claimed.

## The study's results

### Where the rounds go

Rounds fired per soldier in the first 10 s after the ambushers' first round, and the seconds spent in each state. *Sees* means a VIEW line from his eyes to an ambusher.

| Scene | Plain | Bare | bCombat, cover off | bCombat |
| --- | ---: | ---: | ---: | ---: |
| `cover_200` | 6.15 | 4.31 | 4.41 | 1.96 |
| `cover_80` | 10.78 | 6.97 | 7.10 | 5.61 |
| `hidden_120` | 9.65 | 5.61 | — | 4.38 |
| `open_200` | 5.28 | 3.83 | — | 4.05 |
| `cover_200_lethal` | — | 5.10 | 3.07 | 2.38 |
| `cover_80_lethal` | — | 8.66 | 6.28 | 4.64 |
| `hidden_120_lethal` | — | 9.17 | 3.96 | 3.77 |

`cover_200`, seconds and rounds per soldier over the first 10 s:

| State | bCombat | | cover off | | Bare | | Plain | |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| | s | rounds | s | rounds | s | rounds | s | rounds |
| Cover move | 2.65 | 0.01 | | | | | | |
| Cover hold | 2.32 | 0.41 | | | | | | |
| Fire task | 2.14 | 1.31 | 3.57 | 3.10 | | | | |
| Fallback stop to fire | | | | | | | 4.17 | 4.69 |
| Standing or lying still | 1.24 | 0.21 | 3.95 | 1.23 | 5.00 | 3.68 | 2.26 | 1.20 |
| Walking | 1.20 | 0.03 | 1.81 | 0.07 | 4.62 | 0.63 | 3.11 | 0.25 |
| Dead | 0.33 | | 0.53 | | 0.28 | | 0.34 | |

- **Plain against bare.** The fallback's stop to fire accounts for 4.2 s and 4.7 rounds of plain's 6.2. Without it Arma's soldiers stand or crouch and fire 3.7 rounds. The stop adds 1.8 rounds at 200 m, 3.8 at 80 m and 4.0 in smoke. The hand-back's plain reference carried the same stop. *[Corrected 23 December, in review: 0.5 to 0.9 at 200 m with order and ground balanced. 80 m and smoke were not repeated for this.]*
- **Bare against bCombat with cover off.** The same rounds at 200 and 80 m (4.3 against 4.4, 7.0 against 7.1). bCombat's fire tasks fire 0.87 rounds a second while they run, as fast as Arma's soldiers standing still at 200 m (0.74).
- **Cover off against cover on.** The cover move costs 2.6 s and the hold 2.3 s per soldier at 200 m, together 2.4 rounds. At 80 m the move takes 2.2 s and 1.5 rounds. In smoke the soldiers spend 4.3 s holding behind the barrier, 4.0 of it blind, and fire 2.7 rounds from there at where they think the ambushers are.
- **Nothing else forbids fire.** Fire tasks refused were 13 of 293 requests in `cover_200`. Forced speed appears only inside a cover move (20) and in the fire task's own stop to fire (0), never as a cap on a soldier who could fire. Of 827 return-fire checks, 420 found the target not visible.

### Time to first round

Quartiles of each soldier's first round, in seconds from the ambushers' first, and how many fired at all in the 74 s window:

| Scene | Plain | Bare | Cover off | bCombat |
| --- | --- | --- | --- | --- |
| `cover_200` | 2.8 / 4.0 / 5.1 (230 of 240) | 3.5 / 4.8 / 6.9 (180 of 192) | 3.5 / 5.1 / 9.1 (176 of 192) | 4.7 / 8.8 / 15.5 (224 of 240) |
| `cover_80` | 1.8 / 2.2 / 3.1 | 2.1 / 2.9 / 3.6 | 1.9 / 2.9 / 4.9 | 1.9 / 3.7 / 6.5 |
| `hidden_120` | 2.1 / 2.7 / 4.0 | 3.4 / 4.4 / 6.2 | — | 2.9 / 4.4 / 8.3 |
| `open_200` | 3.8 / 4.9 / 6.3 | 4.8 / 5.8 / 7.7 | — | 4.6 / 6.3 / 8.8 |
| `cover_80_lethal` | — | 1.6 / 2.3 / 3.3 | 2.4 / 3.3 / 5.3 | 1.9 / 4.2 / 6.9 |

Perception is not the delay. A soldier's knowledge of an ambusher reaches 4 at a median of 4.0 s (bCombat) and 3.8 s (bare) in `open_200`, 2.7 s and 2.9 s in `cover_200`, 1.2 s and 1.5 s in `cover_80`. bCombat's suppression lowers spot distance, but by the time a soldier knows the ambusher his suppression is still low (median 4 to 6).

### What a cover move buys in sight

Cover moves begun in the first 10 s. *Settled* is the first sample at least 1 s after the move ended. *Exposed* is the harness's FIRE ray from an ambusher to a point above the soldier.

| Scene | Moves (per soldier) | Line of sight at the start | Exposed at the start | Settled, line of sight | Settled, exposed | Lost line of sight | Fired again (median delay) | Travel, duration |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- | --- |
| `cover_200` | 201 (0.84) | 194 | 193 | 127 | 80 | 71 | 186 (3.4 s) | 5.7 m, 3.7 s |
| `cover_80` | 209 (0.87) | 205 | 204 | 105 | 86 | 102 | 152 (2.4 s) | 3.9 m, 2.8 s |
| `hidden_120` | 216 (0.90) | 155 | 203 | 12 | 99 | 143 | 174 (1.3 s) | 4.3 m, 2.9 s |
| `cover_200_lethal` | 174 (0.91) | 174 | 173 | 110 | 105 | 64 | 157 (4.4 s) | 5.0 m, 3.7 s |
| `cover_80_lethal` | 169 (0.88) | 168 | 168 | 81 | 72 | 87 | 108 (2.0 s) | 4.6 m, 3.3 s |

Almost every mover had a line of sight to an ambusher and could be hit. Afterwards 74 of 201 at 200 m and 104 of 209 at 80 m had no line of sight, while 80 and 86 could still be hit. In the pilot's stance samples a soldier kneeling behind the barrier was always exposed, and one lying behind it either saw nothing or was exposed as before.

A line of sight is not a sighting. A soldier's first scored cover decision comes at a median of 2.4 s at 200 m (quartiles 1.2 and 4.2 s), 2.1 s at 80 m and 1.2 s in smoke. By then 104 of 238 soldiers at 200 m knew an ambusher at knowledge 4, 143 of 240 at 80 m and 66 of 240 in smoke. The rest decided on the incoming rounds alone. At each soldier's first scored decision in the pilot, cover won 35 of 48 times at 200 m, 41 of 48 at 80 m and 44 of 48 in smoke. Typical scores were press 8 to 9 against cover 42 to 46. Press has no term for being able to fight from where the soldier stands: for a follower its score is about a quarter of the drive weights less the pressure penalty. Most moves carried the `evade` intent (35 of 44 in the pilot at 200 m).

### Does sheltering pay

Squad totals, pooled. Ambushers invulnerable:

| Scene | Rounds 30 s | Rounds 60 s | Hits 60 s | Hits taken 10 / 30 / 60 s, per soldier | Dead at 60 s, of 6 |
| --- | ---: | ---: | ---: | --- | ---: |
| `cover_200` | 46.6 | 95.4 | 9.2 | 0.53 / 1.26 / 2.16 | 2.2 [1.7, 2.7] |
| `cover_200_nocover` | 95.0 | 153.5 | 21.8 | 0.71 / 1.97 / 3.51 | 3.8 [3.2, 4.5] |
| `cover_200_bare` | 89.8 | 142.5 | 21.9 | 0.80 / 2.12 / 3.57 | 4.2 [3.7, 4.8] |
| `cover_80` | 82.3 | 111.2 | 21.1 | 1.75 / 2.91 / 3.98 | 4.8 [4.3, 5.2] |
| `cover_80_nocover` | 91.3 | 121.9 | 29.9 | 3.31 / 5.12 / 5.76 | 5.5 [5.1, 5.9] |
| `cover_80_bare` | 113.1 | 159.7 | 32.6 | 2.05 / 3.60 / 4.31 | 5.1 [4.6, 5.6] |
| `hidden_120` | 55.5 | 73.8 | 10.2 | 0.64 / 0.93 / 1.17 | 0.8 [0.6, 1.1] |
| `hidden_120_bare` | 101.3 | 158.1 | 25.0 | 1.44 / 2.22 / 3.14 | 3.4 [2.8, 4.0] |
| `open_200` | 105.6 | 170.1 | 21.0 | 0.87 / 2.20 / 3.85 | 3.2 [2.7, 3.8] |
| `open_200_bare` | 90.4 | 155.2 | 20.4 | 0.67 / 1.87 / 2.98 | 3.3 [2.6, 4.0] |

When the ambush cannot end, sheltering pays. At 200 m it cuts the hits taken by 40% and saves 1.6 soldiers of six in sixty seconds. At 80 m it saves 0.7. In smoke bCombat loses 0.8 soldiers against Arma's 3.4.

Ambushers killable (32 trials each):

| Scene | Ambushers killed by 10 / 30 / 60 s, of 3 | Cleared in 60 s | Dead at 30 / 60 s, of 6 | Hits taken 60 s, per soldier |
| --- | --- | ---: | --- | ---: |
| `cover_200_lethal` | 0.2 / 0.9 / 1.6 [1.2, 2.0] | 11 | 1.0 / 1.4 [0.9, 1.8] | 1.40 |
| `cover_200_lethal_nocover` | 0.1 / 1.6 / 2.6 [2.3, 2.8] | 24 | 0.8 / 0.9 [0.6, 1.2] | 1.17 |
| `cover_200_lethal_bare` | 0.2 / 1.6 / 2.2 [1.7, 2.6] | 20 | 1.8 / 2.3 [1.6, 3.0] | 1.98 |
| `cover_80_lethal` | 0.6 / 1.4 / 1.6 [1.2, 2.1] | 15 | 3.2 / 3.5 [2.8, 4.3] | 3.34 |
| `cover_80_lethal_nocover` | 0.4 / 1.5 / 1.7 [1.2, 2.2] | 15 | 3.3 / 3.5 [2.8, 4.3] | 4.61 |
| `cover_80_lethal_bare` | 1.5 / 2.3 / 2.4 [2.0, 2.8] | 25 | 2.5 / 2.5 [1.9, 3.2] | 2.32 |
| `hidden_120_lethal` | 0.2 / 1.5 / 1.8 [1.3, 2.2] | 14 | 0.8 / 0.8 [0.5, 1.1] | 0.88 |
| `hidden_120_lethal_nocover` | 0.2 / 1.2 / 1.6 [1.1, 2.0] | 12 | 1.0 / 1.0 [0.7, 1.3] | 1.54 |
| `hidden_120_lethal_bare` | 0.8 / 2.6 / 2.8 [2.5, 2.9] | 27 | 0.8 / 0.9 [0.5, 1.4] | 1.32 |
| `open_200_lethal` | 0.2 / 1.8 / 2.7 [2.4, 3.0] | 28 | 1.0 / 1.1 [0.7, 1.5] | 1.42 |
| `open_200_lethal_bare` | 0.2 / 2.1 / 2.6 [2.2, 2.9] | 27 | 1.5 / 1.8 [1.2, 2.4] | 1.64 |

- **At 200 m the cover move costs fire, and probably kills.** In this run, without it the squad kills one more ambusher per ambush and clears more than twice as many, and loses no more soldiers. Kills hold in both builds (1.8 and 1.5 against 2.8 and 2.4). Two-server checks found a smaller gap; see [the three bodies of evidence](#at-200-m-three-bodies-of-evidence) below.
- **At 80 m the move neither costs nor saves.** Kills, clears and deaths match. Hits taken fall from 4.6 to 3.3 per soldier with cover, but they no longer change who dies. Arma's own soldiers do better here than bCombat with or without cover: 1.5 kills in the first 10 s against 0.4 to 0.6, and one soldier fewer lost.
- **In smoke the move costs no measurable kills or losses.** bCombat with and without cover match, here and in the two-server rerun (see [Runs](#runs); rounds fired did not agree between the two). Arma's soldiers kill more by firing at where the ambushers were.
- **In the open bCombat matches Arma** on kills and clears and loses 0.7 soldiers fewer (intervals overlap).
- **The cost runs on after the move.** From 10 to 30 s (`ab1-3ee993a5b749`, 192 soldiers each):

  | Seconds and rounds per soldier, 10–30 s | `cover_200_lethal` | | `cover_200_lethal_nocover` | |
  | --- | ---: | ---: | ---: | ---: |
  | Cover hold, no line of sight | 5.55 s | 0.48 | | |
  | Cover hold, line of sight | 2.01 s | 0.95 | | |
  | Further cover moves | 1.90 s | 0.06 | | |
  | Fire task | 6.03 s | 3.85 | 6.62 s | 5.25 |
  | Standing or lying still | 1.60 s | 0.58 | 10.21 s | 4.24 |
  | Rounds in all | | 5.94 | | 9.64 |

- **Hit rate per round** over 60 s is between 0.12 and 0.20 in every lethal arm, with no consistent difference between bCombat and Arma. The gaps are rounds, not accuracy.

#### At 200 m: three bodies of evidence

The lethal 200 m scene was run under three conditions. They are kept apart because the conditions differ, not pooled. Every run is a same-build control at the tested ref, with no script errors.

| | Eight servers, 30 fps | Two servers, 30 fps | Eight servers, 60 fps |
| --- | --- | --- | --- |
| Runs | `ab1-3ee993a5b749` (all 27 scenes, machine to itself) | `ab1-95b436557ed3`, `ab1-facf9c44e9e6`, `ab1-76a101f0976e` (machine shared with other agents' runs) | `ab1-738acb18329c` (the seven `cover_200` scenes, machine to itself) |
| Trials per arm | 32 | 24 (8 + 8 + 8) | 16 |
| `PERF` fps / fpsmin / ratiomin per mission | 30.1 / 12.3–16.4 / 0.92–0.94 | 30.1–30.2 / 12.0–22.7 / 0.92–0.93 | 62.0–62.2 / 25.0–40.0 / 0.92 |
| Sampler interval, `cover_200_lethal` | 0.280 s | 0.281–0.295 s | 0.272 s (floor 0.258 at 60) |
| Killed of 3 in 60 s, on / off | 1.6 / 2.6 | 2.2 / 2.4 | 1.4 / 2.8 |
| Gap, off − on | 0.97 [0.47, 1.44] | 0.21 [−0.38, 0.79] | 1.44 [0.69, 2.12] |
| Cleared, on / off | 11 / 24 of 32 | 14 / 17 of 24 | 5 / 15 of 16 |
| Dead of 6 in 60 s, on / off | 1.4 / 0.9 | 1.1 / 1.5 | 1.6 / 0.9 |
| Squad rounds in 10 s, on / off | 14.2 / 18.4 | 13.7 / 23.0 | 16.3 / 23.6 |
| 10–30 s: blind hold; rounds per soldier on / off | 5.6 s; 5.9 / 9.6 | 4.9 s; 6.3 / 10.3 | 4.8 s; 5.9 / 11.3 |

The two-server checks one by one: 2.6 against 2.1, 1.9 against 2.4 and 2.1 against 2.8 killed. The missions of `ab1-95b436557ed3` also played the smoke scenes, which set its fpsmin of 12.0; the others played only these three scenes.

- **Certain in all three:** the early cost in fire (4 to 9 fewer squad rounds in 10 s), the blind hold from 10 to 30 s, and fewer rounds over that window. Losses show no consistent difference (dead with cover on against off: 1.4 / 0.9, 1.1 / 1.5, 1.6 / 0.9).
- **Uncertain: the size of the kill gap.** I would not trust any one of the three for it. The eight-server run has the most trials, and the sampler shows its 200 m scenes were not short of CPU (0.280 s, against 0.281 to 0.295 at two servers): its low fpsmin comes from the smoke scenes in the same missions. The two-server checks shared the machine with other agents' runs, though their `PERF` lines match the machine-alone pilot's. The 60 fps repeat is the cleanest single run, but it has the fewest trials and a different frame rate. Nothing measured shows the 30 fps runs distorted, and the two 30 fps intervals overlap (0.47 to 0.79), so the difference between them may be sampling noise. State the gap as between none and one ambusher until the [quiet-machine run](#the-studys-open-checks). *[Corrected 23 December, in review: the [review's runs](#does-reactive-cover-cost-kills) put it at 0.6 to 0.8.]*


### The gap that is not cover

With cover off, bCombat soldiers standing or lying still with sight of an ambusher and no bCombat task fire 0.32 rounds a second at 200 m (3.9 s, 1.2 rounds) against 0.75 for `_bare` (4.9 s, 3.7 rounds). Lying down makes up 3.1 s of bCombat's 3.9 s, against 1.3 s of 4.9 s for `_bare`, who mostly crouch. Restricted to samples in which the soldier knows the ambusher (knowledge 4), the rates are 0.53 and 0.90. At 80 m the same state fires 0.69 against 1.35 rounds a second. bCombat's fire task, which runs for about 3.5 s per soldier at 200 m and 4.5 s at 80 m, fires at Arma's standing rate. In smoke the gap is fire at remembered positions: 3.4 rounds blind in 10 s with cover off against 8.2 for `_bare`. With two servers that gap shrank to 5.9 against 7.6 (8 trials), so most of it may come from the eight-server run's shortage of CPU in the smoke scenes (see [Runs](#runs)).

*Not traced* (traced in review, see [above](#where-the-rounds-at-rest-go)): why a bCombat soldier lying still fires more slowly than an Arma soldier crouching. Candidates are bCombat's suppression stance (prone under fire), its aiming-accuracy reduction under suppression, and the time the engine takes to aim from prone. None was isolated.

### The same scenes at 60 frames a second

The seven `cover_200` scenes ran once more with the server's cap raised to 60 (`idleFPSLimit = 60` in an uncommitted copy of the harness's `server.cfg`, branch tip `f84d2dc`): `ab1-738acb18329c`, `ab --base c1302e7 --head . -k bench_first_contact --scenario cover_200 --repeat 2 -j 8`, 16 trials per scene, both sides the same addon. Every mission averaged 62.0 to 62.2 frames a second (minima 25 to 40). No script errors.

| 60 fps, 16 trials | Rounds per soldier, first 10 s | First round, median | Squad rounds 60 s | Killed of 3, 60 s | Cleared | Dead of 6, 60 s |
| --- | ---: | ---: | ---: | --- | ---: | --- |
| `cover_200` | 2.06 | 8.7 s | 94.0 | | | 2.2 |
| `cover_200_nocover` | 3.92 | 5.4 s | 160.8 | | | 3.2 |
| `cover_200_bare` | 4.80 | 4.8 s | 145.9 | | | 5.1 |
| `cover_200_plain` | 4.49 | 5.1 s | 140.1 | | | 4.7 |
| `cover_200_lethal` | 2.72 | 7.2 s | 97.6 | 1.4 [0.8, 2.0] | 5 of 16 | 1.6 [0.8, 2.4] |
| `cover_200_lethal_nocover` | 3.94 | 5.7 s | 107.6 | 2.8 [2.4, 3.0] | 15 of 16 | 0.9 [0.4, 1.6] |
| `cover_200_lethal_bare` | 4.26 | 5.4 s | 93.5 | 2.5 [2.1, 2.9] | 11 of 16 | 2.4 [1.6, 3.4] |

- **The cover move's cost holds at 60.** A move took 4.2 s on average and yielded no rounds. Against killable ambushers Reactive Cover on killed half as many as off and cleared a third as often, with no fewer dead. Against invulnerable ones it again cut deaths (2.2 against 3.2).
- **The fallback's extra fire did not show at 60.** Plain and bare fired the same in the first 10 s (squad 26.9 [20.3, 32.8] against 28.8 [23.9, 33.7] rounds; at 30 fps 36.9 [33.5, 39.8] against 25.8 [21.3, 30.3]). The stop ran 3.2 s per soldier instead of 4.2 s and its soldiers fired later. The reference artefact may depend on the frame rate. *Verify* with more than one run. *[Corrected 23 December, in review: done, 40 missions at 60 fps. It shows there too: 0.87 ±0.16 rounds.]*

### A prototype: fight back before cover

The cover comparison gives carrying on (`press`) no credit for being able to fire from where the soldier stands. The prototype added one term to press, behind an experimental setting (**Experimental: Fight Back Before Cover**, `bcombat_cover_fight_from_here`, off by default), worth as much as low hard cover (45) while the soldier is unsuppressed and fading to nothing as pressure reaches 1. A hit, hold fire, a mission fire lock, no ammunition or a shooter out of range closes it. No command was added: when press wins, the existing return-fire check fires as before. The `_fix` scenes switch the setting on in the head build only, so in an A/B run against `c1302e7` the base side is default bCombat on the same scenes.

**First version: a sighting within the last second.** The term needed `bcombat_fnc_sight_fix` (a personal sighting no older than 1 s) and a VIEW line from the soldier's eyes to where he saw the shooter. Two A/B runs (`ab1-0f915b173b39`, `ab1-de5aa5f23839`, `--scenario _fix --repeat 4`, 16 trials per side each) and a same-build control on the same scenes (`ab1-d97f0124a23d`, `c1302e7` against `a287827`, identical mounted addon bytes) gave **no change outside the control**. In `cover_200_lethal_fix` the ambushers killed in 60 s were 1.8 against 1.4 and 1.6 against 1.4 (base against setting on), the control's two sides 1.9 and 1.7. Of the analyzer's changes that held in both runs, deaths in `cover_200_fix` (−0.6) and the first round (+0.4 s) moved less than between the control's identical sides (+0.6, +0.8 s). Soldiers firing in the first 10 s fell by 0.4 against 0.25 in the control, slightly beyond it and the wrong way for the intended effect.

The term rarely opened when it mattered. At each soldier's first scored decision at 200 m it was open for 13 to 14 of 94 soldiers, and cover still won for 73 to 79. A soldier fired on from 200 m seldom has a sighting less than a second old when his first decision comes, and by the time he has one he is already moving or holding, where staying (65) outscores press with the term (about 53).

**Second version: the evidence of aimed return fire.** The term then opened on what `bcombat_fnc_react_return_fire` already needs for aimed return fire: the shooter visible (`bcombat_fnc_is_visible`) and his position known to within 2 m (`bcombat_fnc_knprec`). Two more A/B runs (`ab1-b129ba1d7576`, `ab1-81bcc75746c0`, same scenes and sizes) against the same control:

| Δ setting on − base (run 1, run 2) | `cover_200_lethal_fix` | `cover_200_fix` | Control's identical sides, lethal / invulnerable |
| --- | --- | --- | --- |
| Rounds, first 10 s | +6.3, +4.1 | −4.8, −6.8 | −3.1 / −1.3 |
| Rounds, first 30 s | +10.3, +15.6 | −8.1, −14.5 | −11.3 / −1.1 |
| Rounds, 60 s | +15.5, +0.7 | −18.1, −23.2 | — / +16.6 |
| Ambushers killed, 60 s | +0.31, +0.50 | | −0.25 / |
| Hits taken, 60 s | +0.9, −1.4 | +4.4, +0.3 | — / +2.7 |
| Dead, 60 s | +0.12, −0.06 | +0.6, +0.2 | +0.31 / +0.56 |

The term opened at the first decision for 17 to 21 of 95 soldiers at 200 m. Cover still won for 71 to 73. **The changes are no larger than the noise.** The first 10 s of the two scenes are the same fight, since almost no ambusher dies before 10 s (0.03 to 0.09 kills), yet the rounds fired in them moved by +5 in one scene and −6 in the other, consistently across both runs. That is the size of the difference between two 16-trial sides. The kills gained in the lethal scene (+0.3 and +0.5, against the control's 0.25) close at most two fifths of the gap to Reactive Cover off (2.6). Both versions passed their guard test alone and in ten copies. Neither is on this branch. The two commits are kept as [patches](probes/first_contact/prototype/) with the benchmark scenes that use them.

A one-term change to the first decision cannot fix this. Most soldiers make that decision before they have placed the shooter, so a rule that uses only what they perceive has nothing to act on. Most of the cost comes later, in the blind hold behind a barrier too low to fight from.

## Limits of the study

- **One scene family.** VR flat ground, one barrier type per soldier, three riflemen at skill 0.3 holding still, default squad skill. Real terrain offers taller cover and folds in the ground, which would change what a move buys in sight. The ambushers never move, and their own reactions are bCombat's in every arm.
- **30 frames a second.** All runs but one ran at the harness's no-client cap. The 60 fps check is one run of the 200 m scenes with 16 trials each.
- **Load.** The main run had eight servers play each scene at the same moment. For the smoke scenes that was over three cores per server and most of the machine, and the smoke results that depend on rounds fired changed with two servers. The 200 m scenes cost about half a core per server and their sampler shows no shortage, yet their kill gap was 0.21 in 24 two-server trials against 0.97 in 32 eight-server ones. Whether that is noise or a dependence on load is open ([open checks](#the-studys-open-checks)).
- **The squad never sees the ambush coming.** Every scene starts with the squad in AWARE, unaware. Contact Cover and the other pre-contact behaviours are not exercised.
- **Arma without bCombat was not run** (it has been since, in review). `_bare` is the nearest arm: Arma's soldiers inside a bCombat mission with bCombat's fallback FSM installed but its only commanding state switched off. The ambushers are bCombat in every arm, so in `_plain` and `_bare` the squad is outside bCombat's suppression effects while its opponents are not.
- **Hits taken are not wounds.** The squad's hits come from `HitPart` and include hits that did not kill. Deaths are the outcome that matters, and they are noisy at 32 trials (intervals of about ±0.5 soldiers).
- **Not traced** (since traced, in review)**:** why bCombat soldiers lying still fire more slowly than Arma's crouching, and why they fire less at remembered positions in smoke. *Verify* with a trace of `aimingAccuracy`, stance requests and the engine's target per sample.

## The study's recommendation

*Superseded in review by [what I would do next](#what-i-would-do-next).*

- **Correct the reference.** Plain Arma's squad in these scenes, and in the hand-back benchmark, runs bCombat's fallback stop to fire, which Arma's own soldiers do not have. Here it accounts for 1.8 of plain's 4.2-round lead per soldier in the first 10 s at 200 m and 3.8 of 5.2 at 80 m, and for 16 of 63 squad rounds over 60 s at 200 m. The hand-back's `lull_ambush` reference carried the same stop, so part of its gap is the same artefact (*inferred*, not rerun). At 60 fps the extra fire did not show (one run), so the size of the artefact may depend on the frame rate. Future references should switch the stop off (`bcombat_fnc_danger_fallback_may_stop = {false}`), as `_bare` does, or say that they include it.
- **Look at the hold, not the first decision.** At 200 m most of the cover move's cost comes in the 20 s after it, lying blind behind a barrier too low to fight from. A change to the first decision has little to act on, because most soldiers have not placed the shooter when they make it, and the prototype confirmed that. The next question is why a soldier holding behind a 0.78 m barrier, with the shooter placed and visible from a kneel, stays down. Candidates are the stance under suppression, the stay bonus and the rules studied in [participation from cover](cover_participation.md). The lethal 200 m scene and its `_nocover` arm here are a ready benchmark for it.
- **Next study:** the slow fire of a bCombat soldier lying still without a task, and blind fire in smoke. Both cost kills at 80 m and in smoke with cover on or off. Run the smoke scenes with two servers: at eight they are short of CPU and the blind-fire gap shrinks without the shortage.

## The study's open checks

*Checks 1 and 2 were done in review. Check 3 is open.*

1. **Is the 200 m kill gap real, and how large?** On a quiet machine (no other agent's runs), from this branch:

   ```sh
   python3 tools/run_tests.py ab --base c1302e7 --head . -k bench_first_contact --scenario cover_200_lethal --repeat 4 -j 4
   ```

   Four servers at once, eight missions of three scenes, about 11 minutes, 32 trials per arm (16 per build). Read it with `trace.py <run> --summary kills60,shots10,dead60` and check `PERF` and `cadence.py` beside it.
   - **The gap is real** if `cover_200_lethal_nocover` kills at least 0.5 more of 3 than `cover_200_lethal` in 60 s, the bootstrap interval of the difference excludes zero, and both builds show it. The eight-server figure (0.97) then stands as the estimate, and the hold behind the barrier is worth a design study.
   - **The gap depends on conditions** if the difference is 0.3 or less with an interval including zero, while the early cost in rounds (about 5 fewer squad rounds in 10 s) remains. To tell load from run size, repeat the same command with `-j 8`, still on a quiet machine. A gap that returns there and not at four servers is load. A gap that stays small at eight is noise in the first run. In either case quote the kill cost as unproven and keep only the cost in fire.
   - Anything between 0.3 and 0.5 needs a second run of the same command before any claim.
2. **The fallback's extra fire at 60 fps.** One run showed none. *Verify* with a second 60 fps run of the `cover_200` scenes.
3. **What the smoke scenes' cores go to.** *Verify* with a smoke-only scene and with the ambushers outside bCombat, two servers.

## Reproduce the study

The full benchmark is 27 scenes of 74 s each in every mission. The runs here used `--repeat 4 -j 8`, eight servers at once. On a shared machine run it in parts with at most four, for example `--scenario cover_200 --repeat 2 -j 4` (two missions per build, 16 trials per scene), and repeat that run for more trials. The smoke scenes cost each server over three cores (see [Runs](#runs)), so give them their own run with two servers.

```sh
python3 tools/run_tests.py ab --base c1302e7 --head . -k bench_first_contact --scenario cover_200 --repeat 2 -j 4
python3 docs/research/probes/first_contact/trace.py .hemttout/test/ab/<run_id> [--scenario cover_80] [--by-build]
python3 docs/research/probes/first_contact/trace.py .hemttout/test/ab/<run_id> --summary shots10,shots60,hits60,taken60,dead60
python3 docs/research/probes/first_contact/cadence.py .hemttout/test/ab/<run_id>   # load per scene
```

The A/B runner only provides the two copies. Both builds carry the same addon, so base against head is a same-build control. `--scenario` selects scenes by substring.

To replay a prototype, apply its patches to the benchmark commit in a scratch worktree. The first patch adds the setting, the guard test `test_cover_fight_here` and the `_fix` scenes; the second changes the gate.

```sh
git worktree add --detach ../fight_back a287827 && cd ../fight_back
git am <this checkout>/docs/research/probes/first_contact/prototype/0001-*.patch   # first version
git am <this checkout>/docs/research/probes/first_contact/prototype/0002-*.patch   # second version, on top
python3 tools/run_tests.py ab --base c1302e7 --head . -k bench_first_contact --scenario _fix --repeat 2 -j 4   # run twice
```

The prototype runs used `--repeat 4 -j 8`, which starved the smoke scene `hidden_120_lethal_fix` of CPU (see [Runs](#runs)); the prototype's verdict rests on the 200 m scenes, which do not load the host.

For 60 fps add `idleFPSLimit = 60;` to `tools/test_harness/server.cfg` in a scratch checkout, run the A/B there, check the `PERF` lines, and do not commit the line.
