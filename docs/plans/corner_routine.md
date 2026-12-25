# Fighting from a corner: the driven step and the corner routine

[Roadmap: what the body can deliver](../decision_roadmap.md#what-the-body-can-deliver) · Built and through its test, 25 December 2026, not watched yet · Base `271fdcd8` · Work `claude/corner_routine`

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
| Hold fire while hidden | Yes, inside the routine only, and by his weapon's shot timer instead of a lock ([why](#the-missions-locks)) | `bcombat_corner_hush = false` |
| The cover move aims at the spot | Built, tried, and off since: it cost men ([below](#results-and-handoff)) | `bcombat_corner_aim = true` |
| The shipped lean | Left as it is | |
| How long he is kept | The hold's rules, unchanged | |

## Evidence before implementation

[The step and the corner](../research/step_and_corner.md) holds the measurements and a working prototype in lanes at 40 m.

- **Confirmed there** — One step seats him within 0.15 m from up to 1.5 m away. A kneeling lean brings the first round 0.75 s after the word, a step 1.5 s. Hidden again after 0.8 to 1.1 s. The pulse kept him in 64 of 64 lanes in RED. bCombat's own hold at the same corner hit in 1 of 12.
- **Confirmed in the code** — While a hold runs, no task does, so nothing in the registry speaks for him. The pause of an engine `ATTACK` ends for good once its guard says no.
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
| Another enemy has him in view, a man or a vehicle, while he sits at the corner, goes there, comes out or goes back | His fire is his own within a quarter of a second. Whatever he is doing goes on ([how](#held-only-while-nobody-has-him-in-view)) | Hidden from one is not hidden |
| Knows of a vehicle and of nobody else | No corner, no turn | The routine is for riflemen |
| Suppressed above 0.25 while hidden, hold fire, fire locked by the mission, a friend in the line | No turn | |
| Less than 3 s of the hold left | No turn | A turn may not lengthen a hold |
| A new order, a lock, captive, a grenade, another machine | Given over where he is, everything returned | Orders before initiative |
| A better cover, a throw, an enemy he sees from his spot | That task takes him. After fire or a throw he is seated again if the hold still stands | One owner at a time |
| Fire while he is out that would have him run for cover | Back to his corner, if it covers him from that fire. Else he runs | His cover is a step away |
| The hold is up for review while he is out | The review waits for the turn to end, 8 s at most | |

**Ownership.** The cover hold stays the owner with its `STOP` and its `"move"` claim. Seating and each turn run as a registry task, `bcombat_fnc_task_corner`, at the priority of return fire after a hit: cover, throws and grenades take him out of it, the danger queue does not. Between turns no task runs. The seated state belongs to the hold and ends with it: releasing the `"move"` claim ends the routine.

| Command | When | Given back |
| --- | --- | --- |
| `setWeaponReloadingTime` | In every frame from the walk to the corner to the end of the hold, except while he is out to fire, as long as no enemy he can place has a line to him | Nothing to give back: a frame later he may fire |
| `playMoveNow`, `playMove`, `playActionNow` | The stride, its stop, the lean and its end | The rifle stop of his stance |
| `setVectorDir` | Turning at rest at a man's rate, small corrections in the stride | |
| `setUnitPosWeak "Middle"` | While seated, under bCombat's stance tag | `AUTO` at the end, if the tag is still the routine's |
| `setUnitCombatMode` | The pulse, seated and hidden or before and during a step, at most twice a second | In the same call |

**No feature of his is switched off,** so a lock found on him is always the mission's: it ends what it forbids, and it stays ([The mission's locks](#the-missions-locks)). The first build switched `FIREWEAPON` and `MOVE` off for a time, and a mission's lone lock given meanwhile went when it gave them back.

**Rejected.** The routine as a task that runs as long as he is seated: it would hide the hold from the sweep that ends it, and every reaction would have to preempt it. A rewrite of the held edge walk (`bcombat_fnc_task_peek`): its rules belong to the halt posture, and it stays for places without a corner. Holding `MOVE` off for the whole time: Arma then plans nothing for him, and the way out on release was seen in the lanes. Holding his fire by unit combat mode GREEN: a script cannot tell its own GREEN from a mission's, and an explicit `doFire` outranks it.

## Implementation and verification

| Step | Functions or files | Check and expected outcome |
| --- | --- | --- |
| The step | `lib/step.sqf`; `on_unit_local` | VR: arrives, refused under each lock, through a wall, through a man; ended by each lock and order, which stay |
| The recogniser | `lib/corner.sqf` | VR: the maintainer's three cases |
| The routine | `lib/corner.sqf`; one line each in `task_set`, `owner_release`, `cover_hold_begin`, `cover_dispatch`, the maintenance sweep, the `ATTACK` pause, one guard | VR: seat, turn, back; gives way; the pulse bounded; off equals master; hand-over between machines |
| Records | `lib/action.sqf` table | One act for each turn ("corner turn") and one for each seat ("corner seat"), one count for each refused offer, for each run that asked ("corner aim") and for each hold's end with the reason it brought no turn ("corner end") |
| Fights | `ab --base . --head . --head-setting bcombat_dev_body=true`, `bench_corner` from `claude/cover_scenes`, `tools/panel.py` | See below |

**It should come in if** hits a hold rise, hits taken a hold rise by less, and no hold lasts longer than its rules say. Read first how many holds were offered a corner, seated and turned. A nought in the fights with few seats says nothing about the routine. A nought with many seats says the routine is not worth its turns, and it is then revised at the step that fails.

**What decides it, written down before the runs.** A whole fight shows little of a feature that few holds get and that helps whoever uses it. So the soldiers offered a corner are compared with each other within the same fights: a coin decides whether the routine takes him or he goes on as without it ([arms](../research/probes/corner_routine/README.md)).

- The coin is tossed when he would go to the corner. (In the first run it was tossed when a corner was offered.) A first dozen fights is read for faults of the build alone, not for hits. It counts towards the 48 if nothing is changed after it.
- 48 fights, 24 against 24: `close_free`, `close_attack` and `broken_ground`, from both ends, four of each on both sides of `ab`, the dev feature on everywhere.
- Measured for 30 s from the toss: hits he deals, hits he takes, whether he is killed.
- It passes if hits dealt rise with a 95% interval above nought and hits taken rise by less. It fails if hits taken or men lost rise with an interval above nought and hits dealt do not. Else 48 more fights, once, and then it is reported as it stands.
- After that the coordinator's panel of whole fights looks for harm: `tools/panel.py run --base . --head . --head-setting bcombat_dev_body=true --pairs 10 --only fights60`, 20 pairs on broken ground and 20 in the village, all of them run. A loss counts if it was named beforehand and passes the [floors](../research/pair_symmetry.md) at 20 pairs: attackers' sustained stops up by more than 0.021 (village 0.018), attackers alive down by more than 0.083 (0.14), defenders alive down by more than 0.071 (0.099).

**The comparison of a blind hold.** Another line of work has a holder without a view weigh staying, looking and going back every few seconds, and lets a module add an option of its own (`bcombat_blind_offers`). The routine keeps its own trigger for now, shaped so that it can be handed over: `bcombat_fnc_corner_bid` says what going to the corner is worth, on the scale of that comparison and without a command or a claim, and `bcombat_fnc_corner_go` commits to it.

**To watch in play:** whether the walk to the spot and the way back look like a soldier's own, whether he comes out in the right place, and whether two men at one house get in each other's way.

## Results and handoff

### In fights, soldier against soldier

48 fights with the first build, whose runs to cover ended at the corner (run `ab1-70c4cd6b5c01`, code `8b822453` with the coin). Then the build below, whose soldiers go to the corner for a turn and stay where they are until then: 48 fights and, as the rule was not met yet, 48 more (runs `ab1-88f6832afc1d`, `ab1-8f6d4e91e394`, `ab1-bf1bd71942dc`, code `b90e1a63` with the coin). In the 30 s after the toss, per soldier:

| | Soldiers | Hits dealt | Hits taken | Killed | Fired |
| --- | --- | --- | --- | --- | --- |
| **First build**, all | 986 / 926 | 0.214 → 0.246 [−0.033, +0.100] | 0.519 → 0.651 [**+0.047, +0.219**] | 0.164 → 0.219 [**+0.018, +0.091**] | 0.51 → 0.59 |
| its runs moved to the corner | 732 / 654 | 0.193 → 0.222 [−0.049, +0.101] | 0.602 → 0.781 [**+0.066, +0.292**] | 0.193 → 0.266 [**+0.029, +0.120**] | |
| **This build**, first 48 fights | 357 / 361 | 0.297 → 0.418 [−0.001, +0.250] | 0.308 → 0.271 [−0.146, +0.064] | 0.076 → 0.066 [−0.046, +0.027] | 0.57 → 0.69 |
| **This build**, all 96 | 706 / 708 | 0.289 → 0.427 [**+0.049, +0.222**] | 0.296 → 0.250 [−0.115, +0.026] | 0.072 → 0.065 [−0.034, +0.019] | 0.55 → 0.70 |
| on broken ground | 221 / 233 | 0.262 → 0.498 | 0.231 → 0.262 | 0.041 → 0.064 | |
| close cover, attack | 226 / 238 | 0.168 → 0.433 | 0.336 → 0.210 | 0.088 → 0.042 | |
| close cover, no order | 259 / 237 | 0.417 → 0.350 | 0.317 → 0.278 | 0.085 → 0.089 | |

**The first build failed its rule, this one passes it:** half as many hits again, and no more taken. The gain is on broken ground and in the attack. Between squads that stand in cover without an order there is none.

**Where the first build failed.** The runs themselves were alike: 4.1 s, 0.26 to 0.29 hits on the way, 78% arrived. The loss came after the arrival, at the corner: 0.49 hits against 0.26, and 0.17 killed against 0.08. Half of those who arrived there were never seated, because no turn was permitted or worth it, and took 1.7 hits in 100 s against 0.6 in the middle of the face. The same build's turns from holds whose run had not been moved dealt 23 hits and took 3. So the turn was worth its price and the waiting at the corner was not. That is what changed: he goes there for the turn. What made the waiting dear is read [below](#why-the-aimed-run-lost).

**What happens now**, in 96 fights: holders found a corner beside them 2,886 times. The soldiers as built set off 733 times, were seated 654 times, began 609 turns and were out in 478, 263 of them with at least one round, the first 1.75 s after the word (half between 0.97 and 2.33). Per 100 s, seated and out he deals 3.4 hits and takes 0.6, between turns 1.4 and 0.3. Without the routine a soldier in the same hold deals 1.1 and takes 0.3. Both take four when they run on afterwards.

What keeps him from going, in counts: no turn worth it 2,908, not permitted 1,001 (his target is another man, mostly), has just fired 581, the corner no longer covers him from the man he fights 349, suppressed 336, in the view of another 264.

What spoils a turn, of 609: he was out and fired at nobody in time 199 (Arma did not look, or the enemy was in cover too), something in front kept a lean from moving him 60, incoming fire 26, a better cover 26.

### Whole fights, for harm

Panel `1713c27a` (`ab1-255f71960b18`, code `b90e1a63`, the dev feature off → on, 20 pairs a scene, 60 frames a second, 3.7 server hours).

| | Broken ground | Village | Counts as a loss from |
| --- | --- | --- | --- |
| Attackers' sustained stops | 0.405 → 0.394, −0.012 [−0.032, +0.008] | 0.381 → 0.404, **+0.023** [−0.003, +0.049] | +0.021, village +0.018 |
| Attackers alive | 0.84 → 0.81, −0.03 [−0.13, +0.06] | 0.67 → 0.60, −0.07 [−0.20, +0.07] | −0.083, village −0.14 |
| Defenders alive | 0.16 → 0.15, −0.01 [−0.08, +0.05] | 0.16 → 0.21, +0.04 [−0.05, +0.14] | −0.071, village −0.099 |
| Ground gained, m | 67 → 64 | 51 → 42 | (coarse, ±11 to 12) |

**One of the six named measures passes its limit:** the attackers in the village stood longer. It does not look like the routine's work. There 74 of the attackers' 366 holds had a corner, they lasted 14.8 s, the others beside them 13.5 s, and 11.4 s was the mean without the feature. If all that difference were the routine's, it would be some 12 s of standing in a fight of about 3,000 soldier-seconds, 0.4 points of the 2.3. The rule was written beforehand all the same, so the village was run once more, 20 pairs of the same build (`ab1-a17567b7c7c5`, 1.8 server hours), with this rule: **the loss stands if the 40 pairs together lie above +0.013,** the floor for that many.

The second run gave +0.001, both together +0.012 [−0.006, +0.030]. **The loss does not stand, by a narrow margin.** Over the 40 pairs attackers alive +0.02 [−0.08, +0.11], defenders alive −0.03 [−0.11, +0.04], ground gained −3 m [−13, +7]. A whole fight shows neither harm nor gain, which is what was expected of it: one hold in five gets a corner.

### At a corner he chose himself

`bench_corner`, 24 lanes a scene from three repeats, the dev feature off → on (run `ab1-ff5323e3c66c`, code `b90e1a63`). Less than about seven lanes is within the spread of one build.

| Scene | Lanes that hit | Hits a lane | Hits taken a lane | First round, s |
| --- | --- | --- | --- | --- |
| Corner of a house | 11 → **19** | 1.3 → 5.3 | 1.8 → 2.6 | 9.3 → 4.0 |
| End of a wall | 2 → **18** | 0.2 → 2.3 | 1.5 → 1.7 | 15.7 → 10.3 |
| House, in RED | 15 → **23** | 4.2 → 5.2 | 7.5 → 3.0 | 7.8 → 4.1 |
| A fence where he would come out | 9 → 9 | 0.8 → 1.0 | 2.3 → 2.8 | 8.5 → 12.2 |
| A low wall he fires over | 15 → 19 | 3.6 → 3.2 | 3.9 → 3.4 | 3.6 → 3.5 |

The last two are the scenes where nothing should change. One mission on the side with the feature failed the scene's own check (`corner_red` lane 0 began in the open), a fault of the fixture that comes up on either side.

### An engine fact on the lean

A kneeling lean carries the body 0.22 to 0.27 m aside. A solid face in front can keep it where it is, and only the head comes over. In a probe without bCombat this happened up to 1.4 to 1.6 m from the face and depended on the object and on how it slants: a concrete wall turned by 8 to 45 degrees, a stone wall by 30 and more, a container or an H-barrier almost never, though both did it in fights at 1.2 to 1.5 m. No rule was found that predicts it, so the routine asks for 1.2 m of room, sees after the lean whether his feet moved, and takes steps from then on.

### The mission's locks

A feature is one flag: a script that switches it off cannot see that a mission wanted it off as well. The build that fought the 96 fights switched `FIREWEAPON` off while he hid and `MOVE` while he stepped. Now neither is touched.

**His fire** is held by `setWeaponReloadingTime`: in every frame his weapon is put back to the moment right after a shot, 0.15 s from the next one. Six ways in the open against a man in full view, 4.5 s each ([probe](../research/probes/corner_routine/test_probe_hold_fire.sqf)):

| Way | Rounds while held, a man | First round after the release, s |
| --- | --- | --- |
| Nothing | 9.6 | 0.2 |
| `disableAI "FIREWEAPON"` | 0.3 | 0.2 |
| The shot timer, all the time between two shots | 0.1 | 0.2; a heavy rifle or one with a bolt 0.5 to 2.1 |
| **The shot timer, 0.15 s of it** | 0 | 0.2; those rifles 0.3 to 0.5 |
| Unit combat mode GREEN | 0.7 | 0.2 |
| Unit combat mode BLUE | 9.3, it does not stop a man under a `doTarget` | 0.2 |

**It leaks.** Looked at longer ([probe](../research/probes/corner_routine/test_probe_hold_leak.sqf), 40 to 100 m, 24 to 40 s held a man), 9 of 64 men fired while held, some of them as fast as if they were not. That is about one round in thirty of what all would have fired. A longer time than one shot's is cut to that, and setting it from a second place in the frame, every other frame or anew after a leak changes nothing. A soldier hidden from his enemy mostly has nothing to fire at, so fights show less of it (0.32 rounds a man to 0.03, [below](#the-missions-locks)). A burst already begun can end first, as under the lock. It holds at 10 frames a second as well. He goes on aiming and changes magazines meanwhile in the same 3.2 to 3.7 s. Its state lasts one frame, so there is nothing for a mission to lose and nothing to restore. Not looked at: whether a player beside him sees the bolt of his weapon stand back. When it is held, and when not, is [the next section](#held-only-while-nobody-has-him-in-view).

**A stride with `MOVE` on** often plays without moving him. In fights 124 of 337 steps had gone nowhere 0.7 s after the stride showed, some for ten seconds and more, and one turn in three ended as "never out". VR lanes had not shown it, where 96 of 96 arrived: it takes a man whom Arma has walked to his place. A coin for every step, in 120 fights ([stride.sqf](../research/probes/corner_routine/stride.sqf), runs `ab1-4d0e09d59912`, `ab1-00b2c2530b48`, `ab1-cb87cf7bed49`, `ab1-c43c49cdf2d8`, `ab1-37a3b685cf60`, `ab1-899721229b52`):

| Way | Steps | Not moved after 0.7 s | Over 4 s |
| --- | --- | --- | --- |
| `disableAI "MOVE"` | 573 | 0% | 0% |
| The stride alone | 389 | 37% | 34% |
| `PATH`, or `TARGET` and `AUTOTARGET` off; the pulse; `forceSpeed`; `limitSpeed`; `setVelocity`; a `moveTo` to where he stands | 44 to 118 each | 29 to 46%, a `moveTo` to his own place 7% | 28 to 50% |
| One `moveTo` to the mark | 133 | 3% | 13% |
| `setDestination` to the mark in every frame, replanning asked for | 273 | 16% | 10% |
| **The same without replanning, until the stop** | 352 | 2% | 0% |

The last one is built. Seconds for a step, median and worst tenth: 1.64 and 2.3, with `MOVE` off 1.65 and 2.2. He stands as near the mark (0.04 m, nine in ten within 0.09). So Arma pins a man at rest unless a path is alive, and a path to where the stride takes him anyway is enough. Arma would walk the rest of a step that is broken off, even under his `STOP` (16 of 20). So the step ends with the destination that Arma's own `doStop` leaves (`DoNotPlan` at his place): 0 of 20.

An `ATTACK` of Arma over the `STOP` in RED stops a stride too: begun under it, 16 of 32 steps ended up to 1.15 m short after 4 to 9 s. With the pulse in the same frame before the step 100 of 100 arrived. An `ATTACK` that came in the middle of a stride kept 2 of 37 from arriving, so the pulse goes on during the step.

**What a mission can do in the second of a step, and what happens then:**

| The mission gives | He |
| --- | --- |
| A lock of `PATH`, `MOVE`, `ANIM` or everything; captive; garrisoned; `forceSpeed 0`; a vehicle; remote control | Stops where he is, less than a metre on. The routine is over. The lock stays |
| An order to move, or a `moveTo` | The same, and he carries it out. A `moveTo` leaves his `STOP` as it is. It is read from `expectedDestination`, which the step's own path does not touch |
| A lock of `FIREWEAPON`, or hold fire | Ends the step, comes out no more, fires no round, stays behind his corner for the rest of the hold. The lock stays |
| A stance | Stops and takes it. No further turn |
| Another place (`setPos`), `attachTo`, an animation (`switchMove`, `playMove`) | The step ends in that frame, and the animation plays on |
| Locks of targeting, cover, suppression | Goes on with the step. No further turn |
| `doStop`, `doWatch`, `setDir` | **Not seen.** His own `STOP` reads the same, as in every cover hold of the mod, and at the end of the hold he returns to his squad. The step turns him back to where he was to face |
| `setDestination` | **Not seen,** no command reads it back. The path to the mark replaces it for the rest of the second, and at the end he stays. A script that steers a man this way does it in every frame and has him back in the next one. Under a `STOP` nobody was found to use it |

The direct hop still switches `MOVE`, `TARGET` and `AUTOTARGET` off while it runs, with the [known limit](../command_ownership.md). It was not touched here.

**What holding his fire is worth.** A coin when he sets off for the corner: fire held while hidden, or not ([hush.sqf](../research/probes/corner_routine/hush.sqf), 48 fights, run `ab1-679048937760`). The rule, written before: it goes off by default if hits dealt less hits taken are worse with it, the whole interval below nought.

| For each man in the 30 s after | Fire not held (349) | Held (353) | Difference, 95% |
| --- | --- | --- | --- |
| Rounds fired while hidden, into his own cover for the most part | 0.32 | 0.03 | |
| Hits dealt | 0.28 | 0.32 | −0.08 to +0.16 |
| Hits taken | 0.30 | 0.24 | −0.18 to +0.04 |
| Killed | 0.08 | 0.05 | −0.07 to 0 |
| Dealt less taken | −0.02 | +0.08 | −0.07 to +0.26 |

It stays on. What it saves for certain is 0.3 rounds a man. That it saves him hits is likely and not shown. Without it the routine would do. Both arms had the strides that did not move him, so the figures for hits are lower than the routine's own.

### Held only while nobody has him in view

Up to `96cd3c20` a hidden man's fire was held by the state of the routine, and whether another enemy had him in view was asked once a second in one state only, sitting at the corner. On the walk there, on the way out and on the way back nobody asked, and in no state did a vehicle count, nor a man nearer than 10 m. **Such an enemy could shoot at a man who was not let fire back,** for as long as his hold lasted.

Now there is one place that holds his fire (`bcombat_fnc_corner_guard`), in every state that would have it held, and it asks five times a second whether an enemy he knows of and can place has a line to him where he is. Men count at any distance, and so do vehicles; a vehicle does not hide him from itself. If one has, his fire is his own until the line is gone. Nothing else happens: the routine goes on, the stride plays out, and he takes no turn against a vehicle. The enemy he comes out for does not count on the way out and back, for 2 s at most.

`test_corner_guard`, seconds from the second enemy's coming until his fire was his own, on the former build and on this one:

| He is | The second enemy | `96cd3c20` | Now |
| --- | --- | --- | --- |
| On the way back | A man 11 m off | 2.9 | 0.14 to 0.17 |
| On the walk to the corner | The same | 1.5 to 1.7 | 0.13 to 0.17 |
| On the way out | The same | 0.5 to 0.7 | 0.13 to 0.23 |
| Hidden at the corner | The same | 0.7 to 0.8 | 0.23 |
| On the walk there or back | A man 9 m off | 4.6 to 6, or not in 12 s | 0.13 to 0.17 |
| Hidden at the corner | A man 6 m off | 3.5 to 4.4, or not in 12 s | 0.03 to 0.17 |
| The same, and on the way back | An armed car 7 m off | 2.6 to 3.9 | 0.03 to 0.20 |
| Hidden at the corner | A tank 7 m off | 2.9 to 4.5 | 0.20 to 0.23 |

**What it costs and how often it matters,** in 12 fights of 24 against 24 with both dev features on ([guard.sqf](../research/probes/corner_routine/guard.sqf), run `ab1-d9757a0b9bf5`): one look takes 0.71 ms by the mean and 3.0 at most. All 48 men together asked for 8.4 a second and 5.9 ms of it, 37 looks and 28 ms a second in the worst ten seconds, with ten men held at once.

**His own fire does not disturb the stride.** A coin for every step in those fights: his fire given back as built, or held whoever saw him.

| Step | All | In view of another | Of those with his fire back arrived | Held all the same arrived | Not in view arrived |
| --- | --- | --- | --- | --- | --- |
| Walk to the corner | 270 | 42, 16% | 16 of 17 | 25 of 25 | 218 of 228 |
| Way out | 158 | 91, 58% | 46 of 47 | 44 of 44 | 62 of 67 |
| Way back | 279 | 111, 40% | 50 of 53 | 56 of 58 | 141 of 168, and 22 stood there already |

They take as long (1.90, 1.56 and 1.58 s against 1.76, 1.56 and 1.58) and end as near the mark (0.04 m). Of the five that did not arrive two men had fallen, two ran for a better cover and one turned back. He seldom fires on the way: in 4 of the 117 steps in view with his fire back, in 9 of the 127 without, from a burst that ends and from [the leak](#the-missions-locks). So on the ways the change gives leave more than it brings rounds. No comparison of hits was run: nothing else about a hidden man changes.

One thing beyond his fire does change. Whether going to a corner would bring him into another's view is the same question, so a vehicle that would see him there, or a man within 10 m, now keeps him where he is. Between infantry it does not show: 5.0 refusals a fight for it, 4.8 before.

### With a launcher

The routine is for riflemen, and nothing in it is made for a launcher. Lanes for what happens ([probe](../research/probes/corner_routine/test_probe_launcher.sqf), no fight): a soldier sits hidden at the corner of a house from a rifleman 40 m off. An armoured car (Marid) or an armed offroad with a crew that does nothing comes into view on his open side, 80 m off, and he knows of it. Two kinds of launcher (NLAW, Titan) and a rifleman without one, on both sides of the house. His fire was his own 0.03 to 0.23 s after the vehicle came, in all lanes.

| Soldier, vehicle | Without the routine; he never sees the rifleman | With it, nobody given him as target just then | With it, the rifleman of his turns is his target | Without it, the rifleman in view all the time |
| --- | --- | --- | --- | --- |
| Launcher, armoured car: in hand | 16 of 16, 0.5 s | 14 of 14, 0.3 s | 12 of 18, 4.3 s (2.9 to 8.5) | 0 of 16 |
| launched | 6.8 s | 6.6 s | 11.2 s (9.2 to 15.4) | |
| Launcher, offroad: in hand | 16 of 16, 0.5 s | 14 of 14, 0.3 s | 8 of 18, 4.2 s (3.1 to 5.1) | 0 of 16 |
| launched | 6.9 s | 6.6 s | 10.9 s (9.5 to 12.1) | |
| Rifle only, offroad: first round at it | 8 of 8, 2.3 s | 8 of 9, 1.3 s | 3 of 7, 9.1 s | 0 of 8 |
| Rifle only, armoured car | None | None | None | None |

- **The timer on his rifle does not keep the launcher from his hands.** What does is Arma's choice of target. A man who fights a rifleman does not turn to the vehicle at once, and with the rifleman before him all the time he did not in 42 s. The routine gives him a rifleman to fight, whom he would not have seen behind his corner. The others went on taking turns at the rifleman for the 50 s they were watched.
- **The routine gives way when he takes the launcher:** it ends ("weapon"), or bCombat's return fire has him already and it waits without a claim on his fire and asks for no turn. The timer lay on the launcher for one frame at most.
- **A timer on the launcher holds the launch and does not stick.** Set on purpose in every frame for ten seconds, bCombat off: none of 12 launched meanwhile, all 12 did 3.2 to 3.4 s after it was left alone, three times each, and those not held 6.0 s after they had it in hand. One second after the end the timer reads 0.
- **The launcher put into his hands by script** in each state: hidden or on the way out the routine is over in the next frame and he launches after 6.7 to 8.4 s, one after 10.6. On the walk to the corner the step ends, nothing is held, 6.5 to 9.8 s. On the way back Arma, whose target is the rifleman, takes the rifle again within a second, and 5 of 6 did not launch.

### Why the aimed run lost

The [first build](#in-fights-soldier-against-soldier) ended the run to cover at the corner, and those who waited there took 1.7 hits in 100 s against 0.6 for cover as chosen. Two causes are possible. He may not stand where the spot is, and so be open to the man he hides from. Or he stands there, and others see him. Read from the same 48 fights (`ab1-70c4cd6b5c01`): 1,083 runs that arrived and held, 570 to the cover as chosen and 513 to the corner ([reader](../research/probes/corner_routine/aimed.py)).

**What the logs hold and what they do not.** They name the man who fired every hit. The enemy the cover was chosen against is taken to be the last one who had fired at him when the run was asked for; there is one for 1,056 runs, in 976 of them from the same tenth of a second. Lines were not logged, and the observer's count of enemies who see a man (`[BTF_ACTEFF]`) is of no use here, because it counts his own side. The boxes of the logged objects would not do for them, so the recorded places were put back on the same ground and the engine asked, without a fight ([replay](../research/probes/corner_routine/test_probe_aimed.sqf), one server, 69 s). Places are known once a second to 0.1 m, and the shooter has a line in the replay for 172 of 208 hits.

**Which place of the enemy.** For who could hit him, the true one. For whether the cover hides him from the man it was chosen against, both: the true place, and where he believed him, which is known for 69 runs only. There the two differ by 0.6 m and 0.2° in the median, three in four by less than 4 m and 1.2°, and one in ten by 47 m and 17° or more. The edge moves by 2 cm a degree at his depth behind the face, so the result is the same but for that tail: open to him 5.6% of the aimed men by the true place, 1 of 40 by the believed one.

**1. He stands where the spot is.** The spot lies 0.30 to 0.35 m inside the edge of the hidden ground and 1.3 m behind the face, not 1.3 m inside the edge. So it is open to whoever stands some 15° further round.

| At the hold, and 3 s later | Cover as chosen | Aimed at the corner |
| --- | --- | --- |
| Metres from the corner's spot, median and middle half | 0.94 (0.61 to 1.35) | 0.29 (0.15 to 0.63) |
| Metres inside the edge of what hides him from the chosen enemy, median | 1.00 | 0.35 |
| Past the edge | 6%, 11% | 10%, 16% |
| Open to the chosen enemy: he sees his knee, middle or chest | 2.0%, 3.2% | 5.6%, 7.8% |
| Only a shoulder open to him | 1.4%, 1.7% | 9.1%, 8.2% |
| Living enemies with a line to his middle, a man | 0.32, 0.39 | 0.82, 0.85 |
| None has one | 86% | 70% |

The place makes that last difference, not the men who were sent there: of the men in cover as chosen who had a corner beside them, 0.32 enemies see each where he stands, and 0.81 would at the corner.

**2. and 3. Two thirds of the loss are hits by others on men well hidden from the chosen one.** Hits a run in the 8 s after the hold, 95% intervals by whole fights:

| How he stood to the chosen enemy, and who hit him | Hits | Cover as chosen → aimed | Difference |
| --- | --- | --- | --- |
| Open to him, hit by him | 1 → 9 | 0.002 → 0.018 | +0.016 [+0.002, +0.033] |
| Open to him, hit by another | 1 → 4 | 0.002 → 0.008 | +0.006 [−0.003, +0.017] |
| Hidden from him, hit by him later | 4 → 12 | 0.007 → 0.023 | +0.016 [+0.001, +0.033] |
| **Hidden from him, hit by another** | 25 → 63 | 0.044 → 0.123 | **+0.079 [+0.033, +0.133]** |
| The chosen one not known | 2 → 5 | 0.004 → 0.010 | +0.006 [−0.002, +0.015] |
| All | 33 → 93 | 0.058 → 0.181 | +0.123 [+0.070, +0.181] |

In 100 s until he is seated, the measure above, 0.58 → 1.67 (69 hits in 11,900 s, 83 in 5,000 s): open to the chosen enemy +0.25, hidden and hit by him +0.19, hidden and hit by another +0.57 [+0.17, +1.05], not known +0.08.

**The aimed men within 0.3 m of the spot lose as much as all:** 218 men, 0.197 against 0.058, +0.139 [+0.068, +0.222], none of them hit while open to the chosen one. Of the 63 hits by another on hidden men, that other had a line to him at the hold already in 40. In the 15 s before the run was asked for he had been a target of the man himself, or had fired at him, in 6 cases, and of somebody in his squad in 21. In 10 both held, his squad's knowledge and the line. These are lower bounds: knowledge itself is not logged.

**4. By the way he came.** The direct run brought nearly all of them.

| | Runs | Hits in 8 s | Difference | Past the edge | Open to the chosen enemy |
| --- | --- | --- | --- | --- | --- |
| Direct run | 529 / 477 | 0.060 → 0.178 | +0.118 [+0.065, +0.177] | 4.5% → 8.9% | 1.4% → 4.3% |
| Walk | 41 / 36 | 0.024 → 0.222 (1 → 8 hits) | +0.198 [+0.016, +0.406] | 22% → 32% | 10% → 24% |

A walk does stop short of the corner: 0.95 m from the spot in the median, a third past the edge. But 36 of 513 aimed runs were walks, so it explains 8 of the 93 hits at most.

**What follows.** The place lost, not the stop. The same run with arrivals repaired can win back about a fifth of the difference, the part of the men who stood open to the chosen enemy, so little is to be expected from it. A price for every known enemy who sees the place would go to the larger part, with one limit: for certain his squad had met only a third of those who then hit him.

### What it costs the machine

One look for a corner takes 3.4 ms by the mean and up to 10 in one of twenty, in fights on a host shared with other runs (0.6 to 2.4 ms in the test). One soldier a frame looks, four times a hold at most, five seconds apart.

### What it lacks to be offered to a blind holder

The trace of blind soldiers (`docs/plans/cover_to_cover.md` on `claude/cover_to_cover`) found that a step of up to 3 m to the side would show them an enemy in 47% of looks in dense cover, 79% in the open scene and 23% in a village, and that another cover seldom would. That is this routine's ground. Nothing of that branch is used here yet. Two of its answers this one had come to by itself: he stays in the middle of the face until a turn is worth it, and a corner is asked about the other enemies he can place.

Four things were missing. [Corners against the other enemies he knows of](corner_known_enemies.md) has since closed them, on a branch of its own:

1. **It looks for a corner against one enemy only,** the one he fights. In 8 fights (run `ab1-484139dbea66`, [others.sqf](../research/probes/corner_routine/others.sqf)) 841 looks found none, and 243 of them, 29%, would have found one against one of the four others he could place, hidden from the first as well in all but 4. With them 433 looks in place of 190 end in an offer. **This is the largest thing to be had.**
2. **He may not look at those others.** In 213 of the 243 the rule for every look from a hold (`bcombat_fnc_may_raise_in_cover`) says no, because Arma has given him another man to attack or hold against. The blind hold's branch has the answer: a man without a view may look at another (`bcombat_fnc_may_look_at` with its last argument).
3. **Whom he came for is forgotten once he is seated.** The turn is then weighed against the enemy he fights at that moment.
4. **Two triggers.** With `bcombat_blind_offers` the "watch" state has to leave the going to that comparison: `bcombat_fnc_corner_bid` takes the enemy, his place and the age of the squad's sighting from the caller, and `bcombat_fnc_corner_go` commits.

### Checked

- `hemtt check` and build without a warning, `self-test` passing.
- The suite with a Headless Client: code `b33ad8a2`, 111 of 111 in the second run. In the first `test_halt_player_squad` and `test_voluntary_positioning` failed. Neither touches this code with the dev feature off, and alone both passed three times of three.
- `test_step`, `test_corner_find`, `test_corner`, `test_corner_moment`, `test_hc_corner` are new. A mission's locks, orders, `moveTo`, stance, animation and move in the middle of a step are in `test_step` T2 to T4 and `test_corner` C3 and C6.
- The hold of his fire that asks who sees him: `hemtt check` and build clean, self-test passing, the corner tests ten times of ten on a warm server, `test_corner_guard` new among them. The suite with a Headless Client: 114 of 115, no script error, `test_hc_locality` passed. `test_c3_hop_guards` failed at its case of an engine attack; alone it passed five times of six. It has failed now and then before and touches nothing of this.
- The mission to watch runs on a server with "bCombat's corner routine" as the one who fights.

### Open

- **Nobody has watched it.** The questions are under [to watch in play](#proposed-change). One more: whether the bolt of a held weapon is seen to stand back.
- One turn in three finds nobody to fire at. Part of it is Arma's rule of looking again only after a while beyond 50 m, part an enemy in cover himself.
- What makes a lean go nowhere in front of some objects.
- Between squads that stand in dense cover without an order it won nothing: 0.42 hits dealt without and 0.35 with it [−0.23, +0.09], and as many taken. With the [corners for other enemies](corner_known_enemies.md) it is 0.35 and 0.48 [−0.05, +0.30].

## Next action

The coordinator reviews the branch and the maintainer watches it. What came next is built on it: [corners against the other enemies he knows of](corner_known_enemies.md), offered through the blind hold's comparison.
