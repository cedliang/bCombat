# Two contact postures to try: look before lying down, and fight from cover

[Roadmap](../decision_roadmap.md) · 24 December 2026 · Base `fe3461f`, whose `addons/` is v1.29 (`67a037c`) · Work `claude/contact_posture` · Prototypes, both off by default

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
