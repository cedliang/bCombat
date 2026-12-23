# Two contact postures to try: look before lying down, and fight from cover

[Roadmap](../decision_roadmap.md) · 24 December 2026 · Base `fe3461f`, whose `addons/` is v1.29 (`67a037c`) · Work `claude/contact_posture` · Prototypes, both off by default · Measured, waiting for a playtest

## Decision and scope

The [first-contact review](../research/first_contact.md) found that a bCombat squad ambushed at 200 m behind low walls kills 0.7 fewer of three enemies in a minute than the same squad without Reactive Cover, for no fewer dead. Two things hold it back:

- **It lies down before it has looked.** Most soldiers are flat within three seconds of the first close round, and half do not yet know the shooter.
- **It lies blind behind the wall.** Each soldier spends 12 s of the minute lying still where he cannot see the enemy, against 2 s without Reactive Cover. To rise he waits for three to nine seconds without a close round. Steady fire does not give him that.

Each half gets its own experimental setting, so the maintainer can play either alone. Neither needs the other. **Off by default, both leave the mod as it is.**

| Setting | What the soldier does |
| --- | --- |
| `bcombat_allow_contact_look`, *Experimental: Look Before Lying Down* | The first close round finds him up: he takes one knee for up to six seconds instead of going flat |
| `bcombat_allow_hold_fight`, *Experimental: Fight From Cover* | Holding cover without a view, he may rise and fire while rounds are still coming in |

Unchanged: the run to cover, the choice of cover, the stance rules, and the suppression model. The mode of the group (YELLOW or RED) makes no difference in either prototype unless the runs below give a reason.

## Evidence before implementation

All from the review's logs of 23 December, 240 squads of v1.29 at each frame rate, ambushers who can be killed, 60 s.

- **The blind time is the prototype's to use.** 68% of it is a soldier in a cover hold, without a task, who has seen an enemy himself less than 30 s ago. Those are the conditions the voluntary rise already asks for. What he lacks is the lull. 77% of the blind time follows a close round by less than 3 s.
- **The pressure is moderate.** Suppression in the blind time is under 30 for 30% of it, 30 to 65 for 55% and above 65 for 15%.
- **A lying soldier finds the shooter nearly as fast, but shoots later.** The first shot comes after 5.7 s against 4.4 s without bCombat's stance orders. How long a look needs is in the table below: 89% know the shooter 4 s after the first close round, 96% after 6 s.
- **Arma turns him to the fire by itself.** Without Reactive Cover the median soldier points 34° away from the nearest ambusher 1 s after the first close round and 4° after 3 s. So the look gives no command to face the fire. *Where he runs to cover first, he faces it 6 s after the round.*
- **Expect little from the look with Reactive Cover on.** Taking out every stance order bought 0.1 kills of the 0.7 there, because a soldier who has cover nearby runs to it first and is over the look by the time he arrives. Its place is open ground and the squad that does not take cover.

## Design

### Look before lying down

`bcombat_fnc_stance_set` asks one question at the one place where it would lie him down: does his look still hold? All its other rules are decided first and stay as they are: hops and walks to cover, a peek, a duck behind his own cover, the crouch near a known enemy, on a roof, or where the prone muzzle is blocked, and no stance at all for a throw, a grenade, a captive or a player.

- **It starts** with the first close round after 15 s without one, if he is standing or crouching.
- **It ends**, and he goes flat, when he is hit, when a round passes within 1 m, when his suppression is above 60, when he has placed the shooter himself and one knee neither shows him the shooter nor clears his muzzle, or after 6 s.
- **Why 6 s:** by then 96% know the shooter, and the first shot without stance orders comes after 4.4 s. Longer would add exposure without adding knowledge.
- **State:** `bcombat_contact_look` on the soldier, `[since, until]`. Cleared by `suppression_reset`, which also runs when the soldier changes machine. No new command, no dice. `setUnitPosWeak` stays with the suppression step.

### Fight from cover

The shared comparison of voluntary actions already offers a holder without a view a rise beside staying, priced by the torso he uncovers, the age of his sighting and his suppression. Two gates in front of it wait for a lull. With the setting on, a soldier who is under fire passes them. **The same comparison then decides whether he comes down again.**

- **Who:** the holder of a bCombat cover hold in `STOP`, shot at within his own lull time, suppression at most 60, not hit in the last 5 s, and down for 1 s (the boldest) to 4 s (the most cautious) since he last came down.
- **When:** once a second while he is suppressed, on the tick that already lowers his suppression. The maintenance pass, every 3 s, comes round too seldom for the gap between two bursts.
- **The pressure is a cost.** Staying down is worth `suppression × (0.4 − 0.2 × boldness)`, as in a lull. Under fire it counts 0.4 of that, because lying there does not bring the suppression down while the rounds keep coming. An even-tempered soldier behind a low wall rises up to the limit of 60, the most cautious one up to about 50.
- **The rise itself** is the existing one, with every permission rechecked at the start. An ordinary look is called off by the next close round. This one is not. Suppression above 65 or a hit still puts him down.
- **He finishes his burst.** On v1.29 a near round puts a kneeling soldier flat behind his wall for three seconds, even while he has the enemy in his sights. With the setting on, a holder who kneels with a shot that he would lose by lying down is treated as risen: he stays up for the fire task, and without a task for up to 8 s while the comparison prefers it. Then he comes down and rests.
- **If he saw nothing,** the old rule holds: no second look on the same sighting.
- **State:** the pending plan carries the mark `pressed`. On the soldier, `bcombat_hold_fight_down` (when he last came down) and `bcombat_hold_fight_stay` (since when he has stayed up), both cleared by `suppression_reset`. No new command, no dice.

**What the pilots changed.** The first version opened the gates and nothing else, and hardly acted: 0.1 rises a soldier in a minute, and the blind time stayed at 12 s. A trace of every blind moment gave the reasons. The soldier was in his rest after a task (20%), under heavy fire (20%), getting up (13%), or waiting for the next maintenance pass (6%). And he went blind four times a minute, because each near round laid him flat again: half of all blind spells began with a soldier who had a shot. The rest, the tick and the stay on one knee come from that. The constants above were set on these pilots, which are not counted below.

### Functions touched

| File | Function | Change |
| --- | --- | --- |
| `lib/suppression.sqf` | `bcombat_fnc_bullet_incoming` | One line: note the round for the look |
| | `bcombat_fnc_contact_look_note`, `bcombat_fnc_contact_look_holds` | New |
| | `bcombat_fnc_stance_set` | One condition on the choice of *Down* for the look, one line after the choice for the fight |
| | `bcombat_fnc_suppression_pfh_tick` | One line in the recovery tick: weigh a rise |
| | `bcombat_fnc_peek_clear` | One line: when he came down |
| | `bcombat_fnc_suppression_reset` | Clears the records |
| `lib/initiative.sqf` | `bcombat_fnc_hold_fight_due`, `_step`, `_keeps`, `_stays` | New |
| | `bcombat_fnc_initiative_offer` | The gates before the comparison |
| | `bcombat_fnc_initiative_opening` | Passes the mark on, and never proposes the walk to a cover edge under fire |
| `lib/utility.sqf` | `bcombat_fnc_recover_value` | New, the value of staying down |
| | `bcombat_fnc_opening_choice` | Uses it |
| `lib/task.sqf` | `bcombat_fnc_held_fire_intact`, `bcombat_fnc_opening_probe` | Know the mark |
| | `bcombat_fnc_task_fire_update_peek` | A kneeling holder with a shot counts as risen |
| `config.sqf` | | Two settings |

`suppression_step` itself, the skill bookkeeping, the landing review and the cover retry are not touched.

## Criteria, written before the runs

The scenes are those of the review's [arms probe](../research/probes/first_contact/arms/arms.sqf): a squad of six walks into three ambushers, nine squads side by side, the arms sharing every mission. The build is one commit with both settings in it. Every soldier's arm decides whether he has them. Differences are paired within missions, with the standard error (SE) over missions. "Shipped" is v1.29's behaviour, both settings off. **A pilot is never counted.** Missions below 55 fps (60 fps runs) or 27 fps (30 fps runs) are run again before anything is read.

### 1. Is the fight won again?

`cover_200_lethal`: 200 m, low walls, ambushers who can be killed, YELLOW, 60 s. 40 missions of three waves at each frame rate. Of nine squads, two are shipped, two fight, two do both, and one each looks, has Reactive Cover off, and has Arma's handling. Read for each prototype and for both together, the two rates pooled:

- **Success:** at least 0.36 more kills a squad than shipped (half of the 0.71 that Reactive Cover costs) and more than 2 SE above zero, **and** deaths a soldier up by no more than 0.02 or by less than 2 SE.
- **"Most of it back",** which is what was asked for: at least 0.5 more kills with the same condition on deaths. I report which of the two was reached.
- **Failure:** fewer than 0.2 more kills, or deaths up by more than 0.04 and more than 2 SE.
- **In between:** a part of the effect. It then depends on questions 2 and 3.

### 2. What survival is given up?

`cover_200` with ambushers who cannot be killed, 20 s, 24 missions of four waves at each rate, the same arms. Shipped halves the deaths there: 0.13 a soldier against 0.25 for Arma's handling. This run measures that saving again.

- **Success:** the prototype keeps at least three quarters of the saving.
- **Failure:** it keeps less than half.

### 3. Does it hold beyond this scene?

`cover_80_lethal` and `open_200_lethal`, 60 s, 16 missions of three waves at each frame rate. At 80 m a rise is most likely to be punished: the ambushers hit far more often. Open ground is where the look must earn its place, since nobody there has cover to run to, and where kneeling costs the most.

- **Holds:** kills no lower than shipped by more than 2 SE, and deaths not higher by more than 0.04 and more than 2 SE.
- **Breaks:** either of the two.
- The look **earns its place** only if it gains at least 0.3 kills on open ground or in question 1, each with its condition on deaths.

### 4. RED against YELLOW

`cover_200_lethal` in RED, 20 missions at each rate, set against question 1. A prototype gets a mode switch only if its effect on kills or on deaths differs between the modes by more than 2 SE **and** the two modes would then get different answers from the criteria above.

### 5. A larger fight

One standard 24 against 24 batch, both settings on, ten pairs, against the same-build control. A difference in standing share below 0.05 is no evidence at this size. It passes if there is no script error, no soldier is left in a hold or a forced stance, and standing share, losses and rounds lie within the control's spread.

## Results

All panels ran on build `04672d8`, before the branch took in `master`'s later changes. Differences are from shipped, with the standard error over missions. The numbers come from [`read_postures.py`](../research/probes/first_contact/arms/read_postures.py) on the logs under `.claude/worktrees/agent-aa9a55ef847646ee3/.hemttout/test/first_contact_arms/`, folder names in brackets.

**Verdicts**

*Corrected on 24 December after 704 clean missions. [What was wrong and how it was found](#read-again-by-wave-and-by-field).*

- **Fight From Cover is worth a playtest.** At 200 m it wins back about half of the gap to Arma's handling (+0.31 ±0.08 kills), a little below the mark of 0.36, and loses slightly fewer men. It holds at 80 m and on open ground, without a gain shown there.
- **Look Before Lying Down misses its mark.** It adds nothing at 200 m with cover, and on open ground 0.2 kills where 0.3 were asked for. At 80 m it does no harm: the losses in the table of question 3 came from the fields it stood on.
- **Neither gets a mode switch.** The runs show no difference between RED and YELLOW.

### 1. Is the fight won again? Half of it

83 missions at 60 and 30 fps [`BL60`, `BL60b`, `BL30`], 60 s, ambushers who can be killed.

| Squads | Kills of 3 | All three killed | Deaths a soldier | Hits taken a soldier | Rounds a soldier | Lying still, cannot see (s) |
| --- | --- | --- | --- | --- | --- | --- |
| Shipped | 1.93 | 0.52 | 0.22 | 1.32 | 14.2 | 12.1 |
| **Fight** | 2.32 (**+0.39 ±0.08**) | 0.68 (+0.16 ±0.03) | 0.17 (−0.05 ±0.01) | 1.15 (−0.17 ±0.06) | +0.9 ±0.4 | 8.3 |
| **Look** | 2.06 (**+0.13 ±0.08**) | 0.57 (+0.05 ±0.04) | 0.21 (−0.01 ±0.02) | 1.26 (−0.07 ±0.08) | −0.3 ±0.5 | 11.9 |
| **Both** | 2.35 (**+0.41 ±0.08**) | 0.69 (+0.17 ±0.03) | 0.17 (−0.05 ±0.01) | 1.12 (−0.20 ±0.06) | +0.9 ±0.4 | 8.3 |
| Reactive Cover off | 2.66 (+0.73 ±0.08) | 0.84 (+0.32 ±0.03) | 0.20 (−0.03 ±0.01) | 1.50 (+0.17 ±0.09) | +2.0 ±0.5 | 1.4 |
| Arma's handling | 2.71 (+0.77 ±0.08) | 0.88 (+0.36 ±0.03) | 0.23 (+0.01 ±0.02) | 1.43 (+0.11 ±0.08) | +1.4 ±0.5 | 1.1 |

- **Fight: success,** just over the mark of 0.36. By frame rate +0.46 ±0.10 at 60 fps and +0.31 ±0.11 at 30 fps. Using both arms that have the setting against both that do not: +0.34 ±0.06 kills and −0.04 ±0.01 deaths, which puts the true size *close to the mark, on either side of it*.
- **Look: failure** by the mark of 0.2 kills. The four-arm contrast gives +0.08 ±0.06.
- **8 s blind remain.** That is what separates the prototype from a squad without Reactive Cover. He still goes flat for the first burst, rests between rises, and stays down under heavy fire.

**A deviation from the plan.** I had read the 60 fps run before I noticed that 13 of its 40 missions ran at 52 to 55 fps, because my own larger fight was running beside it. They were left out and 16 new missions added. The full first run gave the fight +0.43 ±0.11.

### 2. What survival is given up? None

40 missions at 60 and 30 fps [`BU60b`, `BU30`, `BU30b`], the first 20 s, ambushers who cannot be killed.

| Squads | Deaths a soldier | Hits taken a soldier | Rounds a soldier |
| --- | --- | --- | --- |
| Shipped | 0.14 | 0.99 | 5.7 |
| Fight | −0.02 ±0.01 | −0.07 ±0.04 | +1.7 ±0.3 |
| Look | −0.01 ±0.01 | +0.04 ±0.05 | +0.2 ±0.3 |
| Both | −0.01 ±0.01 | −0.01 ±0.04 | +1.7 ±0.2 |
| Reactive Cover off | +0.06 ±0.01 | +0.42 ±0.07 | +3.7 ±0.3 |
| Arma's handling | **+0.10 ±0.02** | +0.70 ±0.07 | +4.5 ±0.3 |

**Success for both.** The saving of 0.10 deaths a soldier is kept whole, and a loss of a quarter of it lies outside two standard errors.

The first run at 60 fps [`BU60`] was starved in all 24 missions, and 8 of the 24 repeats again. So 60 fps rests on 16 missions instead of 24. The starved missions agree with the clean ones.

### 3. Does it hold beyond this scene? The fight does

32 missions each, 60 and 30 fps, 60 s.

| Scene | Squads | Kills of 3 | Deaths a soldier |
| --- | --- | --- | --- |
| 80 m, low walls [`E60`, `E30`] | Shipped | 2.04 | 0.55 |
| | Fight | **+0.33 ±0.12** | **−0.10 ±0.03** |
| | Look | −0.25 ±0.14 | +0.04 ±0.04 |
| | Both | +0.26 ±0.11 | −0.07 ±0.04 |
| | Reactive Cover off | +0.24 ±0.15 | −0.07 ±0.04 |
| | Arma's handling | +0.80 ±0.12 | −0.25 ±0.04 |
| 200 m, open ground [`O60`, `O30`] | Shipped | 2.52 | 0.26 |
| | Fight | −0.04 ±0.10 | −0.01 ±0.02 |
| | Look | +0.21 ±0.10 | −0.05 ±0.03 |
| | Both | +0.18 ±0.09 | −0.05 ±0.02 |
| | Reactive Cover off | −0.07 ±0.11 | +0.01 ±0.02 |
| | Arma's handling | +0.31 ±0.07 | −0.05 ±0.03 |

- **Fight holds in both.** At 80 m, where a rise was most likely to be punished, it saves lives as well: the ambushers die sooner. On open ground nobody holds cover, so it does nothing.
- **Look holds in both,** since neither loss at 80 m is beyond two standard errors. It does not gain the 0.3 kills it needed to earn its place.
- **Exploratory, not a criterion:** with both arms that look against both that do not, open ground gives +0.21 ±0.06 kills, +0.09 ±0.03 squads that kill all three and −0.045 ±0.018 deaths. The effect is probably real and small. The whole gap to Arma's handling there is only 0.31. At 80 m the same contrast gives −0.16 ±0.09 kills.
- **At 80 m bCombat costs lives as well as kills,** and Reactive Cover is only a part of it: 0.24 of the 0.80 kills and 0.07 of the 0.25 deaths. *What the rest is was not examined.* It is a question for the first-contact work, not for these settings.

An enemy who advances was tried in one pilot mission. Nearly every squad killed all three, so the scene cannot tell the arms apart and was not run.

### 4. RED against YELLOW: no switch

41 missions in RED [`R60`, `R60b`, `R30`] against the 83 of question 1 in YELLOW, the same scene, 60 s.

| Squads | Kills in YELLOW | Kills in RED | Deaths a soldier in YELLOW | Deaths a soldier in RED |
| --- | --- | --- | --- | --- |
| Shipped | 1.93 | 1.85 | 0.22 | 0.24 |
| Fight | +0.39 ±0.08 | +0.30 ±0.13 | −0.05 ±0.01 | −0.05 ±0.02 |
| Look | +0.13 ±0.08 | +0.12 ±0.15 | −0.01 ±0.02 | +0.00 ±0.03 |
| Both | +0.41 ±0.08 | +0.36 ±0.13 | −0.05 ±0.01 | −0.03 ±0.02 |

The largest difference between the modes is 0.09 ±0.15 kills, less than one standard error. So a prototype that holds in one mode is used in both. **Restraint in YELLOW needs no rule of its own here:** the fight lets a soldier answer fire he is already under, and it does not move him out of his cover.

RED at 60 fps was starved as well: 15 of its first 20 missions, replaced by 16 clean ones. On its own the RED run would put the fight between "failure" and "success", with half the missions of question 1.

### 5. A larger fight: nothing breaks

One batch of ten pairs of 24 against 24 at each frame rate, both settings on [`tmp/runner_tf/.hemttout/test/ab/ab1-8dc73fb19ff7` at 30 fps, `ab1-e57052019547` at 60 fps]. No script error, every mission finished. Pooled differences, with the same-build control beside them:

| Measure | Both settings on | Same build against itself |
| --- | --- | --- |
| Attackers' time in stops of 4 s or more, share | +0.009 ±0.010 | +0.019 ±0.012 |
| Attackers alive at the end | −0.016 ±0.046 | −0.014 ±0.050 |
| Defenders alive at the end | −0.007 ±0.034 | +0.002 ±0.048 |
| Cover holds | +3.6 ±5.1 | +12.5 ±5.2 |
| Attackers' blind time behind cover, share | −0.003 ±0.018 | −0.026 ±0.019 |

Everything lies within the control's spread. The runner has no count of rounds fired. The nearest measure, the time from sight to fire, moved by −0.2 ±1.1 s. The criterion also asks that no soldier is left in a hold or a forced stance. The fight's logs do not list that directly. The tests check it for each prototype, and the counts of holds and blind time above show no build-up.

**This shows that nothing breaks, and no gain either:** ten pairs a rate could not have shown the size of effect found at 200 m.

### Changes of stance

The [firing-range study](../research/skill_hit_curve.md) found that a rifleman's first rounds after a change of stance mostly miss, so I counted the changes and those rounds. YELLOW, 60 s.

| Scene | Squads | Changes a soldier in 60 s | Rounds within 2 s of a change | Hits a round |
| --- | --- | --- | --- | --- |
| 200 m, low walls | Shipped | 10.4 | 32% | 0.131 |
| | Fight | −0.5 ±0.1 | 27% | 0.146 |
| | Look | +0.1 ±0.2 | 34% | 0.139 |
| 80 m | Shipped | 7.1 | 40% | 0.215 |
| | Fight | +0.6 ±0.3 | 35% | 0.257 |
| | Look | +0.1 ±0.4 | 39% | 0.203 |
| 200 m, open ground | Shipped | 8.8 | 16% | 0.145 |
| | Fight | +0.3 ±0.3 | 17% | 0.150 |
| | Look | **+1.2 ±0.4** | 21% | 0.150 |

The fight steadies him: fewer of his rounds follow a change, and more of them hit. So its gain comes from better rounds as well as more of them. The look adds a change on open ground, from standing to one knee and then to prone, without a loss in hits a round.

### Read again by wave and by field

*Added on 24 December from `claude/close_contact`, after the hand-back. The tables above stay as they were measured.*

**The panels fought three waves a mission on ground 60 m apart, and a shipped squad does better where a fight has already been.** At 80 m shipped bCombat kills 1.62 of the three in its first wave and 2.42 in its third, while Arma's handling stays level. So I read every panel again by wave. Kills, difference from shipped, first wave and then the later two:

| Scene | Fight: first | Later | Look: first | Later | Arma's: first | Later |
| --- | --- | --- | --- | --- | --- | --- |
| 200 m, low walls, YELLOW | +0.30 ±0.13 | +0.43 ±0.09 | −0.09 ±0.15 | +0.23 ±0.11 | +0.72 ±0.11 | +0.80 ±0.11 |
| The same in RED | +0.51 ±0.22 | +0.20 ±0.13 | | | +0.98 ±0.21 | +0.88 ±0.11 |
| 80 m, low walls | +0.77 ±0.23 | +0.12 ±0.13 | −0.97 ±0.27 | +0.11 ±0.19 | +1.28 ±0.19 | +0.56 ±0.16 |
| 200 m, open ground | +0.34 ±0.16 | −0.23 ±0.13 | +0.27 ±0.19 | +0.18 ±0.09 | +0.64 ±0.11 | +0.15 ±0.09 |

Deaths a soldier at 80 m in the first wave: Fight −0.20 ±0.05, Look +0.23 ±0.05, Arma's −0.40 ±0.06. Where the enemy cannot be killed the waves do not differ.

**The first waves at 80 m mislead as well.** They put each arm on the same three or six of the nine fields in every mission, and at 80 m [the fields are not equal](../research/close_contact.md#at-80-m-the-fields-are-not-equal-and-what-that-did-to-first-waves): a squad on fields 1, 4 and 7 kills 0.5 fewer than one on the others. Look stood only on those, and Arma's only on the best three. On the fields it shares with shipped, the first-wave effect of Fight at 80 m is +0.34 ±0.32 kills and −0.13 ±0.08 deaths, and that of Look −0.59 ±0.30 and +0.16 ±0.07. At 200 m the fields are alike.

**So both prototypes were run again on clean missions:** one wave each, every arm on every field equally often [`.hemttout/test/close_contact/`].

| Scene | Missions | Squads | Kills of 3 | Deaths a soldier |
| --- | --- | --- | --- | --- |
| 200 m, low walls [`P3a`, `P3b`, `P6a`, `P6b`] | 256 | Shipped | 2.02 | 0.22 |
| | | Fight | **+0.31 ±0.08** | **−0.04 ±0.02** |
| | | Arma's handling | +0.56 ±0.08 | +0.07 ±0.02 |
| 80 m, low walls [`P1`, `P2`, `P4`, `P5`] | 448 | Shipped | 1.80 | 0.60 |
| | 256 | Fight | +0.13 ±0.10 | −0.04 ±0.03 |
| | 128 | Look | +0.34 ±0.14 | −0.07 ±0.04 |
| | 448 | Arma's handling | +0.94 ±0.06 | −0.25 ±0.02 |

**What changes in the verdicts**

- **Fight From Cover at 200 m: a gain of about 0.3 kills and a small one in lives.** It is a little below the mark of 0.36, so by the criterion *in between* and no longer *success*. It is well beyond chance, and it keeps its case for a playtest.
- **Fight From Cover at 80 m: it holds, and its gain is not shown.** The +0.33 of the table above and the +0.77 of the first waves do not come back. Few soldiers there live long enough behind a wall to rise from it.
- **Look Before Lying Down at 80 m: the harm was an artefact.** It came from first waves on the worst fields. On clean missions it leans the other way. It still does not reach the mark set for it, which asked for 0.3 kills at 200 m or on open ground.
- **Where this differs from the coordinator's recount** (`docs/workpad/evening_round.md`, *Two contact postures*): the first-wave figures are the same to the last digit. The reading is not. The recount takes them as the clean figures and concludes that Fight is well above its mark at 80 m and that Look is harmful there. Neither holds up. Its gap to Arma's handling at 80 m, 1.28 kills and 0.40 lives, is too large for the same reason: 0.94 and 0.25 on clean missions.
- **For close range there is now a better candidate,** which changes the decision that costs the lives there: [Answer Close Fire](answer_close_fire.md).

## What to try in a playtest

*Nobody has played either prototype.* Both settings are on the addon options page under **Cover & Stance**. The server decides them, and a change takes effect at once, also in a running mission. Stay within bCombat's detail distance of the squad you watch: soldiers farther from every player do not weigh a rise.

**Turn on *Experimental: Fight From Cover* alone first.** Leave Reactive Cover Under Fire and Initiative in Lulls on, as they are by default.

1. Send an AI squad of six across open ground towards a line of low walls or sandbags, with three riflemen 150 to 250 m behind it in the other side's hands. YELLOW and any speed will do. Watch from Zeus or join as a rifleman of another group.
2. Play the same scene at 80 to 100 m, where it did no harm in the tests and changed little.
3. Then a village: windows, corners and low garden walls together.

| Look for | It works | It has gone wrong |
| --- | --- | --- |
| Rising | A man goes flat, waits a few seconds, comes to one knee, fires a burst of up to 8 s and goes down | He bobs up and down every second or two, or the whole wall rises at the same moment |
| Heavy fire | A machine gun on his wall keeps him flat | He rises into it |
| After a hit | He stays down for at least 5 s | He is up again at once |
| Orders | A new waypoint, a hold-fire order or a mission stance takes effect at once | He stays on his knee at the wall |
| The squad | The fight ends sooner | It gets stuck at the wall for longer than with the setting off |

**Then *Look Before Lying Down*, alone, on open ground** without walls nearby. A man who is shot at should take a knee, turn to the fire and shoot, and lie down after about six seconds. It has gone wrong if he kneels there while rounds strike around him, or kneels where he cannot see anything. Few will notice it behind cover, and the measurements say it does nothing there.

To see the decisions, turn on **Enable Debug Logging** with **Debug Levels** `7,70` and look for `opening`, `peek enter` and `peek clear`.

## Known limits

- **A gap to close if the fight is kept.** When a soldier who rose to his full height finds that one knee is enough, the old rule ends the rise. The prototype then counts him as having come down, and he goes flat for one to four seconds with a shot he could have taken from his knee. I saw it in the trace and left it, so that all panels ran on one build.
- **8 s of blind time are left** of the 12 s. The largest parts seen in the trace were the rest after a rise and heavy fire.
- **The fight is for AI-led squads only,** like the voluntary rise it extends. The look also applies to AI soldiers in a player's squad, like the prone stance it delays.
- **Not measured:** taller cover, an enemy who moves, night, machine guns against the wall, soldiers on a headless client in a fight. The guards are tested on the server.
- The look asks for his stance in the weak form, which Arma takes back within a frame when his group's behaviour is not COMBAT. bCombat's other stances under fire have the same limit.

## Checks

| Check | Build | Result |
| --- | --- | --- |
| Panels for questions 1 to 5 | `04672d8`, before the merge of `master` | Above |
| Full suite with a headless client, both settings off | `04672d8`, before the merge | 90 of 93, no script error, `test_hc_locality` passed. `test_halt_position`, `test_hc_cover_launch` and `test_cover_launch_waypoints` failed; all three fail by turns on `master` too, see below |
| `hemtt check`, `hemtt build --no-bin`, self-test | `9548a66`, after the merge | Pass |
| `test_hold_fight` | After the merge | Pass, 8 of 8 runs |
| `test_contact_look` | After the merge | Pass, 10 of 10 runs |
| `test_opening`, `test_initiative_guards`, `test_settings_init`, `test_t9_suppression`, `test_phase2_cover_stance`, `test_framework_guards` | After the merge | Pass |
| Full suite after the merge | | **Not run.** It belongs with the merge |

**The three failures of the full suite, repeated alone with the settings off** (`04672d8` against v1.29):

| Test | Failed on the branch | Failed on v1.29 | What failed |
| --- | --- | --- | --- |
| `test_halt_position` | 0 of 10 | 1 of 10 | The same line in the setup on both, before any decision: a wall should screen three points of a crouching man. The [harness study](../research/harness_speed.md) lists it as marginal |
| `test_cover_launch_waypoints` | 2 of 8 | 1 of 8 | On the list of unreliable tests |
| `test_hc_cover_launch` | 0 of 8 | 0 of 8 | On the list: first in a mission, while the client connects |

The two new tests failed now and then when first written, each time because of the scene and not the prototype: no COMBAT behaviour, a wall as high as a kneeling man's muzzle, a sighting 20 s old, and a magazine that ran empty in the middle of the burst. They now set all four.
