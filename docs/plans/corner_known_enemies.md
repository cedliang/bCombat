# Corners against the other enemies he knows of

[Fighting from a corner](corner_routine.md) · In trial, 25 December 2026 · Base `claude/corner_routine` `8262b638` with `claude/blind_hold_assumed_1` `c116da01` merged · Work `claude/corner_known_enemies`

## Decision and scope

The corner routine looks for a corner against one enemy only, the one Arma has the soldier fight. In fights 29% of the looks that found none would have found one against another enemy he can place, and with them more than twice as many holds have a corner. The outcome wanted: he uses the corner that is there, against whomever his squad has had in view, and no man pays for it with more hits than it brings.

It needs both dev features, `bcombat_dev_body` for the routine and `bcombat_dev_cover` for a holder without a view, who may look at another enemy than the one he was given ([blind hold](blind_hold_return.md)). With either of them off the routine is as on `claude/corner_routine`. No setting is added.

## Evidence before implementation

- **Confirmed** — In 8 fights 841 looks found no corner against the enemy fought, and 243 would have found one against one of four others ([what it lacked](corner_routine.md#what-it-lacks-to-be-offered-to-a-blind-holder)). In 213 of them the rule for a look from a hold said no, because Arma had given him another man.
- **Confirmed** — A blind holder may look at another enemy than the assigned one while he does not see that one ([blind hold](blind_hold_return.md)).
- **Confirmed** — Told to attack a man he cannot see, he fires at the second enemy when he comes out: 3 to 5 turns and 3 to 14 hits a lane, by his own `doTarget`, a `commandTarget` or his leader's (`test_corner_others`). In a few lanes the first turns bring no round.
- **Not known** — How often such a corner has yet another enemy looking at it. The forecast on `claude/cover_to_cover_assumed_1` says that a step which shows one enemy is open to another one in 27% in dense cover, 70% in the open and 37% in a village.

## Proposed change

**Whom he asks about.** First the enemy he fights, as before. Then those of his known enemies whom a living member of his squad has had in view within the memory of an initiative, the latest first, at most five in all and each at least eight degrees from the ones before. The corner found belongs to that enemy, and he remembers him: the going, the seat and the turns are weighed against him for as long as his squad's sighting is fresh, and against the enemy he fights after that.

**What it costs.** One frame places the enemies, and one enemy a frame is then looked at, of one soldier on a machine. The looks of a sweep follow each other in successive frames. A hold has four sweeps, five seconds apart, as before.

**Who sends him.** A holder without a view has one comparison for all he can do. There the corner is one more option, at the worth of a turn now (`bcombat_blind_offers`). The routine's own trigger steps back: when the corner is worth going to it asks for that comparison, at once and not at the next sweep, and no more than every two seconds. A holder with a view is sent by the routine's own word as before. The hooks are now asked before waiting is weighed, so that one with something to offer counts as "something to be had now", like a look.

| Situation | Expected result | Reason |
| --- | --- | --- |
| No corner looks at the enemy he fights, one looks at the second enemy whom a squadmate sees | He goes there, comes out and fires at the second | It is the one place from which he can fight |
| The first comes into his view meanwhile | He takes no further turn at the second | He is not to turn his back on the man he was given and sees |
| Nobody of his squad has seen the second for the memory of an initiative | The corner is weighed against the enemy he fights, and where it does not cover him from that one he looks for another | |
| `bcombat_dev_cover` off | As on `claude/corner_routine` | |

Owner, claims, locks and release are those of [the routine](corner_routine.md#proposed-change). Nothing new is commanded.

## Implementation and verification

| Step | Functions or files | Check and expected outcome |
| --- | --- | --- |
| Whom to ask about | `bcombat_fnc_corner_asks`, `bcombat_fnc_corner_tick_ask` | `test_corner_others` E1, E2: he finds the second's corner; one soldier and one look a frame |
| For whom | `bcombat_fnc_corner_about` | E1, E5: remembered; a dead man's corner is given up |
| Leave to look at him | `bcombat_fnc_corner_barred` | E3, E4 |
| The comparison | `bcombat_fnc_corner_blind_offer`, `bcombat_fnc_blind_offer` | E1: every going of a blind holder comes from it; `test_blind_hold` unchanged |

### What decides it, written down before the runs

The coin of [the routine's own trial](corner_routine.md#implementation-and-verification), [known.sqf](../research/probes/corner_routine/README.md): tossed when he would go to the corner. As built he goes. Else the hold has no routine, and the comparison that had chosen the corner is made again at once without it. Both dev features are on for everybody. Measured for 30 s from the toss. Each toss carries whether the corner is for the enemy he fights ("own") or for another ("other"), who sent him, and how many further enemies he knows could see him where he comes out.

- 12 fights first, read for faults of the build and for the cost of a look alone. They count if nothing is changed after them.
- 48 fights in all, 24 against 24: `close_free`, `close_attack` and `broken_ground` from both ends, four of each on both sides of `ab`.
- **The routine as offered now passes** by the rule it passed before: over all tosses hits dealt rise with a 95% interval above nought and hits taken rise by less. It fails if hits taken or men lost rise with an interval above nought and hits dealt do not. Else 48 more fights, once, and then it is reported as it stands.
- **The corners for others are judged by themselves as well.** They go out again, and he looks against the enemy he fights only, if over the "other" tosses hits taken or men lost rise with an interval above nought and hits dealt do not, or if hits dealt less hits taken fall with the whole interval below nought. They stay if hits dealt less hits taken rise with an interval above nought. In between they stay behind their switch, and the figures say how far it is known.
- **One follow-up is named beforehand:** if the "other" tosses where a further enemy could see him where he comes out take more hits than without the routine, with an interval above nought, that place is barred or priced, and the coin is tossed again for 48 fights.
- `close_free`, where the first build won nothing, is read by itself. With some 200 tosses an arm a difference below about 0.2 hits is not a finding there.
- The cost: the time of a look, of placing the enemies, and the worst frame of either.

## Results and handoff

To follow.

**Next action** — The first 12 fights.
