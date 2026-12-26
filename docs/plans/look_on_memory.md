# A look on memory

[Participation from cover](../decision_roadmap.md#participation-from-cover) · [Work plan](../workpad/workplan.md) · Design by the coordinator, 26 December 2026 · Base `80326d8c` · Behind `bcombat_dev_body` · **On `master` behind Dev: Body since 26 December 2026, not played**

## Decision and scope

**Asked for by the maintainer** after playing `master` with Dev: Body on: he likes the look on a squad mate's report as gathering information for the squad, and wants soldiers to take the initiative to gather it to begin with. In his words, a **look on memory**: "the soldier's own memory of an enemy, where he had ducked previously due to suppression or incoming fire, if he is no longer suppressed, he might try to look again based on memory." And the same in the corner routine.

**Scene.** A squad has stopped behind garden walls. A minute ago they traded fire with men up the street, who went behind a house. Nobody in the squad has seen an enemy for forty seconds. Today every one of them sits where he is until his hold runs out and then walks back to his place in the formation, in the open. What should happen: after a while one of them comes up over his wall, or leans round its end, and looks at where the enemy was. If he sees a man, Arma tells his squad within a tenth of a second, and what already exists does the rest: the others look on his report, take turns from their corners, and a stopped soldier in the open goes to cover on the squad's date.

**The change.** A remembered enemy justifies a look for as long as the memory lasts, 180 s, at a worth that depends on how stale the squad's picture is and a price that rises with every look that showed nobody. No one is told to look. Each soldier compares for himself, and a look by one makes the next look worth less to all of his squad for a while.

**Out of scope:** leaving cover to go and see (that is the trip from a blind hold to a better place, a later piece), firing at a remembered place, anything for a soldier who is not in a hold, and any order to another soldier.

## Evidence before implementation

What a soldier's own memory does today, read from the code at the base:

- **Within 30 s he already looks, once.** A holder without a view weighs waiting, a look over or round his cover and going back to his duty (`bcombat_fnc_blind_offer`). The look is at a place where a living member of his squad had the enemy in view within `bcombat_initiative_memory_seconds` (30 s), and he is one of those members (`bcombat_fnc_squad_eyes`), so his own sighting from before he ducked counts. He looks once the lull after the last round near him has passed (`bcombat_fnc_initiative_lull`; two seconds while a squad mate has the enemy in view).
- **One look a sighting.** A look is refused as "looked already" unless somebody has seen that enemy again since (`bcombat_fnc_blind_look`, the hold's `looks`). After a look that showed nobody he does not look again.
- **After 30 s there is nothing.** The enemy drops out of the blind holder's situation (`bcombat_fnc_blind_situation`), waiting is worth nothing, and the comparison sends him back to his duty. The corner routine places no enemy older than 30 s (`bcombat_fnc_corner_threats`), and a lane needs a sighting under 30 s.
- **The memory is there and half used.** `lib/memory.sqf` (Dev: Body) keeps eight sightings for 180 s on the soldier and on his squad. `bcombat_fnc_memory_known` gives the place for 30 s and from then on only a bearing, because a remembered place was thought too stale to act on. For a look that reasoning does not hold: looking at where he was costs a few seconds and fires at nothing.
- **A dead man is forgotten only if the squad saw him die** (`bcombat_fnc_memory_death`). A look at where a dead enemy was is a wasted look, not a fault.
- **Arma shares a sighting within the squad in the same tenth of a second,** with the spotter's place and no time of sight ([study](../research/holds_and_places.md)), and tells a squad of an unseen death within two seconds ([probes](../research/probes/watching_corner/README.md)). So one soldier's look serves his squad without anything being sent.
- **What a look finds** ([probes](../research/probes/watching_corner/README.md)): a four-second look finds a man who crosses; a man standing still at 75 m is seen about one time in three, because beyond 50 m Arma tests sight seldom ([sight retest](../research/sight_retest.md)).
- **Holds are short in the town fights.** Median ten seconds, and at the end of 87% of them the squad's last sighting was under 30 s old ([count](watching_corner.md#what-the-count-says)). In those fights the window from 30 to 180 s is seldom reached. It is reached where the maintainer plays: squads that hold a place for minutes. **So the first step is a count,** below, in fights with a lull in them.

## Proposed change

Three parts, each with a script variable, all only with `bcombat_dev_body`.

### 1. More than one look a sighting (`bcombat_look_again`)

The "looked already" rule becomes a price. After a look at a sighting that showed nobody, the next look at the same sighting is allowed again, but only after a pause that doubles with each empty look (first value 15 s, then 30, then 60), and never more than three in a hold. A look that shows a man, a new sighting by anyone in the squad, or a new hold starts the count afresh. The existing rules stay: the lull after a round near him, pressure, his stance, his own fire, "sees his target".

### 2. The window grows from 30 s to the memory (`bcombat_look_memory`)

- **Who is still an enemy to look for.** A holder's situation takes in the enemies of `bcombat_fnc_memory_known` up to `bcombat_memory_seconds` (180 s), his own sightings and his squad's, beside those Arma's list gives him within 30 s. The memory's place is given for the whole 180 s **to this caller only**, with an error that grows with age (first value: a metre for every two seconds past 30, so 75 m at 180 s). Every other reader of the memory keeps the bearing.
- **What the look is.** The same two the holder has: the rise over his cover, if a rise shows the remembered place or the ground within the error of it, and with a corner beside him a lane toward it (`lib/corner_watch.sqf`, whose 30° rule already allows for an enemy who has moved). Nothing is fired at a remembered place; he fires only at a man he then sees, as now.
- **What it is worth.** On the blind holder's scale. A look on a fresh report keeps its worth. A look on memory is worth less the older the sighting (from the look's present worth at 30 s to a third of it at 180 s), **and more the longer nobody in his squad has had any enemy in view or has looked** (nothing extra under 20 s, rising to the full worth of a look on a report at 60 s). The second term is the initiative: when the whole squad is blind, somebody's look becomes worth taking. It reads one number kept on the group, the time of the squad's last view or look, written where a look begins and where a sighting is noted.
- **What keeps him there to look.** Waiting, which today is worth nothing once the squad's last sighting is 30 s old, keeps a small worth while he remembers an enemy and a look is still to come, so the comparison does not send him back to the formation a second before he would have looked. It does not outlast the hold's own cap, an order, or the squad moving on: those end the hold as they do now.

### 3. The corner routine's turn on memory

With a corner beside him the same enemy of memory can be the routine's lane cue past 30 s, at the lane's worth scaled as in part 2. Two empty looks send him to look for another corner as now. This part is a few lines once part 2 exists, and is kept apart so the count can tell rises from lanes.

### What does not change

- **Permissions.** Every rule of the look and of the routine: `bcombat_fnc_may_look_at`, a player's target, hold fire, stance set by a mission, `COVER` and fire locks, the hold's cap, an order to the squad. A player-led soldier looks under the same admission as the corner on Dev: Body.
- **Knowledge.** Only sightings he or his squad had, at the place they had them. The enemy's object is asked nothing.
- **Ownership and commands.** The look is the blind hold's own task and the routine's own turn; no new issuer. One new piece of state, the group's last view or look, cleared with the memory.
- **No planner.** Nobody is chosen to look. The squad's number only lowers the worth for the others after one has looked.

### Alternatives considered

- **A timer: every holder looks every N seconds.** Rejected: a metronome, and all of a squad at once.
- **The leader, or the nearest man, is told to look.** Rejected: a squad planner.
- **Keep the 30 s and only allow more looks.** Not enough: the maintainer's case is the squad that has seen nothing for a minute.
- **Suppress the remembered place instead of looking.** Different thing: fire at a place nobody sees. The mod has its own rules for that and this design does not touch them.

## Implementation and verification

**First, a count, no mod code** (a probe beside `docs/research/probes/watching_corner/`): in fights with a lull (the attackers hold fire or withdraw behind houses for a minute and come on again), per hold-second: is anyone in the squad looking at an enemy; how old is the squad's youngest sighting; how many enemies of memory between 30 and 180 s does the holder have; would a rise or a lane toward the remembered place be open; and where the remembered enemy really is (for the observer only: within the error, behind the same cover, gone). It answers how much hold time the window has to work with, and how often a look would have had anything to see. If under about 5% of hold time lies in the window in such fights, part 1 is built alone and the rest waits for a scene that shows it.

**VR tests.** Should win: a holder who saw an enemy 45 s ago, calm, squad blind for a minute, a rise that shows the place: he looks, and when a man stands there he sees him and fires. Should lose: the same with a squad mate who looked ten seconds ago; with three empty looks behind him; under pressure; with a man of his own in view. Constraint: hold fire, a player's target, a mission's stance, the hold at its cap. The squad's number: two holders side by side do not come up in the same second. The switch off: as on `master`.

**In fights with a lull,** the build against `master`, both with Dev: Body on. Intended: looks on memory a fight, the share that showed a man, seconds from the enemy's return to the squad's first sighting of him (the figure this is for), turns and looks on a report that followed a look on memory. **Harm, with sizes:** hits taken while looking per look, against the look on a report today, up by more than half; holds that outlast the squad's move by more than five seconds; looks a holder-minute above four (the metronome). And the three fight lines as elsewhere.

**What would close it.** If looks on memory show a man less than one time in ten in fights where the enemy does come back, the worth is wrong or the memory's place is no guide, and the window goes back to 30 s with part 1 kept.

## The measure in fights (written before the fights, 27 December 2026)

**Two measures,** both with Dev: Body and Dev: Cover on in both arms.

1. **An early return** ([quiet-spell probe](../research/probes/quiet_spell/README.md), `--look`): eight men at a town post, a column that breaks off contact, is out of sight and comes back on foot from where it hid 50, 80 or 115 s after breaking off. Three towns, both sides, matched pairs, the three variables off against on. For the end of a hold, the same scene with a MOVE order to the post after 120 s and no return.
2. **Town fights, 24 against 24,** 150 s, `master` against the branch, for the three fight lines. No lull is arranged there. What it can show is harm.

**Intended:**

| What | Intended |
| --- | --- |
| Looks on memory a fight | At least one in most fights that had contact, against none |
| Share that showed a man, after the return | At least one in ten. Below that the window goes back to 30 s with part 1 kept, as the plan says. Before the return nobody is there to be seen, so the share over all looks is given beside it and decides nothing |
| Return to the squad's first sighting | Shorter. The figure this is for |
| Looks and turns on a report within 30 s of a look on memory that showed a man | More than none |

**Harm, with sizes:**

| What | Harm |
| --- | --- |
| Hits taken while looking, a look | Looks on memory more than half above the looks on a report |
| Holds after the squad's order to move | The last release more than 5 s later |
| Looks a holder-minute | Above four |
| Town: attacker progress | 10 m less |
| Town: attackers' sustained stops | 5 points more |
| Town: dead, both sides together | 1.5 more a fight |

**Reading.** By the interval of the paired difference (whole pairs resampled, 95%). Harm stands when the interval lies beyond the line, is ruled out when it lies inside, and is unresolved otherwise.

## Results and handoff

**In short.** All three parts are built and hold in VR. In fights where the enemy came back 50, 80 or 115 s after breaking off, looks on memory **happened seldom**: 13 in 36 fights, in 10 of them, against the intended one in most fights. One of the 13 showed a man; after the return it was one of four, too few to judge the closing rule by. Whether the squad sees the returning enemy sooner is **unresolved**. The clearest effect is another one: more looks on a **report**, 1.89 to 3.22 a fight, most of them round a corner. No harm line was crossed. Two stay unresolved: the hits a look, and the dead in the town fights.

**Next action** — A playtest ([review and merge](#the-coordinators-review-and-the-merge-26-december-2026)). If looks on memory are to be common enough to judge, the thing to change is where a look can be taken from, not its worth: no rise to the place is open three times out of four.

### Results in fights

**An early return.** 84 fights in three towns, all without script errors: 36 pairs with a return and 6 with a MOVE order. Revision `37378aba`, both switches on in both arms, the three variables off against on. Intervals are 95%, by whole pairs.

| What | Off | On | Change | Reading |
| --- | ---: | ---: | --- | --- |
| Looks on memory a fight | 0 | 0.36 | +0.36 [+0.17, +0.58] | **Not reached.** 10 of 36 fights had one |
| Of those after the return, showed a man | – | 1 of 4 | exact interval 0.6 to 81% | **Unresolved.** Four looks do not test the line of one in ten |
| Return to the squad's first sighting, mean s | 20.4 | 16.6 | −3.9 [−15.1, +6.2] | **Unresolved.** The medians go the other way, 4.4 to 6.2 s, unresolved too |
| Looks on a report within 30 s of a look on memory that showed a man, a fight | 0 | 0.22 | +0.22 [0.00, +0.67] | Seen once: eight looks, all in one fight |
| Looks on a report a fight | 1.89 | 3.22 | +1.33 [+0.08, +2.56] | More. Not an intended outcome that was written down |
| Looks a holder-minute | 0.28 | 0.46 | +0.18 [+0.02, +0.35] | Harm (above four) ruled out |
| Order to the last release, s | 0.81 | 3.37 | +2.56 [+0.83, +4.31] | Harm (5 s) ruled out on the mean of six pairs, but later. See below |
| Hits after the return | 8.47 | 7.03 | −1.44 [−4.19, +1.33] | Unresolved, no line |
| Dead after the return, both sides | 3.03 | 2.72 | −0.31 [−1.03, +0.42] | Unresolved, no line |

Every look from the start of the quiet spell on, in all 84 fights:

| Variables | On | Way | Looks | Showed a man | Hits |
| --- | --- | --- | ---: | ---: | ---: |
| Off | a report | lane | 62 | 11 | 2 |
| Off | a report | rise | 12 | 2 | 1 |
| On | a report | lane | 113 | 17 | 1 |
| On | a report | rise | 13 | 2 | 0 |
| On | a memory | lane | 3 | 0 | 0 |
| On | a memory | rise | 16 | 1 | 0 |

- **Hits a look.** No look on memory was hit, in 19. That does not rule the line out: up to 18% of such looks could be (exact 95%), and the line lies at 6%.
- **How good a guide the place is.** Of the 19 looks on memory 15 fell in the quiet, where nobody was there to be seen. Four named a man who was dead. The living were a median 15 m from the remembered place in the quiet and 43 m in the four looks after the return.
- **Why so few.** In the pilots a rise to a remembered place was open in 743 of 2,885 seconds at a spot with a memory. The squad must also have been blind for most of a minute, and the soldier rested and free. And the returning enemy stands in somebody's line within seconds (median 3.7 s with the variables on, 1.6 s off), so most first sightings need no look.
- **More looks on a report** come from parts 1 and 3 together, which the arms do not separate. A lane on a report showed a man in 17 of 113 looks against 11 of 62.
- **The later release.** A squad is released in one moment, 0 to 3 s after the order as the squad's check falls, and in two of the six fights with the variables off nobody was in a hold, which counts as 0 s. Two soldiers were later than the rest, 5.6 and 7.8 s after the order: both were finishing a turn round a corner on a **report** a second old, which `master` lets them finish too. No look on memory outlasted an order.

**Town fights,** 24 against 24, 15 pairs a side, `9d65646d` against `37378aba`, both switches on in both arms:

| What | Base | Branch | Change | Reading |
| --- | ---: | ---: | --- | --- |
| Attacker progress, m | 51.2 | 50.1 | −1.1 [−5.3, +3.4] | Harm (10 m) ruled out |
| Attackers' sustained stops, points | 27.9 | 27.8 | −0.1 [−1.7, +1.5] | Harm (5 points) ruled out |
| Dead, both sides | 11.2 | 12.0 | +0.8 [−0.7, +2.3] | **Unresolved** against 1.5 |

The dead by the attackers' side: from the west +2.0 [+0.1, +3.8], from the east −0.4 [−2.5, +1.6]. The action records of these fights hold no rise on a memory at all (65 looks over cover on a report, 57 at the base), so part 2's rises are not what moved it. Lanes on a memory are not told apart there.

**The pilots,** which are not in the tables. In the first (nine pairs) the enemy was set back at his saved spots and stood in view at once; three looks on memory, none showed a man. So the scene was changed to a return on foot. The second (nine pairs, attackers on one side) had three, none showed a man. Between them the number of memories asked went from two to three and the points beside the place were added.

### In VR

`test_look_memory` (M1 to M14) and W11 of `test_corner_watch`.

- **He looks:** at a place seen a minute ago by a squad blind since, at a score of 5.3; he was up and saw the man there about 2 s later, and fired.
- **He does not:** with a squad mate who looked or saw an enemy ten seconds ago, under pressure, with an assigned enemy in view, on hold fire, with another target of a player, a mission's stance, a `COVER` lock, at the hold's cap, or after three empty looks.
- **A man who died unseen** is looked for like any other: 12 s, no shot, and it counts as empty.
- **Two holders side by side** do not come up in the same second.
- **The order that ends a hold** ends the look.
- **Off:** with the dev feature or a part's variable off there is no such look, and what he weighs is what it was.
- **Cost:** 0.42 to 0.46 ms a question against 0.17 to 0.20 without, for a blind holder.

### Checks

| Check | Result |
| --- | --- |
| `hemtt check`, `hemtt build --no-bin` | Clean |
| `python3 tools/run_tests.py self-test` | Pass |
| `python3 tools/run_tests.py --hc -j auto`, once, on the final code | 147 passed, 0 failed, 0 skipped, 0 script errors, `test_hc_locality` passed |
| Reader of the probe, `test_read.py` | Pass |

**Not verified.** No playtest. Nothing on a Headless Client, with a player's squad in a fight, or with JIP beyond the suite; the pair on the group stays on the machine that owns the group and starts anew after a handover. The three parts were not measured apart. Whether looks on memory find a man often enough to be worth keeping is open: that needs many more looks than this scene gives.

### What was built

All of it needs `bcombat_dev_body`. The three script variables are true and each part goes back to `master`'s rule with its variable false.

| Part | Variable | What |
| --- | --- | --- |
| 1. More than one look a sighting | `bcombat_look_again` | `bcombat_fnc_look_spent` (`blind_hold.sqf`) replaces "looked already" for the blind holder's look and for his ordinary opening. After a look that showed nobody the next waits 15 s from its end, after the second 30 s, and after the third the hold has no more. The hold keeps the count and the end of the last look; a look that shows a man, a newer sighting of the squad or a new hold starts afresh |
| 2. A look on memory | `bcombat_look_memory` | `bcombat_fnc_blind_recall`, asked when no look on a report is open. The three latest memories from 30 to 180 s old, each at its place and, if no rise shows that, at four points half the error to each side. Score 15 × share − 3 kneeling or 5 standing − the cover given up. The share is the plan's two terms multiplied: 0 to 1 while the squad has been blind 20 to 60 s, and 1 to a third as the memory goes from 30 to 180 s. The squad's last view and last look are one pair on the group |
| 3. The corner's turn on memory | `bcombat_look_corner` | A lane may rest on a sighting up to 180 s old, at the lane's worth times the same share. `bcombat_fnc_corner_return` lets a holder look for a corner again, once a minute at most |

**The three code facts.** *The rise refuses an old place:* the task carries the place, its date and its share in its own opening, and `bcombat_fnc_opening_probe` judges a look on memory by those alone. Arma's estimate is not read until he sees somebody. *One go a hold:* `bcombat_fnc_corner_return` calls `bcombat_fnc_corner_consider` again in a hold that stands, for a sighting newer than the last try or for an old one worth at least half, and only when the routine has ended or is asking in vain. *The enemy's object:* until the soldier sees somebody, the task asks the memory whether the entry stands (`bcombat_fnc_may_look_memory`) and not the man whether he lives or is an enemy. A death counts only once the memory has it. Whoever he then sees himself, that man or another, turns the look into an ordinary one at him, dated by his own sight, and every rule on the object applies again.

### Where it differs from the design

1. **"The look's present worth at 30 s" is nothing:** a look on a report loses its whole gain by 30 s. The share is taken of the full gain (15) instead. A standing look on memory is therefore worth taking only when the squad has been blind for most of a minute and the memory is under about two minutes old; a kneeling one longer.
2. **Never more than three looks, so the 60 s pause is never reached.** The pauses are 15 and 30 s.
3. **Part 1 alone gives almost no second look at a report.** A look lasts 12 s, the pause 15 s and a report lives 30 s. The part works through parts 2 and 3.
4. **The small worth of waiting decides little.** Going back is only offered where he may leave (`bcombat_fnc_blind_may_leave`), which is never in a halt hold or under a player. Where he may, waiting is raised to `bcombat_blind_wait_worth` while a look on memory is still to come.
5. **Looks on memory share one count and one pause a hold,** whichever enemy they are for, so that three remembered enemies are not nine looks. Empty lanes count too, on a report as well.
6. **Four points round the place,** which the design allows ("the ground within the error of it"). In the pilot fights a rise was open in 743 seconds at a spot with a memory, and in 324 of them at the place itself.
7. **He does not rise with his back to the place:** it must lie within 90° of where he faces, since the look gives no turn.

### Before the build

Both things it waited for are on `master`: the repair of the lean and the slow look (Dev: Body) and [cover for as long as the squad is in combat](own_halt_cover.md#cover-for-as-long-as-the-squad-is-in-combat-design-26-december-2026) (Dev: Cover), which gives the holds that last through a quiet spell. The count came first, on `quiet_spell`.

**The count, 26 December 2026** ([research](../research/quiet_spell.md)): with cover in combat on, 3,591 of 7,058 hold-seconds of a five-minute lull lay between 30 and 180 s after the squad's last sighting (50.9%; 36.8% by the newer personal dates). That is far over the 5% line, so all three parts are worth building. The opportunity is much smaller than the time: only 695 of those seconds were at the held spot with a readable memory, a rise was open in 202 and a lane in 149, and of 2,059 memories read at held spots 378 named a dead man, 1,196 lay within the proposed error and 485 were gone. **What a look would find is not measured:** the enemy came back after 300 s, when a memory of 180 s has lapsed; a return between 45 and 120 s is the test, and belongs to the build's own measure. **Order of work:** most hold time in a lull is not spent at the spot ([reading](own_halt_cover.md#at-real-length-the-coordinators-reading-of-the-count-26-december-2026)); a look needs a man at his cover, so that comes first.

**For the builder, before part 2 and 3** (checked by the coordinator against `master` at `81cd79cf`; an outside [check of this design](../workpad/proposals/look_on_memory_check_gemini.md) and an [inventory of rules that need a fresh threat](../workpad/proposals/fresh_threat_rules_gemini.md) say more, unchecked):

- **The rise itself refuses an old place.** `bcombat_fnc_opening_probe` (`task.sqf`) takes the place through `bcombat_fnc_anchor_from_knowledge`, which refuses any sighting older than 60 s unless the caller waives the age (only Halt does), asks `bcombat_fnc_opening_age`, and refuses when Arma's estimate has drifted from the point by more than 2 m, or `bcombat_blind_look_drift` for a look on a report. A look on memory needs its own dated place here, as the look on a report has (`bcombat_fnc_blind_dated`), and must not follow Arma's running estimate.
- **The corner routine has one go a hold.** `bcombat_fnc_corner_consider` is called when a hold begins (`bcombat_fnc_cover_hold_begin`) and not when it is renewed. The routine ends for good after four asks without an offer ("no corner", `bcombat_corner_asks`) or three empty turns ("nobody found"). In a hold of minutes that is over in the first twenty seconds or so. Part 3 therefore needs a way back into the routine, on a new cue, in a hold that stands.
- **What still asks the enemy's object.** `bcombat_fnc_may_look_at` and the fire task test `alive` and enmity of the man. For a look at a remembered place the death must come from the memory (`bcombat_fnc_memory_death`: only a death the squad saw), not from the object.

## The coordinator's review and the merge, 26 December 2026

**Merged behind Dev: Body under the standing word, for play.** Three variables, each on with the switch: `bcombat_look_again`, `bcombat_look_memory`, `bcombat_look_corner`.

- **Read:** the whole change to the mod. Every new path asks for `bcombat_dev_body`. A look on memory carries its own dated place and asks nothing of the enemy's object until the soldier sees somebody himself; from then on it is an ordinary look at a man he sees. It issues no command of its own and ends with the order that ends the hold.
- **Gate:** `master` merged in, the shard plan unchanged by that, `hemtt check` clean, self-test passed, and the suite once on the merged tip: 147 passed, none failed, no script errors, the locality test passed. The builder's suite on its own tip was 147 of 147 too.
- **What it shows.** In VR he comes up at a place seen a minute ago by a squad blind since, sees the man there after about two seconds and fires, and does none of it under the eleven conditions that should stop him. In fights more looks are taken on a report, 1.89 to 3.22 a fight, mostly round a corner.
- **What it does not show.** The thing it was built for: looks on memory were taken in 10 of 36 fights with an early return, 19 in all, and one showed a man. Whether the squad sees a returning enemy sooner is unresolved, −3.9 s in the mean [−15.1, +6.2] with the medians the other way. The builder's reading is that the limit is where a look can be taken from: a rise to the remembered place was open a quarter of the time. I agree, and it points at the same thing as the count at house walls: the soldier's place, not the worth of the look.
- **Two things to watch in play.** A squad ordered on lets go of its last man 2.6 s later in the mean [+0.8, +4.3], which is within the line of 5 s and was in both late cases a turn on a fresh report that `master` lets him finish too. And the dead in the town fights, +0.8 a fight [−0.7, +2.3], is unresolved against the line of 1.5; no rise on a memory took place in those fights, so if it is anything it is the extra looks round corners.
- **Not measured apart:** the three parts. If play or a later count speaks against the extra looks on a report, the first variable is the one to turn off.
- **Not played.**
