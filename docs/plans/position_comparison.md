# One comparison of positions under fire

[Roadmap: one decision model](../decision_roadmap.md#1-decision-model) and [what the body can deliver](../decision_roadmap.md#what-the-body-can-deliver) · Design, 24 December 2026, nothing built · [Replayed the same day](../research/position_replay.md): **it fails its own stop rule, and stage 1 is not to be built as designed** · Base `cd01b80c` · Work `claude/position_comparison`

## In short

- A soldier under fire chooses between *plans*: a place, a posture there, and what he does there. Staying where he is with a shot is one of them. Today it is not on the list.
- Every plan is priced in one unit, over the same ten seconds: **seconds of exposure**. A run costs what the body takes, not its length in metres. A second of aimed fire buys back some seconds of exposure.
- **How many it buys back is where the odds enter.** Outnumbered, a second of fire buys less. Nothing else in the sum depends on the odds.
- First step: price the run by time, with the odds left out. Then the odds. Then cover he can fight from.
- **The fight behind the present advice was six against three, not three against three.** Even odds with usable cover were never measured. This design puts them close to the tipping point.

## Decision and scope

The [close-contact study](../research/close_contact.md) found that at 80 m bCombat takes a soldier off a shot he already has. Its prototype, Answer Close Fire (`docs/plans/answer_close_fire.md` on `claude/close_contact`), wins the loss back. The maintainer [objected](../workpad/body_round.md#the-maintainers-two-objections-to-the-close-contact-result): the gain comes from killing few enemies sooner and need not carry to uneven fights, cover is not one thing, and a decision is worth only what the body delivers.

This record designs the one comparison that would answer all three. It changes nothing. It covers a soldier on foot in an AI-led squad who is under fire, or who holds cover after it. Unchanged: who may be moved, how a move, a hold and a hand-back are executed, and every default.

**Words used here.** *Read* means read in the code at the base. *Measured* means a figure from a named record. *Inferred* is my conclusion. A *hiding* cover protects him and gives no shot. A *fightable* cover protects him when low and gives a shot when he rises.

## Evidence before implementation

### What decides what today

All *read*, unless marked. Files are under `addons/main/lib/`.

| Choice | Where | Scale or rule | Priority | What interrupts it | What it does not know |
| --- | --- | --- | --- | --- | --- |
| **Stay where he is** | `bcombat_fnc_cover_held` (`utility.sqf`), only if hard cover already stands between him and the threat, and under incoming fire only if he is not moving | 65 points low cover, 75 full: the cover score plus 20 for staying | None. It sets a duck of 3 s | The next decision, at most once a second for the same situation | Whether he has a shot. **Exposed ground with a shot is not an option at all** |
| **Press on** | `bcombat_fnc_cover_press_terms`, `bcombat_fnc_cover_choose` (`utility.sqf`) | Up to 25 to 50 points for an advance and up to 10 for commitment, less up to 80 for pressure. A soldier with nowhere to go has no drive, so about 0 | None | As above | A shot in hand |
| **Run to cover** | `bcombat_fnc_cover_score`, `bcombat_fnc_cover_evaluate` (`cover.sqf`), dispatched by `bcombat_fnc_cover_dispatch` (`suppression.sqf`) | 45 or 55 for hard cover, 18 for soft. Minus 1 a metre, minus 1.5 more a metre past 14 m under fire. Plus 15 or 5 for a shot from there, only with the intent to fight | 100 | An order, a lost permission, a throw, death. Not the comparison: a run under way is not weighed again (`bcombat_fnc_evasive_cover`) | How long the run takes, whether a hop will be admitted, his stance, the bearing, what he gives up here |
| **Stance** | `bcombat_fnc_stance_set` (`suppression.sqf`), after the cover decision | Clock. For the first 5 to 10 s of a window *Down*, if the muzzle is clear lying and the nearest known enemy is not within 50 m. Then *Middle*, then *Auto* | None. A hop, a cover move, a live peek and a duck go first | The next close round, one-second recovery ticks | Whether he sees the enemy, has a shot, or will need 0.8 s more to leave |
| **Return fire** | `bcombat_fnc_react_return_fire` (`suppression.sqf`), then `bcombat_fnc_task_fire` | Two dice: general skill, and 100 against his suppression. Range, angle, speed and knowledge gates | 10, or 11 after a hit | Any cover move, at 100 | Cover, stance, odds. It is asked only after *stay* or *press*, or when no cover search could run. **A soldier sent to cover is never asked** (`bcombat_fnc_bullet_react`) |
| **Rise while firing** | `bcombat_fnc_task_fire_update_peek` (`task.sqf`) | Start at suppression 60 or less, drop above 65 | That of the fire task | A hit, a reload, lost sight, hold fire | What the rise costs against staying low |
| **A look from cover** | `bcombat_fnc_initiative_opening` (`initiative.sqf`), `bcombat_fnc_opening_choice` (`utility.sqf`), `lean.sqf` | 0 to 21 points for the view, less the rise, less 0.2 to 0.4 a point of suppression. Only after a lull of 3 to 9 s | 0 | **Any new close round** (`bcombat_fnc_held_fire_intact`) | Whether the lull will ever come |
| **A later position** | `bcombat_fnc_initiative_try` (`voluntary.sqf`), `bcombat_fnc_position_value` (`position.sqf`) | Its own scale of roughly 0 to 35, over 24 s, with travel at 3.5 m/s plus 1 s | 0 | Any reaction | The reactive scale. Needs suppression 25 or less and 2 s of quiet |
| **End of a hold** | `bcombat_fnc_cover_exit_reason` (`task.sqf`), `bcombat_fnc_cover_expiry_choice` (`utility.sqf`) | Clocks and conditions, then a small score: a few points to leave, 15 for a screened opening, up to 0.4 a point of suppression to recover | None | Orders | What the next place would offer under fire |

What follows from it:

1. **There are at least three scales.** A reaction is decided in tens of points, a look in units, a later move in a third set of units. No total from one can be held against another. *Read.*
2. **Four parts can each undo the others' choice.** The cover decision may keep him, the stance rule then lays him where he sees nothing, return fire rolls dice, and the lull rule keeps him from rising. *The parts are read. That they work against each other in one fight is measured only for the first two:* take away the run or the prone order and the other takes its place, take away both and the gap closes ([study](../research/close_contact.md#the-table-of-arms)).
3. **The reaction runs once per window of close rounds, not once per round.** The first round opens a window, and by default another opens after 0.1 s. In steady fire this is nearly the same. The [workpad](../workpad/body_round.md) says "for every round". *Read: `bcombat_fnc_bullet_incoming`.*
4. **The voluntary score is already close to what we want.** It has a horizon, a time to arrive, protection, a view and exposure on the way. What it lacks is measured start times and the odds. *Read.*

### Measured facts the design rests on

- **What a second was worth**, six bCombat soldiers against three ambushers at 80 m, first ten seconds ([table](../research/close_contact.md#the-mechanism-he-is-taken-off-his-shot)):

  | State | Hits taken a second | Rounds a second | Hits against kneeling in view |
  | --- | ---: | ---: | ---: |
  | Kneeling, sees him | 0.13 | 1.66 | 1.0 |
  | On a run | 0.30 | 0.02 | 2.3 |
  | Prone, sees him | 0.24 | 1.07 | 1.8 |
  | In cover, or prone and blind | 0.03 | 0 to 0.19 | 0.23 |

  *These rates are not a clean comparison of postures. The study says so itself: a soldier kneels longer once the enemy is dying.*
- **What the body takes** from rest, to gain 2 m ([costs](../workpad/body_round.md#the-body-study-reviewed)). Crouched: a hop 1.05 to 1.24 s in any direction, `doMove` 1.07 s ahead, 2.0 beside, 3.1 behind. Upright: a hop 1.34 to 1.60, `doMove` 0.94, 1.7, 3.2. Prone: a hop 1.85, `doMove` 2.3, 2.5, 3.4. Then 2.9 m/s crouched or 3.9 upright, and a slide of 0.6 to 0.9 m.
- **What becomes of a run.** Of 4,481 requests 23% were called off, and 45% of those men were dead within ten seconds, against 23% of those who arrived. 2,483 requests came from a man already moving, and only 17% of these began with a hop.
- **A place without a shot is not free.** Soldiers who hide drop out: of 539 holds watched for five seconds or more, 418 never showed a confirmed sight or a linked shot ([cover departures](../research/cover_departures.md#from-shelter-to-the-next-trip)), and behind walls that hide a standing man the shipped squad kills 0.66 of three where the squad without run and prone orders kills 2.8.

### Two corrections to the record

*Both were confirmed by the coordinator and corrected on master the same day. They are kept here because the design rests on them.*

- **The "three against three" of the brief, the workpad and the roadmap was six against three.** [`arms.sqf`](../research/probes/first_contact/arms/arms.sqf) builds six walking soldiers and three ambushers. The scene with six ambushers was six against six. *Read.* This makes the maintainer's objection stronger: the prototype was shown to work at two to one in the soldiers' favour.
- **The prototype was run against six ambushers.** The workpad says it was not. The branch's record lists it: +0.23 ±0.11 kills of six and 0.02 ±0.01 fewer deaths a soldier, with every squad wiped out in every arm. So at even numbers, against ambushers who fire first, nothing tested has helped or hurt much.

### Hypotheses and what would rule them out

- **H1. Time decides the run at close range, before the odds do.** Against ambushers who could not be killed, staying to shoot still saved 0.14 ±0.04 deaths a soldier over 20 s at 80 m. No odds explain that: a kill was impossible. Ruled out if, in replayed fights, runs that were predicted slow do not end worse than runs predicted quick.
- **H2. The odds move the point where the choice flips, and little else.** Ruled out if the best choice at 3 against 10 with usable cover is the same as at 3 against 3.
- **H3. A fightable cover is worth more than a hiding one only if he uses it.** The branch's Fight From Cover together with Answer Close Fire did worse than the latter alone (0.31 fewer kills), so this is open.

### Verify

- What a run costs from a moving start. [Being measured](../research/moving_start.md).
- Whether his own fire lowers the enemy's fire at 80 m without a kill. It would explain the undamageable ambushers. The arms probe already logs the ambushers' suppression.
- Exposure rates at 200 m. The rates above are from 80 m only, and at 200 m the same rule without its range limit *cost* 0.08 ±0.02 deaths against ambushers who could not be killed.
- The cost of `bcombat_fnc_hop_probe` when run before the choice instead of after it.

## Proposed change

### One comparison

**The options are plans.** Each is a place, a posture and an activity that an existing executor can deliver.

| Plan | Executor today | New to the reactive comparison |
| --- | --- | --- |
| Here, on one knee or as he stands, firing | Arma's own fire, the fire task | **Yes** |
| Here, prone, firing | Stance, fire task | **Yes**, instead of a clock |
| Here, low behind cover, and rising to fire | Duck, peek, Fight From Cover if merged | The rise is new |
| Carry on to where he was going | Existing order | No |
| Run to a cover, then hide or rise | `bcombat_fnc_task_move_to_cover` | What he does there is new |
| Smoke | Throw task | No. Stays as it is |

**The unit is a second of kneeling in the enemy's view.** The interval is ten seconds for a reaction. It is the interval the rates were measured over, and it is long enough to hold a run and what follows. For each plan:

> **value = price of fire × aimed seconds − exposed seconds − switching cost**

| Term | Where the value comes from | Replaces |
| --- | --- | --- |
| **Exposed seconds, here and there** | Seconds in each state times its weight from the table above: 1.0 kneeling in view, 0.23 behind cover that stops a round at that height. Protection from `bcombat_fnc_close_cover_probe` against the perceived threat point, never the true one | 45, 55, 18, and the 20 for staying |
| **Exposed seconds on the way** | Start time by stance, bearing and method, plus the rest of the way at the method's speed, less the slide, times 2.3. The method from `bcombat_fnc_hop_probe`, run dry for at most two finalists. Refused means the `doMove` row | 1 a metre, 1.5 a metre past 14 m |
| **Getting up later** | 0.8 s on the next start for a plan that lies him down, counted only if a cover worth running to exists | Nothing today |
| **Aimed seconds** | Seconds left after the start, the run and the first aim in which he has a view and a clear muzzle in that posture. The test is that of the branch's `bcombat_fnc_answer_worth` for *here*, and the fight-stance check in `bcombat_fnc_cover_evaluate` for *there* | 15 and 5 for a shot, the 80 of Answer Close Fire |
| **Price of fire** | One coefficient divided by the perceived odds, below | The suppression step at 25 and 26, the first dice roll |
| **Switching cost** | One second against leaving a plan that is working. None against an order | 10 points fading over 5 s |

**The odds belong in one place, and this is why.** Say each enemy adds the same fire on him. Ten enemies then make every exposed second ten times as dear. A kill takes away one share, whatever the number. Divide by the total fire and it drops out of the exposure, and the price of aimed fire falls as one over the number. If he also counts what a kill spares his comrades, and they draw their share of the fire, the number becomes enemies over friends. *Inferred, by arithmetic. It agrees with the maintainer's objection and says where to put it.*

**What this gives,** with the measured weights, eight aimed seconds for staying, and three and a half at half exposure for a fightable cover. The run is worth it when it is shorter than:

| Perceived odds | Price of fire | To a hiding cover | To a fightable cover |
| --- | ---: | ---: | ---: |
| 1 enemy to 2 friends | 0.60 | 1.4 s | 1.9 s |
| Even | 0.30 | 2.5 s | 2.6 s |
| 2 to 1 against him | 0.15 | 3.1 s | 3.1 s |
| 3 to 1 or worse | 0.10 | 3.3 s | 3.3 s |

- **The price of 0.30 at even odds is an example, not a result.** It has to be fixed from logs before a run.
- **No odds make a run longer than about 3.7 s pay within ten seconds.** At that length he takes as much on the way as he would have taken by staying. This holds whatever the price.
- **The same barrier 6 m away takes** 2.4 to 2.6 s by a hop from a crouch, about 4.1 s by `doMove` if it lies behind him, and 3.2 s by a hop from prone. So the method can flip the choice where the odds do not.
- **Where this fails already.** With a worthless shot the sum says a run of 2.5 s beats staying, 7.5 against 10. The undamageable ambushers say the opposite. Either real runs cost more than one clean run, through runs called off and runs repeated, or his fire disturbs the enemy without a kill. Both are plausible and neither is in the sum. **A replay must settle this before any behaviour is built.**

**Commitment.** A run under way keeps its priority and is not weighed again in the first stages. Its remaining time shrinks as he goes, so leaving it gets worse with each step, and the men who were called off fared worst. Staying is weighed again at the next window, as today.

**A moving soldier.** His start time is unknown until the [study](../research/moving_start.md) reports. Its table goes here:

| Start from motion | Cover ahead | Beside | Behind |
| --- | --- | --- | --- |
| Walking, upright | *open* | *open* | *open* |
| Running, upright | *open* | *open* | *open* |
| Crouched run | *open* | *open* | *open* |

Until then his run is priced at a low and a high guess: the standing hop and the standing `doMove`. If both give the same winner, take it. If they disagree, today's decision stands.

**What never enters the score.** These rule a plan out, before or at the commit, as today:

- locality and eligibility (`bcombat_fnc_is_ai_unit`), captive, fleeing and incapacitated states, a near grenade (`bcombat_fnc_owner_may_act`)
- explicit orders, the player's first of all, the waypoint's area and formation leash (`bcombat_fnc_can_move_to_cover`, `bcombat_fnc_leash_area`, `bcombat_fnc_order_intact`)
- mission locks on moving, stance, cover and firing
- hold fire (`bcombat_fnc_may_open_fire`) and a friendly in the line of fire
- an occupied or reserved place

A plan that may not fire has no aimed seconds. It can still win on protection.

**What stays separate, on purpose.** I would not merge everything.

- **Two moments of decision.** A close round needs an answer now from what is known. A look, a hold and a later move are weighed on the slow sweep. They should share the value, not the trigger.
- **The executors.** Return fire adds rounds: without fire tasks a squad kills 0.34 ±0.11 fewer. The task stays and loses its say in *whether*.
- **The end of a hold for an order.** That is permission, not value.

### Perceived odds

He may use enemies he knows of himself, reports he has, rounds that pass him, and friends near him. He may not use the number of enemies there are, or who fired which round.

**Measure A: known odds.** Enemies he has personal knowledge of from the last 30 s, plus half of those only reported, over himself and the able groupmates within 50 m. After the first five seconds of a contact a groupmate counts only if he fired in the last five. A man who hides and does not shoot draws no fire and ends no fight.
- *Cost:* one `targets` query, already used in `fsm.sqf`, a knowledge read for each of at most eight enemies, and one pass over the group. No rays. Once per decision, at most once a second.
- *Source:* `targetKnowledge`, and `bcombat_fire_time`, which each soldier already keeps for his own shots.

**Measure B: fire on him.** Close rounds in the last five seconds, divided by what one rifle puts past a man.
- *Cost:* one counter in `bcombat_fnc_bullet_incoming`, before the window test. It runs per round, so nothing but an increment.
- *Source:* the event he already reacts to. What one rifle puts past a man can be read from the pass times the arms probe logs.

**Used together:** odds = the larger of A and B, held between one third and three. With neither, take even odds. The value is fixed for five seconds unless a known enemy falls or he is hit.

| How it can go wrong | Answer |
| --- | --- |
| **First contact.** He knows one of ten enemies and thinks he is winning | The reason for B. Without it A is wrong exactly when the first decision falls |
| One machine gun looks like many | Right for exposure, wrong for the kill: silencing it removes everything. Accept in the first version and test it in play |
| Counting directions instead of rounds | Rejected. Three ambushers 6 m apart at 80 m lie within 9°, so he would count one |
| He goes to ground, fewer rounds pass, he thinks it is over | The five-second hold, and A stays |
| Everyone ducks, nobody counts as firing, everyone hides | The cap at three. *This spiral is the failure I fear most.* It must be a number in the report |
| Dead enemies linger in memory | Personal knowledge of the last 30 s only |
| Groupmates on another machine | `bcombat_fire_time` is local. Count them as able, not as firing. A group is normally on one machine |

**Suppression must not count twice.** It already rises with close rounds. Where the odds enter, the pressure term in the same plan goes. Suppression keeps one job there: above 60 he does not rise, as now.

### Situations where the choice must flip

"Price" is the price of fire in the table above. The rows are calibration cases for a controlled test, and they fix no coefficient. Range 80 m, soldier crouched and still, unless said.

| Rival of staying with a shot | Start | Flips when one thing changes | Flips again when | Must not change |
| --- | --- | --- | --- | --- |
| **Run to a hiding cover** | 6 against 3, barrier 6 m away, 2.5 s: **stay** | Barrier 2 m away, 1.1 to 1.2 s: **run** | 3 against 10, still 6 m: **run** | Barrier 6 m *behind* him and the hop refused, 4.1 s: stay at any odds |
| **Run to a fightable cover** | 3 against 10, 2.5 s: **run** | 6 against 3: **stay** | Hop refused, `doMove` behind him: **stay** | An order to hold his place: no run, whatever the score |
| **Lie down** (against kneeling) | Open ground, sees the enemy from his knee: **knee** | The fire comes from beyond 200 m: **prone**, if the rates there say so. *They are not measured* | He has no view from either: **prone** | Cover at 3 m that he will run to next: not prone first, it costs him 0.8 s |
| **Rise from cover** (against staying low) | Fightable cover, 6 against 3: **rise** | 3 against 10: **low** | Hit, or suppression above 60: **low** | Hold fire: never rise to shoot |
| **Move to a better place** (from a hiding cover) | Under fire, fightable cover 2.5 s away: **stay low** | A lull: **move** | A second known enemy sees him where he sits, so his cover no longer hides him: **move** | The place lies outside his leash: stay |
| **Carry on** | Standing on open ground with a shot: **stay and fire** | Protected ground lies 2 m ahead on his way: **carry on** | He has lost the view: **carry on** | A player's move order: he goes |

The four situations asked for:

- **3 against 3 at 80 m, barrier 6 m away.** Too close to call: staying and running differ by less than the error of any rate used here. Without evidence I would let him stay, because he has the shot now and the run can fail. *This is the scene to measure first, and it has never been run.*
- **3 against 10 with cover he can fight from.** Run, by hop. Then mostly low, and rise when the fire on him drops.
- **Cover that hides him completely.** With good odds, stay and shoot. Outnumbered, run and accept that he is out of the fight for now. The later move then has a job.
- **No cover.** Nothing to run to. One knee with a shot, prone without one. The prone order cost 0.17 ±0.06 deaths a soldier there.

**Why a move from poor cover to better belongs to a lull.** Under steady fire at good odds, a 2.5 s run to a fightable cover needs about 45 s of rising and firing to pay itself back. When fire on him drops, the price of the run drops with it, and the gain does not. That is an argument for keeping the present quiet rule for later moves. *Inferred from the same rates.*

## Implementation and verification

### Before anything is built: a replay

Take logs of shipped and prototype squads at 80 m. Score each cover request with the sum, and compare the predicted order with what followed in ten seconds. Fix the price of fire and the weights there. This needs no change to the mod. It needs a reader that joins each request to stance, bearing and hop answer, which the present reader does not do. **Stop if** predicted slow runs do not end worse than predicted quick ones, or if no price makes the undamageable ambushers and the killable ones agree.

### Three stages

Each has its own setting, off by default, so that one can be judged without the next.

| | 1. Price the run by time | 2. Perceived odds | 3. Cover he can fight from |
| --- | --- | --- | --- |
| **Setting** | *Experimental: Time a Run to Cover*, `bcombat_allow_timed_cover` | *Experimental: Weigh the Odds*, `bcombat_allow_perceived_odds` | *Experimental: Choose Fighting Cover*, `bcombat_allow_fighting_cover` |
| **What changes** | On a close round, *here with a shot* and the covers are scored in seconds, at one fixed price of fire. If staying wins, he is not laid flat while the shot lasts | The price is divided by the odds. A and B are added | A cover is worth the better of hiding there and rising there, and he lands in the posture that won |
| **Replaces** | For this trigger, the points per metre and the fixed 80 of Answer Close Fire | The fixed price, the suppression step at 25 and 26, and the skill and suppression dice for return fire when staying won | The bonus of 15 or 5 for a shot from cover, and the separate rule of Fight From Cover |
| **Builds on** | `bcombat_fnc_answer_worth` and its stance condition from `claude/close_contact` | Stage 1 | Stage 1, better with 2 |
| **What could get worse** | Men stay in the open when a run was right, most of all at 200 m. The dry hop costs time | Squads hide and stop fighting. At first contact he misjudges | He exposes himself for a view that brings no hits. Longer runs to better places |
| **What would make me stop** | No better than Answer Close Fire where covers differ in distance and bearing | The choice does not differ between 3 against 3 and 3 against 10, or the outcome at 3 against 10 is no better than stage 1 | More rounds and no more kills, or more deaths at any odds |

**Stage 1 keeps the range limit of Answer Close Fire,** full to 100 m and gone at 150. Time does not explain why the rule pays at 80 m and costs lives at 200 m. If the odds of stage 2 make the limit unnecessary, it can go then.

**Later, not planned here:** the look from cover, the end of a hold and the later move take the same value function over their longer interval, one at a time. Stance outside a contact window stays as it is.

| Step of stage 1 | Functions or files | Check and expected outcome |
| --- | --- | --- |
| Characterise | `test_answer_fire` and the cover decision tests | They pass unchanged with the setting off |
| Time of a run | A new pure function beside `bcombat_fnc_hop_probe` | A table test for each cell of the body study. An unknown start returns a range |
| Value in seconds | `bcombat_fnc_cover_choose`, `bcombat_fnc_cover_evaluate`, `bcombat_fnc_cover_move_bound` | The rows above that need no odds, each changing one input. The shortcut that skips a search must be proved again, since the scale is new |
| Stance follows | `bcombat_fnc_stance_set` | A winner that stays on his knee is not laid flat in the same window |
| Safety | Orders, locks, hold fire, locality | Refused plans never win. `test_hc_locality` passes |
| Cost | Work count for a decision | At most two dry hops. Elapsed time reported beside the present decision |

### How to measure it

**What every panel reports.** Squads are compared inside a mission, with the standard error over missions.

| Measure | On master today |
| --- | --- |
| Funnel of a run: chosen, admitted by hop or `doMove`, started (0.5 m gained), arrived, effective (a shot, or protected) within 3 s of arriving | Chosen, requested, moving, arrived and called off are in the [arms probe](../research/probes/first_contact/arms/arms.sqf) notes. The hop's refusal, the start and *effective* are not |
| Predicted against actual time of the run | No |
| Seconds with a view of a known enemy | Yes, sampled every 0.3 s |
| Rounds in the first ten seconds | Yes |
| Seconds exposed while rounds arrive | The parts are logged, view of his chest and pass times. No reader joins them |
| Odds he perceived against the true ones | No |
| Kills, deaths, hits taken, over 60 s | Yes |
| Share of living soldiers who fired in each ten seconds, for the hiding spiral | From the shot times, no reader |

**Scenes.** Three of ours against 3, 6 and 10, each with a fightable barrier, a hiding wall and nothing: nine scenes, 80 m, one wave a mission. What the tools lack:

- **[`arms.sqf`](../research/probes/first_contact/arms/arms.sqf) and [`run.py`](../research/probes/first_contact/arms/run.py)** have a fixed squad of six and three or six ambushers. They need both numbers as parameters. The event list and the readers assume six soldiers, and the event list holds at most six ambushers. Ten in one row at 6 m span 54 m, so they should stand in two rows or closer.
- **The barrier always lies 6 m away toward the enemy.** Stage 1 cannot show its use there, because every run is alike. It needs barriers at 3, 6 and 10 m, beside and behind.
- **Everyone is walking when it starts.** That is the case without known costs. Add a squad that stands.
- **[`bench_first_contact.sqf`](../../tools/test_harness/bcombat_test.VR/bench/bench_first_contact.sqf)** is also six against three, four trials that share a mission. Use it with `ab` as a check for regressions, not for the answer.
- **Fields 1, 4 and 7 are worse ground at 80 m.** Balance the arms over the fields.

**Criteria, to be fixed before the first run.** SE is the standard error of the paired difference. The planned size is 128 missions a decisive scene, half at 30 and half at 60 frames a second. At that size one squad of six a mission gave about 0.14 kills and 0.035 deaths a soldier. Squads of three will be noisier, so a pilot that is not counted sets the size.

1. **Stage 1, where covers differ.** Against Answer Close Fire, deaths a soldier lower by at least 0.05 and 2 SE, with kills not lower by more than 2 SE. *Success.* Deaths not lower by 2 SE at the planned size: *stop.*
2. **Stage 1, the old scenes.** In `cover_80_lethal` and `tall_80_lethal`, against Answer Close Fire: kills not lower by 0.2 and deaths not higher by 0.04, each beyond 2 SE. In `cover_80` with ambushers who take no damage: deaths not above shipped by 0.04 and 2 SE.
3. **Stage 2, the flip.** The share of first decisions that run is higher at 3 against 10 than at 3 against 3 by at least 20 points with the fightable barrier, and not different with nothing to run to.
4. **Stage 2, the outcome.** At 3 against 10 with the fightable barrier, more of ours alive after 60 s than under stage 1, or as many with more kills, by 2 SE. At 3 against 3 no loss beyond criterion 2. If everyone dies in every arm, the scene says nothing. Then use the time until half are dead, named here in advance.
5. **Stage 2, the spiral.** The share of living soldiers who fire between seconds 10 and 30 is no more than 10 points below stage 1 at any odds.
6. **Stage 3.** In the barrier scenes at least 0.3 more kills or 0.05 fewer deaths beyond 2 SE, and *effective* up by 10 points of those who arrived.
7. **Every stage, 24 against 24.** Ten pairs at each frame rate, with the same build against itself beside them. No script error. Survivors, ground and standing share within the control's spread.

A decision that was chosen and did not start, or started and did not arrive, does not count against the idea. It is reported as a failure of execution, at its step.

**In play.** Watch from Zeus whether a man near a wall takes it, a man far from one shoots, and a squad facing many goes to ground without falling silent.

### What I would not do

- **Order a squad to cover each other or to bound.** Charter: group effects come from individual choices. His friends' fire enters only as a fact he can hear.
- **Make waypoints or attack routes to better positions.** Charter, and [measured](../research/closed_contact_prototypes.md): a bound to cover along the route was chosen about once a squad and moved nobody.
- **Script "two seconds up, three down".** A rhythm is a decision made without looking. The rise follows from the value, and the peek already ends on a hit, a reload or lost sight.
- **Count the enemies that are there, or tell apart the shooters of rounds he cannot place.** Charter. The engine event names the shooter. The odds must not.
- **Score every place around him.** The present search and its short list are enough. Price two finalists, not forty.
- **Learn weights from fights, or give each term a slider.** One price of fire and one table of times. More knobs than evidence would hide a wrong model.
- **Weigh a run again at every step.** The men called off in mid-run died most often. *Whether the calling off killed them is not known,* but nothing supports doing it more.
- **Bring back dice for whether he shoots.** Variation belongs to his disposition, which may shift the price a little and stays with him.
- **Merge all scales at once.** No panel could say which part helped.

### Where I depart from the framing I was given

1. **Odds are not the first thing to fix.** The cost of the run is. It decided the 80 m case even where no kill was possible.
2. **Places are not compared, plans are.** The same barrier is a hiding place or a firing place, depending on what he does there.
3. **The odds weigh the shot, not protection.** The sum needs one weight, and it has a derivation. It is not a taste.
4. **One value, not one mechanism.** Triggers, executors and hand-backs stay separate.
5. **One ratio does not cover the machine gun.** One man with much fire on us is the target most worth shooting. The first version gets this wrong, and says so.

### Questions for the maintainer

1. **Should Answer Close Fire reach master first, off by default, as the base of stage 1?** *I recommend yes.* Stage 1 needs its test for a usable shot, and it is the arm to beat. Otherwise stage 1 starts on that branch.
2. **At even odds in the open, with cover near, should he shoot or run if the figures do not decide?** *I recommend shoot,* because it is the braver and simpler soldier and keeps the squad in the fight.
3. **May a badly outnumbered soldier drop out and only hide?** *I recommend yes, for one interval at a time,* with the cap on the odds as the guard. The alternative is a floor that makes him rise now and then whatever the odds.
4. **Should the combat mode shift the price?** RED could fight longer in the open than YELLOW. *I recommend leaving it out until stage 2 is measured,* then trying it as the one place for this wish.
5. **May squads of three stand for uneven fights,** or should it be six against 6, 12 and 20? *I recommend three,* with 24 against 24 as the check, because nine scenes must be affordable.
6. **Should stage 1 wait for the moving start?** *I recommend not waiting for the replay and the standing soldier, and waiting before a playtest.* More than half of all requests come from men who move.

## Results and handoff

Nothing was changed outside this file and nothing was run. The code facts were read at the base, and Answer Close Fire at `ba233a55`. The figures come from the linked records and were not recounted. The table of run lengths is arithmetic on those rates with an example price.

**Coordinator's review, 24 December.** Merged as a proposal. The code readings spot-checked and the table of run lengths recomputed: both hold. Two reservations. The ten-second interval is a second place where the odds enter: against a larger force the fight is not over in ten seconds, and at twenty seconds with a worthless shot the longest run that pays is 7.4 s, not 3.7 s. The replay must vary the interval with the price. And question 1 should wait: the maintainer deferred Answer Close Fire on the day of this design, the replay needs no change to the mod, and stage 1 can be cut from that branch when it starts. [The review](../workpad/body_round.md#the-position-comparison-a-design-reviewed).

**The replay, 24 December.** [It fails the stop rule on its second half](../research/position_replay.md): no price of fire and no interval put the ambushers who cannot be killed at 80 m and at 200 m on the right sides, and inside 100 m the best sum never sends anyone to run. The times are right and the weights are not: a run weighs 1.7 and not 2.3, a low barrier 0.56 for the whole stay and not 0.23. What the sum lacks is what his fire does to theirs. The coordinator ran its readers again and they give its tables. [The review](../workpad/body_round.md#the-replay-the-sum-fails-its-own-stop-rule).

**Next action** — None on this design as written. A second version would give fire two parts, the kill and the suppression, keep the range limit, and be set on a panel that logs what the replay lists. Whether to commission that is the maintainer's decision. When the moving-start study reports, its times go into the empty table above.
