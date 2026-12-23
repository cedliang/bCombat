# Answer close fire: shoot back before running for cover

[Roadmap](../decision_roadmap.md) · [Research](../research/close_contact.md) · 24 December 2026 · Base `883316b` · Work `claude/close_contact` · Prototype, off by default · Measured, waiting for a playtest

## Decision and scope

At 80 m a bCombat squad kills one fewer of three ambushers than the same squad under Arma's own handling, and loses 0.27 more men a soldier. The [close-contact study](../research/close_contact.md) took bCombat apart and found one mechanism with two hands. In the first ten seconds bCombat takes the soldier off a shot he already has: it runs him to a barrier 5 m away, or it lays him flat. Take away either, and the other takes its place. Take away both, and the whole gap is gone.

So the prototype changes one decision. **A soldier who is shot at from close by, and has the enemy in view, weighs that shot against leaving it.** It goes behind a setting, `bcombat_allow_answer_fire`, *Experimental: Answer Close Fire*, off by default. With it off, bCombat behaves as before.

Out of scope: any rule for the squad, any change of default, the choice among covers, the hold at cover, the walk itself.

## Evidence before implementation

From 320 one-wave missions at 80 m, 30 and 60 fps, differences from shipped with the standard error.

| Squad | Kills of 3 | Deaths a soldier | First round after (median, s) |
| --- | --- | --- | --- |
| Shipped | 1.78 | 0.60 | 6.7 |
| Never runs to cover | +0.45 ±0.15 | −0.06 ±0.04 | 3.4 |
| Gets no stance orders | −0.22 ±0.15 | −0.01 ±0.04 | 4.8 |
| **Neither** | **+0.86 ±0.15** | **−0.26 ±0.05** | 2.4 |
| Arma's handling | +1.02 ±0.07 | −0.27 ±0.02 | 2.8 |

- **What each second is worth** (seconds 0 to 10). On one knee with the enemy in view: 1.7 rounds and 0.13 hits taken a second. On the run: 0.02 rounds and 0.30 hits. Lying in the open: 1.4 rounds and 0.26 hits.
- **71% of the runs that begin in the first two seconds begin before he has found the shooter.** In 96% of the cases he finds him within two seconds of the first close round.
- **Suppression is still low then:** 14 in the median between seconds 3 and 5, under 60 for 93%.
- **A hit does not change the sum.** Of soldiers hit in the first ten seconds, 63% are dead ten seconds later in the shipped squads, 68% where nobody runs, 54% in Arma's.

## Design

`bcombat_fnc_cover_choose` compares staying behind present cover, carrying on, pressing on and running to a cover. Pressing on has no value from a shot in hand, only from an advance. Halt Cover already knows such a value: a soldier with a working opening weighs a move against it (`bcombat_fnc_halt_choice`). The reaction to fire gets the same kind of option.

- **The option "answer"** is worth 80, times a closeness that is 1 up to 100 m and falls to 0 at 150 m, less the pressure (`suppression × (0.4 − 0.2 × boldness) × 0.4`, the price that Fight From Cover puts on a rise). A low wall he can duck behind where he stands is worth 65, full cover 75, so the shot wins over a run and over ducking, and loses to full cover under pressure.
- **It exists only while the shot does.** He has found an enemy himself within the usual memory, sees that place from his present stance, his muzzle is clear of a wall, no comrade blocks his line, his weapon works and has rounds, he may open fire, and his suppression is at most 60. The distance is to the place he believes the enemy to be.
- **The first look.** After 15 s without a close round or a hit, the next one gives him 2 s to find the shooter. Until he has found anybody, the place where the rounds seem to come from stands in for the enemy, with its distance. After 2 s without a finding the old decision returns.
- **He does not lie down for the round either.** Where `bcombat_fnc_stance_set` would lay a standing or kneeling soldier flat, it asks for one knee while the shot, judged from one knee, is worth anything. One who already lies stays down.
- **When it ends,** nothing is undone. The next close round is decided as today: he runs to cover, ducks or goes flat.
- **Commands: none of its own.** The caller gets the same answer as for pressing on, which leaves the existing return fire free to act. State: `bcombat_answer_last` and `bcombat_answer_until`, cleared by `suppression_reset`.

### Functions touched

| File | Function | Change |
| --- | --- | --- |
| `lib/utility.sqf` | `bcombat_fnc_answer_note`, `bcombat_fnc_answer_worth`, `bcombat_fnc_answer_stays` | New |
| | `bcombat_fnc_cover_choose` | Offers the option |
| `lib/cover.sqf` | `bcombat_fnc_cover_evaluate` | Skips an option without a place, as for pressing on |
| `lib/suppression.sqf` | `bcombat_fnc_evasive_cover` | Reports it as pressing on |
| | `bcombat_fnc_bullet_incoming`, `bcombat_fnc_suppression_reset` | The first look |
| | `bcombat_fnc_stance_set` | One condition on the choice of *Down* |
| `lib/event_handlers.sqf` | `bcombat_fnc_eh_hit` | The first look |
| `config.sqf` | | One setting |

## Criteria, written before the runs

The scenes are those of the [arms probe](../research/probes/first_contact/arms/arms.sqf): nine squads side by side, **one wave a mission**, 60 s, YELLOW, shipped burst lengths, half the missions at 30 fps and half at 60. Differences are paired within missions, with the standard error (SE) over missions. A mission below 55 or 27 fps is left out and run again. Pilot missions (`T1` to `T5`) only showed that the rule acts, and are not counted.

1. **80 m, `cover_80_lethal`, 128 missions.** Two squads with the prototype beside two shipped, Arma's, and one each with Fight From Cover, both prototypes, neither run nor stance orders, and Look Before Lying Down.
   - **Success:** at least half of the gap back: +0.5 kills **and** −0.13 deaths a soldier, each beyond 2 SE.
   - **Failure:** under +0.25 kills, or deaths not lower by 2 SE.
   - In between: a part of the effect. It then depends on questions 2 to 4.
2. **200 m, `cover_200_lethal`, 128 missions.** *It must not buy one range with the other.* **Holds** if kills are not lower by more than 2 SE and deaths are not higher by more than 0.04 and 2 SE. Two squads have the prototype without its limit of range ("wide"), which tells whether the limit is needed. That is exploratory.
3. **Elsewhere at 80 m, 32 missions each:** no cover at all (`open`), walls that hide a standing man (`tall`), ambushers who advance (`advance`), and six ambushers instead of three (`six`). Each also has the arms *no run*, *no stance orders* and *neither*.
   - **The cause holds in a scene** if *neither* gains 0.32 kills or saves 0.10 deaths beyond 2 SE. *With six ambushers the same share of kills is 0.64.*
   - **The prototype holds in a scene** by the rule of question 2.
   - The six are the scene where answering should fail if it fails anywhere, because they cannot be beaten by speed alone.
4. **An enemy who cannot be beaten, `cover_80` with ambushers who take no damage, 20 s, 48 missions.** The price in lives where shooting back wins nothing. It **fails** if deaths rise by more than 0.04 and more than 2 SE **and** end above those of Arma's handling.
5. **24 against 24,** ten pairs at each frame rate, the setting on against the same build off, with the same build against itself beside it. It **passes** if there is no script error and standing share, ground and losses stay within the control's spread. Below 0.05 standing share, 20 m of ground or 0.1 survivors nothing is evidence at this size.

**The recommendation follows from these:** worth a playtest if 1 succeeds and 2 to 5 hold. If 1 succeeds and one of 3 or 4 fails, I say where it must not be used and do not recommend it as it is.

**The fire order beside it.** Taking the fire task away cost 0.35 ±0.14 kills at 80 m, a lead by the study's rule. A separate panel gives the lead its second run and tests the fire task with `doTarget` in place of `doFire`, the change on `claude/fire_order_release`: `B,B,N` and two squads each for *doTarget*, *no fire task* and one *prototype with doTarget*, 96 missions at 80 m. *doTarget* **holds** if it loses neither kills nor lives beyond 2 SE.

### A second round, written after questions 1 and 2 were read and before its runs

At 80 m the rule brought back the whole gap. At 200 m it changed nothing, because its limit of range switches it off there, and the exploratory arm without the limit gained 0.72 ±0.10 kills for no more deaths (−0.01 ±0.02). So the limit that was meant to protect him costs the gain. The remaining reason to keep it is the enemy who cannot be beaten quickly. Three runs decide, all with the arm *wide*, which is the same rule with no limit but the reach of the weapon:

6. **What survival is given up at 200 m?** `cover_200`, ambushers who take no damage, 20 s, 48 missions of one wave, two squads of *wide* beside two shipped. Shipped halves the deaths of Arma's handling here (0.14 against 0.24 in the contact-posture panels). **Holds** if *wide* keeps at least three quarters of the saving, or if its deaths are within 2 SE of shipped and at most 0.04 higher. **Fails** if it keeps less than half.
7. **Does it still pay farther off?** `cover_300_lethal`, 60 s, 64 missions. **Holds** by the rule of question 2, **pays** if the kills are higher by more than 2 SE.
8. **24 against 24,** as question 5, with the limit gone.

**If 6, 7 and 8 hold, the limit goes** from the prototype. If 6 fails, it stays, and the maintainer gets both figures: what the wide rule wins when the enemy can be killed, and what it costs when he cannot.

## Results

Logs under `.claude/worktrees/agent-aa9a55ef847646ee3/.hemttout/test/close_contact/`, folder names in brackets, build `5afaf68`. Differences are from shipped, paired by mission. No script error in any panel.

### 1. 80 m: success

128 missions [`P5a`, `P5b`], and 96 more from the panel on the fire order [`P7a`, `P7b`]:

| Squad | Kills of 3 | All three killed | Deaths a soldier | First round after (median, s) |
| --- | --- | --- | --- | --- |
| Shipped | 1.85 | 0.54 | 0.59 | 6.6 |
| **Prototype, the planned 128 missions** | **+0.91 ±0.09** | **+0.35 ±0.04** | **−0.25 ±0.03** | 2.4 |
| Prototype, the 96 later ones | +0.54 ±0.15 | +0.21 ±0.06 | −0.15 ±0.04 | |
| Prototype, all 224 | +0.75 ±0.08 | +0.29 ±0.03 | −0.20 ±0.02 | |
| Arma's handling, all 224 | +0.76 ±0.09 | +0.31 ±0.03 | −0.22 ±0.02 | 2.7 |

- **It clears the mark in both runs,** +0.5 kills and −0.13 deaths, the second only just. All 224 missions together give the fairest size: **as good as Arma's handling** (−0.01 ±0.09 kills, +0.02 ±0.03 deaths against it).
- **It works the way it was meant to.** In the first ten seconds a soldier spends 0.5 s on a run instead of 2.7, and 3.2 s on one knee with the enemy in view instead of 1.5. He fires 8.0 rounds instead of 4.1.
- **Both frame rates agree:** +0.81 ±0.13 at 60 fps, +1.00 ±0.13 at 30.
- **Not together with Fight From Cover.** A squad with both settings kills 0.31 ±0.11 fewer than one with this rule alone, and loses 0.08 ±0.04 more. *Why was not examined, and it is one run.* Play one at a time.

### 2. 200 m: it holds, and does nothing

128 missions [`P6a`, `P6b`]:

| Squad | Kills of 3 | Deaths a soldier |
| --- | --- | --- |
| Shipped | 1.91 | 0.21 |
| **Prototype** | +0.02 ±0.11 | +0.01 ±0.02 |
| **Prototype without its limit of range** | **+0.72 ±0.10** | **−0.01 ±0.02** |
| Fight From Cover | +0.34 ±0.13 | −0.02 ±0.02 |
| Prototype and Fight From Cover | +0.45 ±0.12 | −0.05 ±0.02 |
| Arma's handling | +0.68 ±0.11 | +0.07 ±0.03 |

**In this scene the limit of range costs the whole gain.** Without it the rule wins as many kills at 200 m as Arma's handling and loses fewer men (−0.09 ±0.03, exploratory). That led to the [second round](#6-to-8-the-second-round-the-limit-of-range-stays), where the limit earned its place after all.

### 3. Elsewhere at 80 m: it holds in all four scenes

32 missions each [`X1` to `X4`]. What the study's arms do there is in [the research record](../research/close_contact.md#does-it-hold-elsewhere-at-close-range).

| Scene | Shipped, kills / deaths | Prototype, kills | Deaths a soldier |
| --- | --- | --- | --- |
| No cover at all | 2.09 / 0.58 | +0.44 ±0.23 | **−0.16 ±0.06** |
| Walls that hide a standing man | 0.66 / 0.65 | **+1.83 ±0.20** | **−0.28 ±0.05** |
| Ambushers who advance | 2.81 / 0.28 | +0.05 ±0.12 | −0.07 ±0.05 |
| Six ambushers | 0.05 of 6 / 1.00 | +0.23 ±0.11 | −0.02 ±0.01 |

Against six, every squad is wiped out whatever it does. So the scene shows that answering costs nothing there, and no more than that.

### 4. An enemy who cannot be beaten at 80 m: it saves lives

52 missions, 28 at 60 and 24 at 30 fps, first 20 s, ambushers who take no damage [`U1a` to `U1d`]. 18 missions at 60 fps fell under the frame floor while other work ran, and were left out and replaced.

| Squad | Deaths a soldier | Rounds a soldier |
| --- | --- | --- |
| Shipped | 0.65 | 7.2 |
| **Prototype** | **−0.14 ±0.04** | +6.6 ±0.7 |
| No Reactive Cover | +0.03 ±0.05 | +3.3 ±1.0 |
| Neither run nor stance orders | −0.21 ±0.06 | +12.4 ±1.5 |
| Arma's handling | −0.10 ±0.05 | +7.8 ±1.1 |

So at 80 m the run does not pay even where shooting back wins nothing. This is the scene that would have shown it.

### 5. 24 against 24: it passes, and leans the right way

Two batches of ten pairs at each frame rate, the setting on against off, each with the same build against itself beside it [`tmp/runner_tf/.hemttout/test/ab/`: on `ab1-43066fb6995f`, `ab1-c550bf2588c3` at 30 fps, `ab1-dbaf8b92a5d3`, `ab1-bbd4cefafdbb` at 60; control `ab1-e7e53bb6e772`, `ab1-008a5b7bccf8`, `ab1-0824a86626c6`, `ab1-07e7b8223c83`]. **A deviation from the plan:** one batch a rate was planned. The first at 30 fps had two lost attacks with the setting on, and the first at 60 fps was better than chance in everything. So I ran both again. Pooled, 40 pairs each:

| Measure | Off | Setting on | Same build against itself |
| --- | --- | --- | --- |
| Defenders dead after 60 s, of 24 | 10.3 | **+2.9 ±0.8** | −0.6 ±0.6 |
| Attackers dead after 60 s, of 24 | 3.5 | −0.5 ±0.5 | 0.0 ±0.3 |
| Attackers alive at the end | 0.79 | +0.02 ±0.04 | −0.01 ±0.02 |
| Defenders alive at the end | 0.18 | −0.04 ±0.03 | +0.03 ±0.02 |
| Ground gained by the attackers, m | 61 | +10 ±4 | −5 ±3 |
| Cover moves asked for | 94 | **−16 ±4** | +3 ±3 |
| Attackers' time in stops of 4 s or more, share | 0.40 | −0.01 ±0.01 | 0.00 ±0.01 |

- No script error. Attacks that lost more than half their men: 2 of 40 with the setting on, 4 of 40 with it off beside them, 0 of 80 in the control.
- **The fight is decided sooner.** Both sides have the setting, and the nearest enemies there are 80 to 130 m apart, so the rule acts at part strength.
- Survivors and standing share lie within the control's spread. The gain in ground is 2.4 standard errors, *a lean and no more*.

### 6 to 8. The second round: the limit of range stays

**Questions 6 and 8 fail, so the limit stays,** by the rule written beforehand. In a small ambush by an enemy who can be killed, the rule without a limit pays at every range tried. Against one who cannot, and in a large fight, it costs lives:

| Scene, *without the limit* | Missions | Kills | Deaths a soldier | Arma's handling |
| --- | --- | --- | --- | --- |
| 200 m [`P6a`, `P6b`] | 128 | **+0.72 ±0.10** | −0.01 ±0.02 | +0.68 / +0.07 |
| 300 m [`V2a`, `V2b`] | 64 | **+0.84 ±0.15** | 0.00 ±0.02 | +1.12 / +0.07 |
| 200 m, ambushers who take no damage, 20 s [`V1a`, `V1b`] | 48 | | **+0.08 ±0.02** on 0.13 | +0.15 ±0.03 |

- **It keeps 43% of what bCombat saves there.** The mark was three quarters, failure under a half. At 80 m the opposite holds: against the same enemy the rule saves lives (question 4), because the run it replaces is deadlier than staying.
- **24 against 24 without the limit: the attackers pay.** 20 pairs, ten at each frame rate, against the setting off [`ab1-5ef38399d348`, `ab1-cc24b6c3099f`]. After 30 s 2.3 ±0.5 more of the 24 are dead, at the end 3.4 ±1.3 more (4.0 with the setting off), and 0.14 ±0.05 fewer of them survive. The same build against itself moves by 0.01 ±0.02. 2.3 ±0.7 more defenders die in the first half minute too, but no more by the end. *These two batches had no control of their own beside them. The four control batches of question 5 ran in the same night.*
- **So the first ambush at 200 m was not the whole picture.** A squad that meets three men in the open wins by shooting back at once. Attackers who cross toward a line of defenders, and do the same, stay in the open for them. *That reading is inferred from the two results, not traced.*
- **An idea left untried:** a rule that ends the answer when it does not work, for example after some seconds without fewer rounds coming in. It might keep the gain at 200 m without the price.

## Recommendation

**Worth a playtest,** by the rule set beforehand: question 1 succeeds and questions 2 to 5 hold. Nobody has played it. The default stays off.

## What to try in a playtest

Turn on *Experimental: Answer Close Fire* alone, under **Cover & Stance**. Leave *Fight From Cover* off. The server decides it, and a change takes effect at once.

1. Send an AI squad of six across open ground towards low walls or sandbags, three riflemen 60 to 100 m behind them in the other side's hands. Watch from Zeus.
2. The same through a village, with walls a man cannot see over. Shipped bCombat did worst there.
3. The same scene as 1 with a machine gun among the three, which no test had.

| Look for | It works | It has gone wrong |
| --- | --- | --- |
| The first rounds | He turns, takes a knee and fires within two or three seconds | He stands or kneels for seconds without firing |
| Cover | He takes it when he loses sight of the enemy, runs dry or the fire gets heavy | He never goes to cover, or runs out of it to shoot |
| The squad | The fight is over in 10 to 20 seconds, one way or the other | Men die on one knee in the open, one after the other, with a wall beside them |
| Farther than 150 m | Nothing changes | Men stay up under fire from far off |

To see the decisions, turn on **Enable Debug Logging** with **Debug Levels** `30` and look for `cover decision` lines whose winner is `answer`.

## Known limits

- **It makes close fights faster, also for the enemy,** who has the setting too when he is an AI soldier of bCombat.
- **At 200 m the fight is as before,** and between 100 and 150 m the shot is worth less by the metre.
- **Against six ambushers nothing helps.** The squad dies either way.
- **Not measured:** night, machine guns, towns, a player's squad, soldiers on a headless client in a fight. The guards are tested on the server.
- **The gap in Fight From Cover is still open** (a man who stood up and then finds one knee enough goes flat for one to four seconds). It was left as it is, so that this branch measures the prototype that its record describes.

## Checks

| Check | Build | Result |
| --- | --- | --- |
| `hemtt check`, `hemtt build --no-bin`, self-test | `fac073b` | Pass |
| Full suite with a headless client, setting off | `fac073b` | **97 of 98,** no script error, `test_hc_locality` passed. `test_cover_launch_waypoints` failed, a test on the list of unreliable ones |
| That test alone, ten times each | `fac073b`, the same with the setting on, and the base `883316b` | Failed 1, 2 and 1 times, on the same line |
| `test_answer_fire` | `b2fe1a6` | Pass, 6 of 6, and in the suite |
| `addons/` after `5afaf68` | | Unchanged, so the panels and the suite ran on the delivered code |
