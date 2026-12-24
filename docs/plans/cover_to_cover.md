# Cover to cover with no order

[Moving between positions](../decision_roadmap.md#moving-between-positions) · **Stopped after three steps, 25 December 2026: [the trace](#the-trace), [the trial of trips in RED](#the-trial-of-trips-in-red) and [a second one with ways out of view](#the-second-coin-only-ways-out-of-view).** The trips are built behind `bcombat_dev_cover`, not for `master` as they stand · Work `claude/cover_to_cover` (trace), `claude/cover_to_cover_assumed_1` (trips) · Base `c116da01` · Grows out of [Back from a blind hold](blind_hold_return.md) · To be judged on the close-cover fights (`docs/plans/cover_scenes.md` on `claude/cover_scenes`)

> **What the trace found.** Another cover is not where the missing view is. A soldier who is hidden and sees nobody has a cover within 15 m that would show him an enemy in 8%, 3% and 13% of the looks on three scenes, where the rule written beforehand asks for 15%. **The view is at the end of the cover he already has:** a step of at most 3 m to the side shows an enemy's place in 47%, 79% and 23%. That is the ground of the corner routine.
>
> **What the trial found.** A soldier in RED who goes from cover to cover while a squadmate covers him gains 14 m in 30 s and arrives in 63% of the trips. **He pays for it with one more hit in eight trips, and neither he nor his squad hits more for it.** On arrival he hides again: he sees an enemy in 11% of the time that follows, like the one who stayed.
>
> **What the second trial found.** With the whole way out of view the result is undecided: 12 m gained, his own hits taken +0.09 [−0.03, +0.22], no more hits dealt. The way is no longer the matter. What is missing is that he fights from where he arrives.

## Decision and scope

**Problem.** A squad that knows of an enemy and has no waypoint and no command mostly hides. Its soldiers change place because they are shot at, hardly ever because another place would be better.

**Outcome that would justify a change.** Each soldier of such a squad keeps asking one question: is a place near me better to fight from than mine? If so, he goes there. More of his time is spent behind cover *with* a view of an enemy, and he pays for it with no more hits than today.

**Applies to** an AI-led squad in COMBAT that knows of an enemy, with no waypoint being travelled and no order of a player or a mission.

**Unchanged.** Every permission and order. Squads on a route. Player-led squads. The reaction to incoming fire, which interrupts everything here. The run itself, which belongs to the work on the body: `hop.sqf` and `route.sqf` are not touched. Nobody plans for the squad and no soldier is told where to go.

## Evidence before implementation

### What such a soldier does today

22 fights of 24 against 24 without a waypoint (`waypointless_shift_24v24`, shipped behaviour, `ab1-5a96f3fbc471`, `ab1-0207de54ec1e`, [reader](../research/probes/blind_hold/standing.py)), one sample a second of each living soldier of the side without orders. "Screened" means his chest is hidden from the enemy that matters most to him, by the observer's test.

| | Share of living seconds |
| --- | ---: |
| **Screened, sees nobody** | **66%** |
| Screened, sees an enemy | 18% |
| In the open, sees an enemy | 11% |
| In the open, sees nobody | 5% |

- **The room is in the first row.** He is seldom caught in the open. He is hidden and out of the fight.
- **Over half of his time nothing holds him:** 58% without any command, 26% in one of the mod's holds, 10% under an attack order of Arma's own, 6% walking to a place in the squad.
- **He changes place for fire, not for a view.** A fight has 107 runs to cover for incoming fire on both sides together. It has 3 for a halt and 6 to a better position. Of 44 of the last whose end is known 25 arrived.
- **His spot has little to offer.** In 83% of looks from a blind hold neither a rise nor a step to the edge would show him the place of the enemy he holds against. That is why [the look from a blind hold](blind_hold_return.md#the-panel) works each time and still changes no fight. *The gain is in where he stands.*
- **A better place is often near.** In the [holds research](../research/holds_and_places.md) an unseen straight way of at most 9 m led to a view of the enemy's place in 36%, 37% and 16% of the blind holds that ended as "threat lost" on its three scenes, after those in which a rise or a step to the edge would have done. On real ground, six places on Altis (`docs/research/probes/real_ground/` on `claude/cover_scenes`), another cover stands 7 to 11 m from the first by the median, and one nearer to the enemy 10 to 13 m off.

### Why so few go today

Read in `voluntary.sqf`, `position.sqf`, `halt.sqf` and `contact.sqf`. Three things move him to a place without his being shot at. Each has its own gate and its own score.

| Today | What keeps it rare |
| --- | --- |
| A better position, from a hold or a halt | Needs **his own** sight of that enemy in the last 30 s, a new one for every trip, and one enemy only. From a halt it also needs no command at all, so never under Arma's own attack order |
| Halt cover | 8 m round his place in the formation, 10 m of way, one search in 12 s. It asks for shelter and gives a view little weight |
| Contact cover, experimental, off | Only while the leader is walking |

- **The place he is in is not scored as the others are.** "Continue" is worth 13 to 30 points by a rule of its own when he has a shot, and 0 to 6 when he has none. A place elsewhere is worth up to about 35 by another rule. So the two are not really compared.
- **YELLOW and RED weigh alike.**

### What earlier work says about the price

| Finding | From | Used here |
| --- | --- | --- |
| A sum of exposed seconds against aimed seconds failed: at 80 m staying with a shot saves lives, at 200 m it costs them | [Replay](../research/position_replay.md) | A soldier with a working shot within 100 m is not asked to leave it |
| A run costs 1.7 times a second on one knee. A low barrier counts 0.56 for the whole stay, a wall that hides him standing 0.2 | The same | The weights of a trip and of a place |
| Fire that lands near an enemy halves his hits | The same | A trip is cheaper while a squadmate fires on those who would see it |
| A spot at the far side of the same wall lasts in 119 of 152 cases against 23, for 4 m less progress | [Reachable cover](../research/reachable_cover.md) | Progress has no worth here in YELLOW, so the loss does not count |
| Few direct runs reach the next cover ahead: 2 to 10%, in walled fields 39% | Real ground | Most trips will follow a route of Arma's and are priced by its time |
| A run for incoming fire arrives in three of four cases, after about 5 s | The first six of the fights above | The trip's time and its risk of coming to nothing |
| Beyond 50 m a still enemy may stay unseen for up to 13 s though the line is clear | [Engine probes](../research/probes/blind_hold/README.md) | A place is given 12 s to show somebody before it is held against it |

## Proposed change

### One question, asked of every place by the same rule

At the existing maintenance sweep, a soldier compares **his place, as it is,** with up to eight places near him.

> worth of a place = what he can fight from it + what it hides him from − what it costs to get there

| Term | How it is found | Note |
| --- | --- | --- |
| **Fight from it** | Of the up to eight enemies his squad has had in view in the last 30 s: whose place would show at a kneeling man's height, in the pose he would fire from there. The first counts in full, each further one half. Less with the age of the sighting | His squad's own sightings count, as settled for the blind hold. Nobody else's |
| **Hidden from** | The same enemies, and whoever last shot at him: is he hidden while he is down, and how much shows when he rises | All of them, not only the one ahead. This is what notices an open flank |
| **Getting there** | Seconds until he is in place, by stance, direction and way. The seconds in view on the way count 1.7 | From measured times. Nothing for his place, which is the point of staying |
| **Doubt** | A forecast is not a view. Its worth is multiplied by how often such a forecast came true, measured in step 1 | His own place carries its record: if it has shown nobody for 12 s although it should, it is worth less from then on |
| **RED only: nearer** | Each metre nearer to the known enemy counts a little, down to the limit below | So that he closes from cover to cover, and never for its own sake over open ground |

**The rules that hold him steady**

- He goes only for a clear gain, not for a slightly larger number. The margin is fixed in step 1 from how much the worth of one unchanged place wavers.
- A place taken is used for at least 12 s unless he is shot at or loses its cover.
- He does not go back to a place left in the last 45 s. This exists.
- With half of his squadmates within 25 m on the move, he waits. He sees that for himself. One moving while others fire then comes out of single decisions.
- A trip that came to nothing doubles his wait before the next.

**The search is asked for only when there is a reason:** his place shows nobody for 6 s, his cover no longer covers him, or his squad has seen an enemy somewhere new. One search a soldier in 6 s, one a frame on the machine.

### How far

| | YELLOW | RED |
| --- | --- | --- |
| One trip | up to 15 m | up to 25 m |
| From the rest of the squad | within 25 m of the leader | within 50 m of the nearest living squadmate |
| Toward the enemy | not sought | sought, to no nearer than 30 m from a place where an enemy is known |

### Cases

| Situation | Expected result | Reason |
| --- | --- | --- |
| Kneels behind a house, sees nobody. A squadmate sees two enemies. A low wall 9 m to the side shows both | Goes to the wall | Nothing to fight from here, much there, short way |
| The same, the 9 m lie in view of both enemies, nobody fires on them | Stays | The way costs more than the wall gives |
| The same, a squadmate is firing on them | Goes | The way is cheaper now |
| Fires at an enemy 70 m off from open ground | Goes on firing | A working shot within 100 m is not left. Incoming fire is another decision |
| Behind a wall with a view, a second enemy appears on his open flank | Goes to a corner that hides him from both | His place hides him less than it did |
| RED, cover 12 m ahead as good as his own | Goes | Nearer counts in RED |
| YELLOW, the same | Stays | It does not |
| A waypoint is given, a player takes over, `doStop`, hold fire | Nothing of this runs, a trip under way ends | Orders first |
| Nobody has seen an enemy for 30 s | Stays. Pursuit and searching are as today | There is nothing to forecast a view of |

### Who carries it out

- **The existing owner and task:** `bcombat_fnc_task_move_to_cover` through `bcombat_fnc_voluntary_commit`, with a trigger name of its own for the records. No new command and no new issuer.
- **It replaces, while the switch is on,** the proposals of Halt Cover, Contact Cover and the better position for squads it applies to. One question instead of three. With the switch off all three are as they are.
- **The hold at the new place** ends when the comparison ends it, and no longer by a clock. The clock stays as a last resort at 120 s. Otherwise Arma's formation walks him back to his slot. Going back to the slot becomes one of the places, with worth only when his leader has moved on.
- **An option beside the look from a blind hold:** a rise or a look costs no trip and is asked first. `bcombat_blind_offers` is made for this and needs no change.
- **The corner routine** (`claude/corner_routine`) decides what he does at an end or a corner. Where it recognises one, it can raise the forecast of that place. Offered, not required.
- **Behind `bcombat_dev_cover`,** as agreed for this line.

### Rejected

- **A squad planner** that gives out places or names who covers. Against the charter.
- **Raising the limits of what exists,** such as the 8 m or the need for his own sight. Three gates and three scores would go on disagreeing, and his own place would still not be compared.
- **Random moves to look lively.**
- **A threat map over the ground.** Eight places and eight enemies are asked directly, at a known price.

## Implementation and verification

| Step | What | Check |
| --- | --- | --- |
| **1. A trace, no behaviour** | At each sweep of a soldier this applies to: the worth of his place and of the best places within 15 and 25 m, term by term, and every rule that refuses a trip today. It also tests the forecast on the place he is in: what it promises against what he sees in the next 12 s | [Below](#the-smallest-experiment-that-could-disprove-it). About 24 missions |
| **2. One rule for here and there** | The worth as one function, used by the trace only | VR tests of the cases above as pure numbers, without a fight |
| **3. YELLOW** | The trip, the steady rules, the hold without the clock | VR tests: each case above, order and player and Zeus in mid-trip, locality transfer to an HC, two soldiers wanting one place |
| **4. RED** | Nearer counts, the longer limits | The same, and the attack order as answered below |
| **5. The other three** | Halt Cover and Contact Cover folded in for good, their settings retired | After it is played. `test_halt_cover` and `test_contact_cover` carried over case by case |

### The smallest experiment that could disprove it

Step 1, in `close_free_24v24` and `waypointless_shift_24v24`, six pairs each, read before anything is built. **Written now, before any run:**

1. *Is there a better place?* Of the seconds he is screened and sees nobody, the share with a place within 15 m that shows an enemy's place and hides him when down. **Under 15% in both scenes: stop.** The answer would then be longer trips or nothing.
2. *Is the forecast worth anything?* On the places he is in: he gets a view within 12 s at least **twice as often** where the forecast says yes as where it says no. If not, the forecast is mended first or the design falls.
3. *Does it settle?* Followed on paper, with the steady rules, no more than one trip a soldier in 20 s and under one in ten back to a place he left. If not, the margin is set again and the trace read again, without new runs.
4. *Cost.* At most 1 ms a soldier and sweep by the mean, no search over 8 ms on Altis. A cover search there costs 5 to 7 ms already.

### The trial of steps 3 and 4

`close_free_24v24` decides. `waypointless_shift_24v24` and the Altis village come beside it. One build, the switch on one side, a screen of five pairs, then blocks of five up to 20.

| | Measure | Wanted |
| --- | --- | --- |
| First | Living seconds screened **with** a view, of the side without orders | More, beyond two standard errors |
| Funnel | Trips chosen, started, arrived, a view within 12 s of arriving, a round fired from there. Seconds from the choice to each | Told in full. Half of the arrivals get a view, or the forecast is wrong |
| Steadiness | Trips a minute, back within 3 m in 20 s | Under one in ten back |
| Not allowed | More hits a living minute, more dead | Neither beyond two standard errors |
| Must not move | Squads on a waypoint, player-led squads | Same within the floor |

The floor of these fights at 20 pairs is ±0.10 of the squad alive, so losses can show harm and hardly a gain. The first measure is not among those the floor was taken for. Its spread is read from the same-build runs held before the trial begins.

**What would end it:** the first measure does not rise at 20 pairs although trips arrive and get their view. Then a view from cover is not what such a squad lacks. If trips do not arrive, the finding is about the body and goes to that stream.

**To watch in play:** a squad set down near an enemy with no waypoint. Do they look like soldiers working into a fight, or like men who cannot sit still? Is anybody left behind? Does the last man alive still make sense?

## Questions for the maintainer

Each with what the plan assumes until answered.

1. **YELLOW and RED.** Is "he betters his place near the squad" and "he may close from cover to cover" what is wanted? **Assumed: yes,** with the limits in the table above. The limits are my figures and rest on the spacing of cover, not on play.
2. **How near may RED go by itself?** **Assumed: 30 m** from a place where an enemy is known. Nearer is a fight in and round houses, which other parts of the mod decide.
3. **Arma's own attack order.** In RED the squad's AI leader sends men to attack: a quarter of the RED squad's time. Is that an order to be respected, or part of the fighting this replaces? **Assumed: respected in the first build.** He is asked again when it ends. Taking it over would give RED more to do, and it is the riskier half: when attack orders were broken broadly, [15 of 16 soldiers never got sight of the enemy again](attack_tactical_authority_synthesis.md), against 1 of 16 without.
4. **Does the leader go too?** The formation follows him, so his trip can pull on everybody not in a hold. **Assumed: at most 6 m, as in Halt Cover today,** in both modes. He then stays behind in RED while the others close, and the 50 m limit bounds them. The alternative is that he goes like anybody and his men are held by their own holds.
5. **What does a squad do whose enemy nobody has seen for 30 s?** **Assumed: nothing new.** They stay as they are. Searching belongs to pursuit.
6. **One setting in the end?** Halt Cover, Contact Cover and the better position become one option for players, on by default once accepted. **Assumed: yes,** decided at step 5 and not before.

## Risks

- **Restlessness.** The reason for every steady rule above, and the first thing to look for in play.
- **Everybody wants the same wall.** Reservations exist and are asked. Two soldiers choosing in one frame are kept apart by one search a frame.
- **The body.** A trip of 12 m takes over 5 s today. If the forecasts are good and the trips too slow, that is a finding for the body's stream.
- **The two scenes are on flat ground.** Real ground is only sampled by the Altis village, where half of the next covers ahead lie under a roof and going in takes 6 to 22 s. Places in buildings are priced with that time and will seldom win.
- **Overlap.** `voluntary.sqf`, `position.sqf` and `halt.sqf` change here. The corner routine changes the hold in `task.sqf`. Whoever is second takes the other's branch first.

## Results and handoff

### The trace

Built: `lib/places.sqf`, the worth of a place by the rule above, the search for places, and a trace of both at level 2 of the action records. No option, no command, no state a decision reads. 24 fights of the shipped behaviour on the two scenes named (`ab1-b7f0d738ef32`) and 8 in the Altis village (`ab1-1a717d266f1e`), read by [`place_trace.py`](../research/probes/cover_to_cover/README.md). A soldier is looked at every three seconds and his surroundings searched every six, so looks are no independent events.

**Rule 1, is there a better place?** Looks at a soldier who is hidden from the enemy his squad knows best and has had no view for 3 s.

| | Dense cover, `close_free` | Open, `waypointless_shift` | Altis village |
| --- | ---: | ---: | ---: |
| Such looks | 3,175 | 1,633 | 875 |
| **A cover within 15 m that shows an enemy and hides him when down** (wanted: 15% in one of the first two) | **8%** | **3%** | **13%** |
| The same within 25 m | 18% | 12% | 17% |
| Better by the whole worth, a second enemy's line included | 17% | 15% | 7% |
| **A step of up to 3 m at his own place shows one** | **47%** | **79%** | **23%** |
| Only a step at another cover within 15 m does | 33% | 4% | 15% |
| The step at his own place is at most 2 m | 35% | 67% | 19% |

- **The rule says stop, on all three grounds.** The longer trips of RED would not change it by much.
- **Why:** a cover that hides a kneeling man from an enemy hides him standing in 95%, 79% and 93% of the answers. Most things on real ground are taller than a man, and the scenes were built after a survey of it. Going from the middle of one tall wall to the middle of the next leads from seeing nothing to seeing nothing.
- **What is seen past the end is seen from beside the cover.** Whether another enemy has him open there was not asked. It matters: ends of runs just inside a corner cost the corner routine's soldiers hits (`docs/plans/corner_routine.md` on `claude/corner_routine`), because an end hides from one enemy and the middle of a face from many.
- **Today's step to the edge finds few of these.** At the same moments the held edge walk would have offered one in 125 of 4,004 looks at holders, and in 108 of 2,217 with a step of up to 2 m by the plain test. Its rules (one enemy, a kept reservation, an edge it can measure) refuse the rest.

| Rule | Asked | Found | |
| --- | --- | --- | --- |
| 2. Is the forecast worth anything? | A view within 12 s at least twice as often where his place should give one | 46% against 12%, 53% against 11%, 36% against 9% | Passed. The forecast is good and can be used by others |
| 3. Does it settle? | No more than one trip in 20 s, under one in ten back | One in 163, 272 and 930 s, none back | Passed, and it says how little there was to do |
| 4. What does it cost? | A search under 8 ms on Altis | 8.7 ms by the mean, 10.3 on Altis, up to 60, on a host shared with other runs. Collecting is 1.4 of it, judging the rest | **Failed.** Eight places against six enemies are too many questions for one frame |

**What the trace cannot say.** Places come from the collector in use, which puts a man behind the middle of a thing and 1.5 m inside the ends of a long one. A collector that offered ends would find the 33% of the dense scene. Enemies stand where his squad believes them to be. Nothing was driven, so nothing is said of what a trip would earn or cost.

### Taken for the maintainer, and not used yet

The coordinator took the plan's six assumptions as answered, as they are written [above](#questions-for-the-maintainer). The limits stand as constants at the head of `lib/places.sqf`. The coordinator added for the build:

- The measure to move is the living time screened without a view, 66% before and 72% in these fights, downward. Not worse: the dead, the hits in the 10 s after a move, the squad's spread from its leader. Nothing may act where there is an order.
- A place is scored against every enemy the squad knows. Built so, with two points 25° to either side of the first enemy besides.
- A move of 2 m makes Arma test his sight at once, a place alone does not. Every trip is 3 m or more, so the forecast assumes a test on arrival and a further one only as he or the enemy moves.
- He gets there by the driven route run where a direct run cannot, which `task_move_to_cover` offers for incoming fire only. That needs one condition widened there. A place under a roof counts 2 s more.
- One toss a soldier at the moment of the offer, both arms in the same fights.

### The choice, answered for the maintainer

The trace left three ways on: stop here and leave the view to the corner routine (A), trips to the ends of other covers (B), or RED closing from cover to cover for its own sake (C). The coordinator took **A for the question of the view**. `lib/places.sqf` is handed over [below](#handed-over-the-step-beside-his-cover) and nothing is built on those metres here. The aim of the line is wider than the view: a squad without an order that fights forward by itself. A trace says what a place offers and not what a trip earns, since none was driven. So **C is tried next**, the smallest trial that drives trips, on `claude/cover_to_cover_assumed_1`.

## Handed over: the step beside his cover

For the corner routine or whoever takes it up. Everything is in `lib/places.sqf` and gives no command.

| Call | Returns |
| --- | --- |
| `[_unit] call bcombat_fnc_place_against` | Whom a place is judged against: `[enemy, place of a standing man, place of a kneeling man, seconds since a squadmate had him in view]`, the latest first. At most five his squad has seen in the last 30 s, and whoever last shot at him. The list is kept a second for each squad |
| `[_unit, _posASL, _against] call bcombat_fnc_place_ask_step` | `[metres, which, others]`: the shortest step of 1, 2 or 3 m to either side from which a kneeling man would see the place of one of the **first three** enemies, 0 for none. Which of them. How many of **all the others** in the list have a man kneeling there in view, by hard cover |
| `[_unit, _posASL, _against, _stances, _blockers, _range] call bcombat_fnc_place_ask` | One number for each enemy: open without and with a view, low cover to fire over, cover to fire over standing, hidden kneeling, hidden standing |

**Cost.** One call of the step takes 0.02 ms in VR where the first try shows an enemy, and is 18 tests at most: three lengths, two sides, three enemies, each a line and a `checkVisibility`. With the answers for his own place against up to six enemies before it, a look at one soldier takes 1.4 ms by the mean in the dense scene and 1.7 on Altis, on a shared host.

**Whether another enemy has him open there** was the question the trace could not answer. It was asked in 8 further fights in VR (`ab1-ff90bac1b970`) and 4 in the Altis village (`ab1-dc9eef88e474`). Of the steps that show an enemy, with more than one enemy known, another known enemy has the kneeling man open there in **27% in dense cover (268 of 1,005), 70% in the open (721 of 1,030) and 37% in the village (69 of 187)**. A step itself is on offer in 42, 83 and 19% of the blind looks, as in the first trace. So the end of a wall mostly faces one enemy among cover, and in the open it mostly does not. The builder should ask it, and `others` is what to ask.

As an option of a blind holder it would read as follows. The entry point calls every module with the comparison and the blind situation, and carries out the winner by its own code ([blind hold](blind_hold_return.md)).

```sqf
bcombat_blind_offers pushBack {
	params ["_s", "_blind"];
	private _unit = _s get "unit";
	private _against = [_unit] call bcombat_fnc_place_against;
	([_unit, getPosASL _unit, _against] call bcombat_fnc_place_ask_step) params ["_metres", "_which", "_others"];
	if (_metres == 0 || { _others > 0 }) exitWith {};
	(_s get "options") pushBack ["corner", _worth, [_against select _which, _metres], _code];
};
```

It knows nothing about standing room, reservations, a friend in the way or how he gets back. Those are the routine's own questions.

## The trial of trips in RED

### What is built

Behind `bcombat_dev_cover`. A soldier of an AI-led squad in RED that has nowhere to go adds one option to the comparison he already makes at each sweep: a cover nearer to the enemy.

| | |
| --- | --- |
| **Who** | In RED himself, in COMBAT, no waypoint being travelled, no order of a player or mission, no lock, not under Arma's attack order, leader alive, squad halted. Not shot at or hit for 3 s, suppression at most 25, has not fired for 2 s |
| **While** | A squadmate has an enemy in view or has fired in the last 3 s, and no more than a third of those within 25 m are moving. This is all that makes one move while others fire |
| **Where** | In the second trial and since, only by [a way out of view](#the-second-coin-only-ways-out-of-view). A cover outdoors that is at least 5 m nearer to the nearest known enemy, within 25 m (leader 6 m), within 50 m of a squadmate, no nearer than 30 m to any known enemy's place. Something close by hides him there from the enemy the squad knows best |
| **Worth** | By [the one rule](#one-question-asked-of-every-place-by-the-same-rule), against the four enemies seen last, with 0.45 for each metre nearer. It must beat his own place by 2.5 after the price of the way. In the common comparison it then starts from what waiting is worth at most |
| **Not** | With a working shot within 100 m |
| **Then** | One search in 6 s, 12 s of pause after a trip, longer after one that came to nothing. No place left in the last 45 s |
| **Body** | The existing cover move in the halt's keeping, with its hop. The driven route run, so far for incoming fire alone, is open to this trip too. The hold at the end is a halt's, which ends when the squad moves on |
| **Price of thinking** | One search at a time on a machine and one place a frame: the covers, his own place, then one after another, eight looked at and three judged at most. He compares again as soon as the answer is there. Buildings are left out, a spot's answers are kept 6 s for the squad |
| **On the way** | The trip was for the ground, so it goes on when the enemy he went by dies |

### Rules, written before the first fight

1. **Lane** (`test_closer_cover`): he goes, arrives, holds, and does not go under each excluded condition. Else no fight.
2. **Count**, 12 fights with the coin in: at least one trip a RED squad and fight, half of the trips arrive, the 99th percentile of a search at most 8 ms. If trips are missing or do not arrive, the step at fault is mended once and counted again.
3. **Coin**: each time he would go a coin decides whether he does. Tails: the next best option of the same comparison, and no offer for 30 s. Read for 30 s from the toss, in blocks of 48 fights on `close_free`, `close_red` (the same with three RED squads) and `altis_free` (the village with attackers without waypoints), at most two blocks.
   - **Passes** if the ground he gains and the hits his squad deals (his own with it) rise with a 95% interval above nought, and his own hits taken and deaths do not.
   - **Fails** if his own hits taken or deaths rise with an interval above nought and the squad's hits dealt do not.
   - Else a second block, and then it is told as it stands.
4. **Whole fights**, only if the coin does not fail: switch off against on, five pairs a scene and then up to 20. *Wanted:* ground toward the enemy, less living time screened without a view, enemy dead. *Must not get worse:* own dead, the squad's spread from its leader. Squads with a waypoint and YELLOW squads the same within the floor.

### The count

Rounds of 8 fights in VR (`close_free`, `close_red`) and 4 on Altis (`altis_free`), the coin in, so half of the trips he would make. Two rounds in between served the mending (`ab1-0ffe0d010969`, `ab1-b4c976bbe663`, `ab1-b5817fd373ef`, `ab1-5af515e16735`).

| | First | After the mend |
| --- | ---: | ---: |
| Runs | `ab1-4a19c6c667c5`, `ab1-a558fc891703` | `ab1-41e86eff039c`, `ab1-73a2a90f7b3a` |
| Searches a fight in VR, and of them won | 31, 10 | 29, 10 |
| Trips a fight in VR | 5.0 | 3.6 |
| **Trips that arrive** (wanted: half) | **38%**, 15 of 40 | **69%**, 20 of 29 |
| A search, mean and 99th percentile, all its frames | 5.8 and 16 ms | 6.4 and 19 ms |
| **Its longest frame**, mean and 99th percentile (wanted: 8 ms) | 5.8 and 16 ms | **1.9 and 5 ms**, 6 on Altis |
| Trips a fight on Altis | 0.2 | 0.2 |

**What was mended,** in three goes and not the one the rule allows. (1) 18 of the first 40 trips ended as "opening or duty lost". In the fights where the reason was logged (`ab1-eec01ba43cd6`) it was each time that the enemy he went by had died. They go on now. (2) A trip inherited the anchor of the hold it left, and a dead one ended it at the first step. (3) A search is spread over frames, up to five covers and his own place, one a frame. The rule was written for a frame's time and is read so. (4) An answer waited three seconds for his next sweep, and by then most had lost their moment: 79 won searches made 14 offers. He compares again as soon as the answer is there.

**How the others end:** the squad begins to move, the engine's walk swings wide, he reacts to fire, he is hit.

**Altis is not measured by this trial.** Six soldiers in ten stand under Arma's attack order there and are left alone, two in ten are on a route. Five trips in 16 fights are not enough to compare. The coin is tossed in VR alone.

### The coin

96 fights in VR in two blocks (`ab1-187ba81dcc4b`, `ab1-06385874bcb0`), 48 each on `close_free` and `close_red`, 669 tosses. What follows in the 30 s after a toss, per toss.

| | Stayed (338) | Went (331) | Difference, 95% |
| --- | ---: | ---: | ---: |
| **Metres nearer to the enemy** | −2.3 | 11.3 | **+13.6** [12.0, 15.2] |
| **Hits dealt by the squad, his own with it** | 2.54 | 2.64 | +0.10 [−0.26, +0.53] |
| Hits dealt by himself | 0.33 | 0.25 | −0.08 [−0.20, +0.02] |
| Rounds of his own | 1.6 | 1.2 | −0.33 [−0.58, −0.04] |
| Enemies killed by his squadmates | 0.68 | 0.82 | +0.15 [+0.02, +0.30] |
| Enemies killed by the squad, his own with it | 0.77 | 0.90 | +0.13 [−0.01, +0.30] |
| **His own hits taken** | 0.13 | 0.26 | **+0.12** [+0.03, +0.22] |
| Of them in the first 10 s | 0.05 | 0.15 | +0.10 [+0.02, +0.17] |
| **His own death** | 0.038 | 0.066 | +0.028 [−0.008, +0.063] |
| Dead of the squad, himself included | 0.44 | 0.44 | +0.01 [−0.10, +0.11] |
| Time screened without a view | 89% | 86% | −3 points [−6, +1] |
| Metres from his squad | 27.4 | 29.5 | +2.1 [−0.1, +4.3] |

**Failed by rule 3:** his own hits taken rise and the squad's hits dealt do not. The first block was undecided and the second settled it. Over 60 s it reads the same. **So no whole fights were run** (rule 4), and nothing is known of what these trips do to the outcome of a fight, to YELLOW squads or to squads on a route. By construction the last two are left alone: only a soldier in RED with nowhere to go is ever asked.

### What the body did

| | Trips | Seconds | Left to go | Hits while running | Hits in the rest of the 30 s |
| --- | ---: | ---: | ---: | ---: | ---: |
| All | 331 | 6.7 | 0.3 m | 0.09 | 0.17 |
| Arrived | 208 (63%) | 7.2 | 0.2 m | 0.04 | 0.15 |
| Called off | 114 | 4.6 | 13.6 m | 0.01 | 0.18 |
| Killed on the way | 9 | 5.9 | 11.3 m | 2.22 | |
| No metre of the way in view of an enemy, by the forecast | 230 | 6.6 | | 0.06 | 0.13 |
| Up to 5 m in view | 48 | 6.9 | | 0.10 | 0.25 |
| More | 53 | 6.4 | | 0.19 | 0.25 |

- **He arrives in time.** The body delivers what was promised, 7.2 s against 8.5 forecast. A third of the hits fall while he runs, 29 in 35 minutes of running. That is three times the rate of one who stays.
- **Then he does what he did before.** In the rest of the 30 s he is hidden in 96% of the living time, has a view in 11% and fires 1.2 rounds. The trace said so: a cover that hides him also hides the enemy. **The ground is gained and not used.**
- **Called off, he is not left in the open.** 114 trips end early, 68 of them as "opening or duty lost". Of 11 such ends looked into, the squad began to move in five, the anchor of the walk had died in three, and an order, a place outside his area and a landing without cover made one each. He is hidden in 94% of the time after it.
- **His squad** goes on as before while he runs. It fires as much and loses as many. Its kills rise a little. That is the one sign that a moving man draws or fixes somebody, and it did not come with more hits.
- **The first step round his own cover is a weak point.** In the lane, whose soldier starts behind the middle of a 4 m wall, the driven run round the corner is stopped as `blocked` after 1 m in nearly every run. He then walks by the engine for 5 s before the last 8 m are driven. That belongs to `hop.sqf` and `route.sqf`, which are untouched. In the fights a quarter of the trips have more than one leg, and those take 0.22 hits while running against 0.05.

### What the same fights hint at

The length of way in view and the worth of a trip are known at the toss, so the coin splits these groups as fairly as the whole. They were not named beforehand. These are reasons for a next question and no results.

| 30 s after the toss | Way out of view (449) | Partly in view (220) | Worth 8 points or more (218) | Worth less (451) |
| --- | ---: | ---: | ---: | ---: |
| Metres nearer | +13.8 | +12.8 | +14.3 | +13.2 |
| His own hits taken | +0.08 [−0.02, +0.18] | **+0.23** [+0.04, +0.42] | +0.10 [−0.04, +0.25] | **+0.13** [+0.01, +0.26] |
| Hits dealt by the squad and himself | +0.15 [−0.26, +0.56] | +0.05 [−0.60, +0.71] | +0.69 [−0.03, +1.43] | −0.17 [−0.58, +0.26] |
| Kills of the squad and himself | +0.13 [−0.04, +0.32] | +0.16 [−0.09, +0.45] | **+0.32** [+0.06, +0.59] | +0.05 [−0.11, +0.21] |
| Dead of the squad and himself | −0.08 [−0.19, +0.05] | **+0.18** [0.00, +0.33] | +0.08 [−0.10, +0.25] | −0.03 [−0.17, +0.11] |

### What is open

1. **A second trial with one thing changed**, on new fights and with the same rule: only a way that is out of view the whole length. *Done, see [the second coin](#the-second-coin-only-ways-out-of-view).* The worth of 8 points besides would leave 108 tosses of the 669, one a fight, and is too rare to test by itself.
2. **What he does on arrival.** Going nearer pays only if he then fights from there. The step to the end of his new cover is the corner routine's. Trips and that step belong in one trial once the routine is there.
3. **Arma's attack order.** It holds three in ten looks in VR and six in ten on Altis, and such a soldier is left alone. The trial says nothing about Altis for that reason. Whether bCombat may ever offer a trip to a soldier under it is the maintainer's to say. Until then it does not.
4. **The hop that ends as `blocked` at the corner of his own wall**, for the line that owns the body.
5. The short rushes of a squad under a move order would use the same trip. What is measured here speaks for ways out of view only.

**Tests** at `fad77405`: `hemtt check` and build clean, self-test passed, the whole suite with a Headless Client passed twice, 110 of 110 each, no script errors. A first run had failed `test_blind_hold`, whose clean-up took the new module's entry off the list of offers in place of its own. It is mended. By itself that test then passed 25 of 26 times. In the one failure the holder saw the enemy himself. At `34a9f637` it passed 20 of 20.

**Cost of the trial:** 160 servers and 7.2 server hours for the fights, 12 of them for the step beside his cover, and some 25 runs of the lane.

## The second coin: only ways out of view

The coordinator read the first trial as a failure of trips that are priced but partly in view, and not yet of trips. One thing changes.

**The change.** The way is barred and no longer only priced: at every sample of the straight way, about one in 4 m at 1.2 m height, hard cover must stand between him and each enemy his squad has had in view in the last 30 s, up to twelve, and whoever last shot at him. The first trial asked this of the two seen last, as a price. What the forecast does not know: a hole between two samples, and the bend round a corner, since the way is taken as straight.

**Rules, written before the first fight.** 96 new fights in two blocks of 48 on `close_free` and `close_red`, the coin as before, read once when both are in, 30 s from the toss.

- **Passes** if the ground he gains and the hits his squad deals (his own with it) rise with a 95% interval above nought, and his own hits taken and deaths do not.
- **Fails** if his own hits taken or deaths rise with an interval above nought and the squad's hits dealt do not.
- Else it is undecided and told as it stands. No third block.
- **Named besides, since the first coin suggested it:** kills by his squadmates, +0.15 [0.02, 0.30] there. It repeats if the interval of the new fights alone lies above nought. It does not decide the rule.
- **Told besides, for the turn out of the end on arrival:** in what share of the arrivals a step of up to 3 m beside the new place shows an enemy, and in how many of them no other known enemy has him open there.
- 8 fights first, only to see that trips are still made and still arrive (at least one a RED squad and fight, half of them) and that the longest frame of a search stays under 8 ms at the 99th percentile. They are not counted in.

### What it showed

**Undecided by the rule.** The ground is gained again. The squad's hits dealt do not rise, and the rise in his own hits taken has an interval that still holds nought. 96 fights (`ab1-91ff9ee77132`, `ab1-360788ce2f86`), 349 tosses. In 30 s from the toss:

| | Stayed (166) | Went (183) | Difference, 95% |
| --- | ---: | ---: | ---: |
| **Metres nearer to the enemy** | −1.6 | 10.8 | **+12.5** [10.1, 14.9] |
| **Hits dealt by the squad, his own with it** | 2.24 | 2.29 | +0.05 [−0.36, +0.47] |
| **His own hits taken** | 0.15 | 0.23 | +0.09 [−0.03, +0.22] |
| Of them in the first 10 s | 0.05 | 0.10 | +0.05 [−0.02, +0.13] |
| **His own death** | 0.048 | 0.060 | +0.012 [−0.031, +0.058] |
| **Enemies killed by his squadmates** (named beforehand) | 0.67 | 0.72 | +0.04 [−0.14, +0.22] |
| Rounds of his own | 1.4 | 1.0 | −0.35 [−0.81, +0.05] |
| Dead of the squad, himself included | 0.30 | 0.31 | +0.01 [−0.12, +0.14] |
| Time screened without a view | 89% | 88% | −1 point [−5, +3] |

- **Kills by his squadmates do not repeat.** +0.04 against +0.15 in the first coin.
- **The bar makes a trip rarer and hardly cheaper.** 1.9 trips a fight against 3.4. The extra hits are what the trips with a hidden way took in the first coin too: +0.09 here, +0.08 there.
- **The two blocks point opposite ways.** His own hits taken: −0.01 in the first and +0.20 in the second. With this many tosses a rise of less than about a fifth in the squad's hits dealt does not show. So the coin speaks against a large gain and says nothing about a small one.

**After the fact, and no verdict:** the hidden ways of both coins together are 798 tosses in 180 fights. His own hits taken rise by +0.09 [+0.02, +0.16], the hits dealt by +0.10 [−0.17, +0.39]. Read by the same rule that would be a failure. It was not named beforehand, and the first coin asked only two enemies about the way.

### What the body did

| | Trips | Seconds | Hits while running | Hits in the rest of the 30 s |
| --- | ---: | ---: | ---: | ---: |
| All | 183 | 6.4 | 0.06 | 0.17 |
| Arrived | 131 (72%) | 6.7 | 0.02 | 0.13 |
| Called off, or the fight ended | 47 | 3.3 | 0.04 | 0.30 |
| Killed on the way | 5 | 6.0 | 1.40 | 0.20 |

- **More of them arrive,** 72% against 63%, in 6.7 s where 8.2 were forecast.
- **The run itself has become cheap,** 0.06 hits a trip against 0.09, and 0.02 for one that arrives.
- **Hidden by the forecast is not hidden in the fight.** In 10% of the running time an enemy has a line of sight to him, against 12% before. The forecast takes the way as straight, and 98 of the 183 trips begin round a corner.
- **At the new place he does what he did before:** hidden 96% of the time, a view in 10%, one round.
- **A turn out of the end would have something to show at one arrival in three.** Of 131 arrivals 40% have a step of at most 3 m that shows an enemy, most of them (31 of 52) within 1 m. In 34% of the arrivals no other known enemy has him open there. Where he stood at the toss it was 32% and 28%. So the trip itself adds little to that chance, and the turn out can be tried without it.

**The search.** Its longest frame takes 1.9 ms by the mean and 6 ms at the 99th percentile, 13 at most. The whole search, all its frames, takes 6.4 ms, 22 at the 99th percentile and 34 at most. The way is asked against 4 enemies by the median, 12 at most, which is the cap. It bars 1.7 places a search, in 52% of the searches.

The 8 fights before it (`ab1-54442b761886`) had met their conditions: 2.9 trips a fight, 18 of 23 arrived, the longest frame 4 ms at the 99th percentile.

### Where it leaves trips

- **Not for `master`, and no whole fights.** Two coins of 96 fights show the ground gained and nothing done with it.
- **Recommended: rest them until he fights from the new place.** What would change the reading is the turn out of the end on arrival. The corner routine should first show what that turn is worth where he already stands. If it is worth something, trips and turn go into one coin.
- **The dev feature carries the trips with the way barred.** Whoever plays with `bcombat_dev_cover` on sees them, about two to four a fight on scenes like these.
- **Not offered under Arma's attack order,** as decided for this round and recorded for the maintainer. Six looks in ten on Altis are under that order, so there trips would hardly show.

**Tests** at `601d0eb6`: `hemtt check` and build clean, self-test passed. The whole suite with a Headless Client passed 110 of 110 with no script errors. A run before it, beside the fights of the coin, had 109: `test_hc_locality` saw no stride before the transfer. Alone that test then passed four times of four.

**Cost of the second coin:** 104 servers and 4.7 server hours.
