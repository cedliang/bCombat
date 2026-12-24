# Fighting from a corner: the driven step and the corner routine

[Roadmap: what the body can deliver](../decision_roadmap.md#what-the-body-can-deliver) · In progress, 26 December 2026 · Base `271fdcd8` · Work `claude/corner_routine`

## Decision and scope

A soldier who holds cover behind the corner of a house sees nothing and hits nothing until his hold runs out, or he stands in the open past it. The outcome wanted: he hides a fixed distance inside the edge, comes out by a lean or one step, fires a burst and goes back, again and again, for as long as bCombat's own hold keeps him there.

Two new parts, both behind the dev feature `bcombat_dev_body`. With it off nothing changes.

- **The step** (`lib/step.sqf`): one short walk, played by script, that ends where it was asked to.
- **The routine** (`lib/corner.sqf`): recognises a corner near him, seats him there and takes turns out of it.

Unchanged: when he looks for cover, which cover wins, how long a hold lasts, the shipped lean, what makes him fire. No setting is added.

The six choices of the research are answered for now by the coordinator on the maintainer's behalf. Each one is a script variable or one line, so that it can be turned round:

| Choice | Answer built | Turned round by |
| --- | --- | --- |
| Stop a step by `switchMove` | No, the stride plays out | `bcombat_step_stop_by = "switch"` |
| Pulse his combat mode against an engine `ATTACK` in RED | Yes, for a seated soldier only | `bcombat_corner_pulse = false` |
| Hold fire while hidden | Yes, inside the routine only | `bcombat_corner_hush = false` |
| The cover move aims at the spot | Built, tried, and off since: it cost men ([below](#results-and-handoff)) | `bcombat_corner_aim = true` |
| The shipped lean | Left as it is | |
| How long he is kept | The hold's rules, unchanged | |

## Evidence before implementation

[The step and the corner](../research/step_and_corner.md) holds the measurements and a working prototype in lanes at 40 m.

- **Confirmed there** — One step seats him within 0.15 m from up to 1.5 m away. A kneeling lean brings the first round 0.75 s after the word, a step 1.5 s. Hidden again after 0.8 to 1.1 s. The pulse kept him in 64 of 64 lanes in RED. bCombat's own hold at the same corner hit in 1 of 12.
- **Confirmed in the code** — While a hold runs, no task does, so nothing in the registry speaks for him. `bcombat_fnc_can_reposition` is false while `MOVE` is off, except for a hop. The voluntary layer goes quiet while `FIREWEAPON` is off. The pause of an engine `ATTACK` ends for good once its guard says no.
- **Hypothesis** — In fights the routine raises hits a hold by more than hits taken a hold. It fails if few holds stand near a corner he can recognise (11% on a village map), if the threat is seldom placed well enough to ask, or if enemies move so much that the corner found is soon wrong. The shares below tell which.
- **Verify** — How it behaves with several enemies, with a squad round him, and on a Headless Client.

## Proposed change

**Trigger.** Whenever a hold begins, he asks whether a corner lies within 2.2 m of him for the threat as he knows it. He asks again at most every 5 s and four times a hold, and only while he has nothing to shoot at. If there is one he knows of it, and nothing about him changes. He goes there at the moment a turn out of it is worth taking, the walk included, and takes the turn at once. He does not hide at the corner beforehand: a place just inside an edge hides him from one enemy, the middle of a face from many. So he does not go either when it would bring him into the view of another enemy he knows of who cannot see him where he is.

**The offer** needs a hostile he knows, placed to within 2 m or a fifth of the range, 10 m or more away and in range of his rifle, ground on which he can stand, and a spot and a way out that nobody has reserved or stands on.

**The turn** is compared with staying down, on the scale the voluntary look already uses: the engagement bonus times the share of turns that bring a round, less how old the sighting is, what he shows and turns that found nobody, against his suppression. Lean and step are two options of the same comparison. A turn that found nobody makes him wait longer. Three in a row end the routine. If the corner gives no line to the man he fights, the next enemy he can place is asked for.

**When Arma looks.** Beyond 50 m Arma tests a soldier's sight again only after 20 s, less 10 s for every metre moved ([measured](../research/sight_retest.md)). A man who came out a second too early was blind for his whole turn, and that was most turns at the ranges of the fights. So the routine keeps that clock from his own sightings and his own movement, prices a turn by the seconds he would be out before the test, and comes out when it is due. Nothing brings the test about, and nothing of the enemy's movement is used.

| Situation | Expected result | Reason |
| --- | --- | --- |
| Holds a house corner, enemy along the far face | Seated, then out and back every few seconds | The case the routine is for |
| A crate stands where he would come out, or a jog narrower than a man | No offer. The hold goes on as today | No room to come out, or to hide |
| Something 0.9 m in front of him | Steps, no leans | A lean would only tip his head |
| Suppressed above 0.5 while out, or hit | Back at once | |
| Knows a corner, but is suppressed, has fired in the last 3 s, or a second enemy would see him there | Stays where he is, untouched | The corner is for coming out of |
| Seated, and an enemy other than his own has him in view | Leave to fire from where he is | Hidden from one is not hidden |
| Suppressed above 0.25 while hidden, hold fire, fire locked by the mission, a friend in the line | No turn | |
| Less than 3 s of the hold left | No turn | A turn may not lengthen a hold |
| A new order, a lock, captive, a grenade, another machine | Given over where he is, everything returned | Orders before initiative |
| A better cover, a throw, an enemy he sees from his spot | That task takes him. After fire or a throw he is seated again if the hold still stands | One owner at a time |
| Fire while he is out that would have him run for cover | Back to his corner, if it covers him from that fire. Else he runs | His cover is a step away |
| The hold is up for review while he is out | The review waits for the turn to end, 8 s at most | |

**Ownership.** The cover hold stays the owner with its `STOP` and its `"move"` claim. Seating and each turn run as a registry task, `bcombat_fnc_task_corner`, at the priority of return fire after a hit: cover, throws and grenades take him out of it, the danger queue does not. Between turns no task runs. The seated state belongs to the hold and ends with it: releasing the `"move"` claim ends the routine.

| Command | When | Given back |
| --- | --- | --- |
| `disableAI "MOVE"` (`bcombat_step_ai_state`) | From the first frame of a stride until he stands, 1 to 2 s | At the end of the step, whatever ended it |
| `disableAI "FIREWEAPON"` (`bcombat_corner_ai_state`) | While seated and hidden from every enemy he can place | When he is out, and at every end |
| `playMoveNow`, `playMove`, `playActionNow` | The stride, its stop, the lean and its end | The rifle stop of his stance |
| `setVectorDir` | Turning at rest at a man's rate, small corrections in the stride | |
| `setUnitPosWeak "Middle"` | While seated, under bCombat's stance tag | `AUTO` at the end, if the tag is still the routine's |
| `setUnitCombatMode` | The pulse, seated and hidden, at most twice a second | In the same call |

**A feature is one flag.** If a mission locks `MOVE` or `FIREWEAPON` while the routine has it off, nothing shows it. Where the lock includes `ANIM`, as `disableAI "ALL"` and posing scripts do, both are owed until `ANIM` is back. A lone lock in that moment is lifted by the hand-back. That is documented in the [inventory](../command_ownership.md), and the time is kept short.

**Rejected.** The routine as a task that runs as long as he is seated: it would hide the hold from the sweep that ends it, and every reaction would have to preempt it. A rewrite of the held edge walk (`bcombat_fnc_task_peek`): its rules belong to the halt posture, and it stays for places without a corner. Holding `MOVE` off for the whole time: Arma then plans nothing for him, and the way out on release was seen in the lanes.

## Implementation and verification

| Step | Functions or files | Check and expected outcome |
| --- | --- | --- |
| The step | `lib/step.sqf`; `can_reposition`, `settle_ai_state`, `on_unit_local` | VR: arrives, refused under each lock, through a wall, through a man; `MOVE` back at each end |
| The recogniser | `lib/corner.sqf` | VR: the maintainer's three cases |
| The routine | `lib/corner.sqf`; one line each in `task_set`, `owner_release`, `cover_hold_begin`, `cover_dispatch`, the maintenance sweep, the `ATTACK` pause, three guards | VR: seat, turn, back; gives way; the pulse bounded; off equals master; hand-over between machines |
| Records | `lib/action.sqf` table | One act for each turn ("corner turn") and one for each seat ("corner seat"), one count for each refused offer, for each run that asked ("corner aim") and for each hold's end with the reason it brought no turn ("corner end") |
| Fights | `ab --base . --head . --head-setting bcombat_dev_body=true`, `bench_corner` from `claude/cover_scenes`, `tools/panel.py` | See below |

**It should come in if** hits a hold rise, hits taken a hold rise by less, and no hold lasts longer than its rules say. Read first how many holds were offered a corner, seated and turned. A nought in the fights with few seats says nothing about the routine. A nought with many seats says the routine is not worth its turns, and it is then revised at the step that fails.

**What decides it, written down before the runs.** A whole fight shows little of a feature that few holds get and that helps whoever uses it. So the soldiers offered a corner are compared with each other within the same fights: a coin decides whether the routine takes him or he goes on as without it ([arms](../research/probes/corner_routine/README.md)).

- The coin is tossed when he would go to the corner. (In the first run it was tossed when a corner was offered.) A first dozen fights is read for faults of the build alone, not for hits. It counts towards the 48 if nothing is changed after it.
- 48 fights, 24 against 24: `close_free`, `close_attack` and `broken_ground`, from both ends, four of each on both sides of `ab`, the dev feature on everywhere.
- Measured for 30 s from the toss: hits he deals, hits he takes, whether he is killed.
- It passes if hits dealt rise with a 95% interval above nought and hits taken rise by less. It fails if hits taken or men lost rise with an interval above nought and hits dealt do not. Else 48 more fights, once, and then it is reported as it stands.
- After that the coordinator's panel of whole fights, 20 pairs a scene, looks for harm: a loss counts if it was named beforehand (attackers' sustained stops, men alive on either side) and passes the [floors](../research/pair_symmetry.md).

**The comparison of a blind hold.** Another line of work has a holder without a view weigh staying, looking and going back every few seconds, and lets a module add an option of its own (`bcombat_blind_offers`). The routine keeps its own trigger for now, shaped so that it can be handed over: `bcombat_fnc_corner_bid` says what going to the corner is worth, on the scale of that comparison and without a command or a claim, and `bcombat_fnc_corner_go` commits to it.

**To watch in play:** whether the walk to the spot and the way back look like a soldier's own, whether he comes out in the right place, and whether two men at one house get in each other's way.

## Results and handoff

To be written.

## Next action

Build the step with its tests.
