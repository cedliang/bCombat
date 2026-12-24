# Cover to cover with no order

[Moving between positions](../decision_roadmap.md#moving-between-positions) · **Design, 25 December 2026. No code. Six questions for the maintainer [below](#questions-for-the-maintainer).** · Base `9b2ac597` · Grows out of [Back from a blind hold](blind_hold_return.md) · To be judged on the close-cover fights (`docs/plans/cover_scenes.md` on `claude/cover_scenes`)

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

Nothing is built. The baseline above is counted with `tools/action_records.py` for the runs, `tools/blind_holds.py` for the looks and [`standing.py`](../research/probes/blind_hold/standing.py) for the shares of time.

**Next action** — the coordinator reads the plan, then the six questions go to the maintainer. Step 1 rests on none of them and can start before they are answered.
