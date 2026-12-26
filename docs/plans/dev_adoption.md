# The corner routine and the blind hold become the mod's own

[What the body can deliver](../decision_roadmap.md#what-the-body-can-deliver) · [Moving between positions](../decision_roadmap.md#moving-between-positions) · 26 December 2026 · Base `bc73a46e` · Work `claude/dev_adopt` · Precedent: [the body's adoption](body_adoption.md)

## Decision and scope

The maintainer played `master` with both dev features on, saw no faults, and adopted both lines for the next release. Everything behind **Dev: Body** (`bcombat_dev_body`) and **Dev: Cover** (`bcombat_dev_cover`) becomes what bCombat does. Both switches go, and with them the settings section **bCombat Dev**, which has none left.

- **Fighting from a corner** ([record](corner_routine.md)): a soldier who holds cover at the corner of a house or the end of a wall kneels inside the edge, comes out by a lean or one step, fires a burst and goes back. [Also against another enemy](corner_known_enemies.md) than the one he was given, if his squad has seen that one.
- **The blind hold** ([record](blind_hold_return.md)): a soldier in cover who sees no enemy weighs waiting, a look on a squad mate's sighting and going back. His squad's contact keeps the hold alive.

**What decides whether they run.** No setting is added.

| Line | Setting | Off means |
| --- | --- | --- |
| The corner routine | **Driven Movement** (`bcombat_allow_driven_movement`), as decided | He stays on his spot in cover, as before |
| Both | **Initiative in Lulls** (`bcombat_allow_initiative`) | Neither runs. The corner routine and the squad's clock asked for it before as well |

**One small difference from the dev build,** with Initiative in Lulls off: the maintenance sweep could then still put waiting and going back before a blind holder, though not the look. Now nothing of the comparison is asked, so that with the setting off he does what the last release does.

Unchanged: which cover wins, when he looks for it, how long a hold may last, what makes him fire, **Experimental: Native Lean**. The corner routine is not there for a hold without a squad leader.

## The parts and their variables

Plain script variables on each machine, no settings. They are for tracing a fault in the debug console and for benchmarks. Set one on the machine that owns the soldiers. On a server with a Headless Client that is `remoteExec` to both.

| Variable | As shipped | Off, a soldier |
| --- | --- | --- |
| `bcombat_corner_routine` | `true` | Never goes to a corner |
| `bcombat_corner_ask_squad` | `true` | Uses only a corner that looks at the enemy he fights himself, by his own knowledge |
| `bcombat_corner_pulse` | `true` | In RED is walked off his corner by Arma's `ATTACK` |
| `bcombat_corner_hush` | `true` | Fires while hidden too, for the most part into his own cover |
| `bcombat_corner_aim` | **`false`** | *On:* the run to cover ends at the corner itself. It [cost men](corner_routine.md#results-and-handoff) |
| `bcombat_blind_compare` | `true` | Without a view neither rises on a squad mate's word nor weighs going back. The squad's clock goes with it |
| `bcombat_blind_look` | `true` | Does not rise or step out to look at a place that a squad mate has reported. He still weighs waiting, going back and the corner, and his squad's sightings still date the enemies he knows of |
| `bcombat_blind_squad_clock` | `true` | Is sent back about ten seconds after his own last sight, whatever his squad sees |

`bcombat_blind_squad_clock` runs only together with `bcombat_blind_compare`: alone it [kept soldiers sitting for nothing](blind_hold_return.md#what-stands-and-what-is-open).

With `bcombat_corner_routine` and `bcombat_blind_compare` off a soldier in cover does what the last release does. The tests that said so with the switches off say it with these variables: `test_corner_moment` M1, `test_corner_others` E4, `test_blind_hold` C0 and C9.

**The older openings of a holder now have rivals.** A rise over the cover, the walk to its right edge and the native lean join the same comparison as waiting and the corner. Two consequences, both seen in the tests:

- Beside a corner that is worth it the corner wins (9.9 against 6 for the walk to the edge in `test_edge_response`).
- In the first seconds after he has lost sight of an enemy, waiting is worth up to 8 points and beats a rise (7.3) or the walk to the edge (6.0). Waiting loses 0.4 points a second, so such an opening comes about 2 and 5 s later than in the last release. The dev build did the same, and this was not changed here. [How often it happens](#how-often-the-routines-are-used) is counted below.

The tests of those three openings (`test_opening`, `test_edge_response`, `test_lean` and their part of `test_hc_locality`) ask what the opening itself does. They switch the corner and the comparison off.

The decision log keeps the line "look ended" only while action records are on. Until now Dev: Cover wrote it too, and that log has ten lines a soldier.

## The step and the corner without their frame handler

The routine runs in one frame handler for all its soldiers on a machine and the step in another, and both asked their own time limits there. If a handler fell silent, as [the run's did in 2 of about 1,400 test missions](hop_wait_deadline.md), nobody ended the routine. Now it has the bound the run got: the handler notes the time in each record it plays, and a record without a note for a second, or a second past its last possible end, counts as silent.

| Who asks | When | What happens |
| --- | --- | --- |
| The routine's task, while it moves him | Ten times a second | The routine ends where he stands, his fire and his feet his own. The hold goes on by its own rules |
| Maintenance, for a soldier who sits at the corner or still looks for one | Every 3 s | The same |
| The routine's own handler, for the step under it | Each frame | The step ends, and the routine sees that he has not arrived, as after any step that failed |

Whoever finds the silence takes the old handler out and sets up a new one for the soldiers who are left, with a fresh note for each. So one soldier loses his routine and the others lose a second. Mission time gains at most 0.1 s a frame, so a second is ten frames at least and one long frame is not mistaken for silence.

`test_corner_silent_handler` leaves single soldiers out of the handler in seven states of the routine and out of the step's on two walks, and then takes both handlers from CBA. Found out after 1.0 to 1.2 s where a task runs, and at the next round of maintenance elsewhere, so within about 4 s. Those who were let go then carried out a `doMove`. With the bound set out of reach the same test fails in 2 of 2: he stays leaned out or at the corner for as long as the test looks, and later routines on that machine do not run either. Why a handler falls silent is still not known.

## Before and after in fights

**Written before the runs.** Base `bc73a46e` as it plays by default, so with neither line, against the head with everything on. The adoption is decided. This is its record as a whole and no test of one part.

*The panel:* `python3 tools/panel.py run --base master --head . --pairs 10 --seed 261227 --action-records both --action-trace`. That is twenty mirrored pairs for each scene of the fights at 60 and at 30 frames, ten pairs of the ambush and ten of steady travel. Action records are on at level 2 **on both sides**, because the count of the routines below needs them. So the panel does not run the mod as it ships.

*The same fights as shipped:* `python3 tools/panel.py run --base master --head . --pairs 20 --seed 261228 --only fights60 --action-records none`, with no records on either side. Ten pairs were planned. It became twenty, before this set was started, because the first set crossed two lines on broken ground at 60 frames. It runs on the build with the [repairs](#twelve-points-from-an-outside-check), the first set on the one before them.

What would show harm, against the [floors of one build against itself](../workpad/shelf_control.md) (half-widths of the paired difference, master `74949a13`):

| Measure | Harm is | Floor |
| --- | --- | --- |
| Attackers and defenders alive, each fight scene | An interval that leaves out zero on the side of more dead, for either side | Attackers 0.087 and 0.16 (60 frames, broken ground and village), 0.11 and 0.15 (30). Defenders 0.045 and 0.14, 0.078 and 0.13 |
| Attackers' sustained stops | More, beyond the floor | 0.020 and 0.025 (60), 0.022 and 0.025 (30) |
| Ground gained | Less, beyond the floor | 14 and 12 m (60), 14 and 13 m (30) |
| Ambush: own dead, hits taken | More, by an interval that leaves out zero | 80 m: 1.05 and 4.9. 200 m: 0.58 and 2.4 |
| Ambush: ambushers killed | Fewer by half of the base's or more, at either range | 80 m: 0.68. 200 m: 0.66 |
| Travel under an ambush: share that made its way | Less, beyond the floor | 0.024 |
| Script errors | One | 0 |

About four of 59 intervals leave out zero between two copies of one build. So one line crossed alone is a reason to look at it, and two that say the same thing are a finding. Both sets are read, and a line crossed in one of them and not in the other is reported as that.

What was found before for each part stands in its own record: [whole fights with the routine](corner_routine.md#whole-fights-for-harm), [with the look on a report](corner_routine.md#a-look-on-a-squad-mates-report), [the blind hold's panel](blind_hold_return.md#the-panel).

## How often the routines are used

*To be filled in from the head side of the panel.* Counted a fight and a scene: cover holds, holds with a corner offered, soldiers seated, turns, turns that fired, rounds and hits from turns, looks on a report, how many of them ended in a sighting and in a round, and the share of hold time without a view. For each step, what most often keeps a hold from the next. The next round of work starts from these figures.
