# A look on memory

[Participation from cover](../decision_roadmap.md#participation-from-cover) · [Work plan](../workpad/workplan.md) · Design by the coordinator, 26 December 2026 · Base `80326d8c` · Behind `bcombat_dev_body` · **Not built**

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

**Next action** — Not built. Both things it waited for are on `master`: the repair of the lean and the slow look (Dev: Body) and [cover for as long as the squad is in combat](own_halt_cover.md#cover-for-as-long-as-the-squad-is-in-combat-design-26-december-2026) (Dev: Cover), which gives the holds that last through a quiet spell. **The count is running** on `quiet_spell`, together with a count of what cover in combat does over five real minutes. The build follows the count, on one branch.

**The count, 26 December 2026** ([research](../research/quiet_spell.md)): with cover in combat on, 3,591 of 7,058 hold-seconds of a five-minute lull lay between 30 and 180 s after the squad's last sighting (50.9%; 36.8% by the newer personal dates). That is far over the 5% line, so all three parts are worth building. The opportunity is much smaller than the time: only 695 of those seconds were at the held spot with a readable memory, a rise was open in 202 and a lane in 149, and of 2,059 memories read at held spots 378 named a dead man, 1,196 lay within the proposed error and 485 were gone. **What a look would find is not measured:** the enemy came back after 300 s, when a memory of 180 s has lapsed; a return between 45 and 120 s is the test, and belongs to the build's own measure. **Order of work:** most hold time in a lull is not spent at the spot ([reading](own_halt_cover.md#at-real-length-the-coordinators-reading-of-the-count-26-december-2026)); a look needs a man at his cover, so that comes first.

**For the builder, before part 2 and 3** (checked by the coordinator against `master` at `81cd79cf`; an outside [check of this design](../workpad/proposals/look_on_memory_check_gemini.md) and an [inventory of rules that need a fresh threat](../workpad/proposals/fresh_threat_rules_gemini.md) say more, unchecked):

- **The rise itself refuses an old place.** `bcombat_fnc_opening_probe` (`task.sqf`) takes the place through `bcombat_fnc_anchor_from_knowledge`, which refuses any sighting older than 60 s unless the caller waives the age (only Halt does), asks `bcombat_fnc_opening_age`, and refuses when Arma's estimate has drifted from the point by more than 2 m, or `bcombat_blind_look_drift` for a look on a report. A look on memory needs its own dated place here, as the look on a report has (`bcombat_fnc_blind_dated`), and must not follow Arma's running estimate.
- **The corner routine has one go a hold.** `bcombat_fnc_corner_consider` is called when a hold begins (`bcombat_fnc_cover_hold_begin`) and not when it is renewed. The routine ends for good after four asks without an offer ("no corner", `bcombat_corner_asks`) or three empty turns ("nobody found"). In a hold of minutes that is over in the first twenty seconds or so. Part 3 therefore needs a way back into the routine, on a new cue, in a hold that stands.
- **What still asks the enemy's object.** `bcombat_fnc_may_look_at` and the fire task test `alive` and enmity of the man. For a look at a remembered place the death must come from the memory (`bcombat_fnc_memory_death`: only a death the squad saw), not from the object.
