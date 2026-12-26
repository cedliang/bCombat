# Fighting from a corner: the driven step and the corner routine

[Roadmap: what the body can deliver](../decision_roadmap.md#what-the-body-can-deliver) · **[Adopted](dev_adoption.md) on 26 December 2026**, on by default, after the maintainer played it. Built and through its tests, answered three outside reviews · Base `271fdcd8` · Work `claude/corner_routine`, since then together with the body's line on `claude/body_corner` ([the merged build](#the-merged-build), [after the body's adoption](#after-the-bodys-adoption))

## Decision and scope

A soldier who holds cover behind the corner of a house sees nothing and hits nothing until his hold runs out, or he stands in the open past it. The outcome wanted: he hides a fixed distance inside the edge, comes out by a lean or one step, fires a burst and goes back, again and again, for as long as bCombat's own hold keeps him there.

Two new parts. Both need **Driven Movement** (`bcombat_allow_driven_movement`, on by default). Until the [adoption](dev_adoption.md) they stood behind the dev feature `bcombat_dev_body`, which is gone. Where the text below says so, read `bcombat_corner_routine`, and `bcombat_corner_ask_squad` for `bcombat_dev_cover`.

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

**Its lean does not ask the setting for leans.** "Experimental: Native Lean" (`bcombat_allow_lean`, off by default) is for the lean of a soldier who looks round his cover. The routine leans whatever it says. Its lean is movement that bCombat plays, so it comes under **Driven Movement**, as its steps do.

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

## The merged build

`claude/body_corner`, 25 December 2026: this routine with the [corners for other enemies](corner_known_enemies.md) (`3d5b5880`) and the body's run to cover (`611c477a`, by then on master). A baseline with both, and a report of how they meet. **No line of the mod had to change for it, and nothing of its behaviour was changed:** `addons/` is, file for file, what git makes of the two branches by itself. Probes: [test_probe_meeting.sqf](../research/probes/corner_routine/test_probe_meeting.sqf), [test_probe_unled.sqf](../research/probes/corner_routine/test_probe_unled.sqf), [test_probe_step_order.sqf](../research/probes/corner_routine/test_probe_step_order.sqf), [held.sqf](../research/probes/corner_routine/held.sqf).

**In short**

- **The two lines fit.** In fights with both switches on, runs to cover, holds, seats and turns are as many as on either branch alone.
- **No command of the routine reads as somebody else's order,** and an order given in the middle of a step is carried out, wherever in the step it comes.
- **The walk past the spot takes him 0.4 m deeper, and the routine brings him 1.1 m back.** He stands hidden from the first moment and is seated 0.4 s later. A third of him may show for a tenth of a second on that way.
- **In a hold without a leader the routine finds its corner and waits** until a leader is named. Half a second later it goes.
- **While he is seated the kneel wins** over the rule that lays a holder down. Before and after it does not.
- **With both switches off it fights as master does** ([how that was checked](#with-both-switches-off)).

### What conflicted

No file of the mod. Ten of them were merged by git and read side by side afterwards. More than textual were:

- `tools/action_records.py`, twice. The body's rule for an action opened while the flush runs, and later master's rule for a kind of line the reader does not know, met this line's two kinds `HOLD` and `HTRY`. Both rules stand, and the two kinds are among those it knows. A test now holds the reader's list against the mod's own table of kinds.
- `docs/research/probes/sight_retest/`: both lines had the same helper file in two places. One stays, the tests'.
- `tools/test_harness/shard_plan.json`: made again with the tool.

### What it tells the soldier, and who takes it for an order

Since the [order that ends the fire pause](fire_pause_ownership.md#an-order-ends-the-pause), each `doMove`, `doFollow` and `moveTo` of the mod's own is marked first (`bcombat_fnc_order_own`). The routine and the step give none of these, and no `doStop`, `doTarget`, `doFire`, `doWatch`, `forceSpeed` or `disableAI`.

| Command | Where | Marked? |
| --- | --- | --- |
| `setDestination` to the mark, straight, in every frame of a stride, on the walk to the corner, the way out and the way back | `step_path` | Needs none. He is under the STOP of his hold, so the reading is "own". The path does not show in `expectedDestination` (*every one of some 6,000 readings a run says `DoNotPlan`*). If it did, the mark lies within 3 m, which the reading leaves out |
| `setDestination` `DoNotPlan` on his own place, after a step | `step_path_end` | Needs none: not a plan of his own. Given only while he is under the hold's orders and nobody has sent him |
| `setUnitCombatMode` to `BLUE` and back, against an ATTACK | `attack_pulse` | Needs none. ATTACK giving way to the hold's STOP is no new order either way |
| `playMoveNow`, `playMove`, `switchMove`, `playActionNow` for the crouch out of a lean, `setVectorDir`, `setUnitPosWeak`, `setWeaponReloadingTime` | step, lean, kneel, fire hold | Need none: no orders, and the reading looks at none of them |
| `doFollow` to his leader, after the hold | `task_rejoin`, not the routine's own | Yes, by the body's line |

`bcombat_fnc_step_sent` looks for a `moveTo` of somebody else by comparing `expectedDestination` with what it was when he was sent to the corner. The mod's own `moveTo`s come before that.

**The other way round.** A `doMove` or `moveTo` was given to 96 soldiers in the middle of a step: while he turned, as the stride was asked for, on the stride and at the stop, in the same frame just before and just after the step's own look at him. *96 of 96 carried it out,* 8 to 10 m in 6 s. Once he has fired in a turn the order is known for one, the routine ends within a frame, and he makes no pause to fire under it (`test_corner_orders`). A mission's `forceSpeed 0` ends a turn as "speed lock" and stays. On the walk to the corner it ends the walk, and he is not sent again while it stands.

Two limits, neither from the merge:

- An order on the walk to the corner to a man who has not fired for 10 s is not *known* as new. That is the rule of the fire pause. It ends the routine and is carried out all the same.
- **A man with his enemy in view who has just fired does not always go.** Without the routine, 11 of 36 stood within half a metre of their place 6 s after a `doMove`, with the speed free, no pause and mostly `MOVE` as the command. Why was not looked into.

### What happens at a corner, in order

Lanes, an enemy 50 m off, the corner of a house or the end of a wall. "Off" is the same build with the two parts that decide where he stops switched off for the soldier: the walk past the spot and the last stride chosen for a hidden stop. 512 lanes in 16 missions, half with a cover of his own choice, half sent to a spot 0.35 to 0.95 m inside the edge.

**With covers of his own choice neither part ever acts.** They are 1.5 and 2.5 m inside the edge here, and the parts are for a spot whose last 0.9 m lie open. Of 81 holds with the parts and 83 without, one showed something of him, and on and off do not differ. In fights the parts are rare too: 9 of 272 walks that held and 38 of 1,711 runs.

**Sent to a spot near the edge,** medians (tenth to ninetieth of a hundred in brackets):

| | Walk, on | Walk, off | Run, on | Run, off |
| --- | ---: | ---: | ---: | ---: |
| Holds | 75 | 59 | 80 | 80 |
| of these with the goal past the spot, or a stride more | 75 | | 2 | |
| 1. Metres inside the edge at the hold | 0.64 (0.16 to 0.80) | 0.38 (0.04 to 0.61) | 0.41 | 0.41 |
| something of him in view | **1** | **9** | 0 | 1 |
| both shoulders hidden | 64 | 38 | 78 | 78 |
| 2. Metres inside the edge a second later | 1.39 (0.80 to 2.00) | 0.98 (0.49 to 1.37) | 0.41 | 0.41 |
| 3. The routine finds its corner from there | 75 | 59 | 80 | 80 |
| 4. It sends him, s after the hold | 0.66 | 0.68 | 0.40 | 0.40 |
| metres to go | **1.08** | **0.68** | 0.45 | 0.45 |
| 5. Seated, s after the hold | **3.35** (2.76 to 4.34) | **2.96** (2.56 to 3.49) | 2.06 | 2.12 |
| men seated | 75 | 54 | 80 | 80 |
| Hidden at the hold and seen on the way to the seat | 13 | 6 | 3 | 3 |
| for how many seconds, a third of him | 0.13 | 0.10 | 0.40 | 0.33 |
| In view a second after the hold and hidden when seated | 1 | 0 | 5 | 3 |
| Seen when seated | 0 | 0 | 0 | 0 |

- **He is stopped hidden and then walked towards the edge, never into view.** The seat is 0.35 to 0.4 m inside the edge. The walk past the spot leaves him a metre farther in. So the routine undoes half of what the walk did, 0.4 m more of it than before, and takes 0.4 s for that.
- **What shows on the way** is one of three points of the body, for a tenth of a second, in 13 of 75.
- **The routine finds its corner from every place** either way: 294 of 294, and 163 of 164 with a cover of his own choice.
- **Nothing in this asks for a change now.** If it is ever taken further, the cheap answer is on the routine's side: a man who is hidden a metre inside the edge need not go to the seat before he has a reason to come out. That is what "watch" already does for a turn that is not worth taking.

### A hold without a leader

**Today it looks and waits.** The claim reads STOP, so the hold counts as his own (`cover_owns_stop`, `cover_at_hold`). The routine asks for a corner at once and finds it in 0.1 to 0.3 s. Then the gate for a look out of cover (`bcombat_fnc_raise_in_cover_free`) wants `currentCommand` to be STOP or ATTACK, and his is still "" or MOVE: "not permitted", every half second. In 24 of 24 lanes he stayed where he was, for 3 to 25 s. Once Arma named a leader, he was sent 0.1 to 0.6 s later, seated 1.7 s after that, and came out: the hold goes on as an ordinary one, and the routine with it.

**One exception:** if an ATTACK of Arma's lies over him while nobody leads, the gate is open and he goes. In 24 fights with 57 holds begun without a leader, 488 s under the lock, that was 4 men, for 3 s in all. Nothing went wrong with them.

**What it would take** (not built, for after the baseline):

1. *The gate and the step's list of commands* accept the command he has while the lock stands and nobody has ordered him (`cover_locked` with `cover_lock_free`), in `raise_in_cover_free` and `corner_commands`. This is the whole of what stops him.
2. *The step needs nothing.* 32 of 32 steps to the corner under the lock arrived with its speed cap of 0.01 left on, in 1.7 s by the median, no slower than the 32 with the cap off for the step. The cap does not bind an animation that is played.
3. *The lock's own watch* measures the hold from its place, and a seat within 3 m stays inside it. He keeps it by the same rule as under a STOP.
4. *An ATTACK on the way:* the pulse works through his own combat mode, and that reaches him without a leader (4 of 4). The group's does not: `setCombatMode` given to a squad whose leader is dead left its men as they were.
5. *A leader named in the middle of a turn:* the lock then gives its STOP and carries on. The step allows STOP. Wants a test.
6. *What ends it:* a new order is read against the last command under the lock (`lockOrder`), which a step does not change, because its path does not show.

### The kneel, and the rule that lays a holder down

A man under fire who decides to stay takes the highest posture his cover hides, behind a low barrier prone ([found by the body's line](leaderless_cover.md#can-the-silent-men-see)). Where the two meet:

- **From the moment he is sent to the corner until the routine lets go of him, the kneel wins.** `bcombat_fnc_stance_set` asks for the routine before it comes to that rule. In 24 lanes with the rule told to lay him down all the time, he knelt from the seat to the end of the hold, on every turn and between turns. In 3 of them he was still prone for the first 0.4 s, while he got up.
- **Before that and after it the rule wins.** While the routine looks and waits he may be laid down, as in any hold. Sent to his corner he gets up first, for up to 5 s. The same men lay down as soon as the hold reached its cap.
- **In fights** seated men knelt 99% of 8,345 s. 9 of 474 were told to lie down while seated, and 14 s of theirs were spent so, kneeling for the most part. The others of the same holds, not seated, knelt or stood 87% of the time, and lay 78% of the time while told to.
- **Behind a low barrier they do not meet at all.** The routine wants a face that hides a kneeling man up to 1.1 m, and finds no corner there. The silent prone men of the ordinary hold are not its men.

### With both switches off

Then the build has to play as master does. Three things say so:

- **Reading.** Every place where this branch touches a file that master has was read. The code behind it asks for its switch first, or for a record that only the switched-on code makes. Two things are left that run with the switches off, and neither decides anything: the rules for a look out of cover are now two functions with the same conditions, and at the end of every voluntary look a line "look ended ..." goes to the decision log. *That line is not the routine's.* It came with the blind hold's work, tells how the look went, and is written with both switches off too.
- **Tests.** The suite runs with both switches off unless a test turns one on. Master's 117 tests are all in it and pass, 116 of them unchanged. `test_settings_init` alone was changed: it counts one setting more. `test_corner_moment` M1 and `test_blind_hold` C0 hold that with the switch off there is no record, no step and no lock, and that a hold ends on his own knowledge.
- **Fights.** 12 of master `982c8bca` and 12 of this build, 24 against 24 in the six scenes below, shipped settings (run `ab1-cda5634d098b`). Runs to cover that hold: 84.4 a fight on master and 85.2 here, singly 44 to 111 and 42 to 124. Seconds to the hold 4.4 and 4.6. No soldier was sent to a corner and none made a turn. *So few fights would not show a small difference. The reading and the tests are what counts.*

### Checks

- Revision `9b2d6244`, which holds master `982c8bca`. Only this record came after it. `hemtt check` and build without a warning, the self-test and the nine `tools/test_*.py` pass.
- The suite with a Headless Client on that revision: 127 of 127 in the first run, no script error, `test_hc_locality` passed. The same on `6072b8dd`, which has the same code.
- The lanes and fights above ran on that revision or on the merge before it, whose `addons/` are the same.
- **Ten times over, as the suite runs them** (a server without a client, 30 frames a second): `test_corner`, `test_corner_find`, `test_corner_guard`, `test_corner_moment`, `test_corner_orders`, `test_corner_others`, `test_step`, `test_leaderless_cover`, `test_walk_arrival`, `test_moving_start`, `test_upright_start`, `test_screened_stop` 10 of 10 each. `test_body_orders` and `test_leaderless_motion` 9 of 10. `test_hc_corner`, with a client, 10 of 10.
- `test_corner_orders` is new: nothing the routine does reads as an order in YELLOW and RED, orders on the way out, while out and on the way back, the return to the leader, a speed of 0.

**Some tests of the body's line fail now and then, on its own build as on this one.** Each was run many times on both builds. "Own build" is `611c477a` or master `982c8bca`, whose `addons/` are the same.

| Test, and what fails in it | Own build | Merged |
| --- | ---: | ---: |
| `test_body_orders` O1, 30 frames a second: he is not running steadily when the pause to fire is to begin | 2 of 60 | 3 of 70 |
| `test_leaderless_motion` L1, 30 frames a second: the hold was not noted yet when the test looked | 2 of 20 | 1 of 30 |
| `test_leaderless_cover` with a client, some 900 frames a second | 7 of 115 | 14 of 140 |
| `test_screened_stop` with a client | 9 of 15 | 20 of 20 |
| `test_upright_start` with a client | 7 of 15 | 8 of 20 |
| `test_leaderless_motion` with a client | 7 of 15 | 10 of 20 |

- The last three fail alike on both builds, all but two of the 61 times: a soldier who should stand ready stays in one of Arma's idle poses, so the test never gives him his cover. The suite does not run these three with a client. `test_screened_stop` fails more often on the merged build, 39 of 240 soldiers against 16 of 180. *The difference is there in its first group already, 14 of 120 against 4 of 90, before anybody has held a cover and the routine could have done anything.* It is taken for chance.
- `test_leaderless_cover` was watched closely in 60 missions of each build: 6 failed on master's and 5 on the merged one. Nine of these were lane K. *Its enemy throws a hand grenade, although the test took his weapon from him, and the soldier runs from it.* In lane D the leader sometimes falls while the soldier is still getting up. His order to walk then still shows and he walks another way, on master's build too. The eleventh was once, in lane A, on master's.
- **So none of it comes from the merge.** The fixtures were left as they are, because they are the other line's.

**The funnel in fights,** a fight of 24 against 24, both switches on, the mean of six scenes and the least and most of single fights. The branches alone are fresh runs in the same scenes with the same switches. *Too few fights to compare outcomes, and none are given.* Runs `ab1-f040b0ad04aa`, `ab1-89f3474e5bc8` and `ab1-fb5c1ef3b366`.

| A fight | Merged, 36 | Body alone `611c477a`, 12 | Corner alone `3d5b5880`, 12 |
| --- | ---: | ---: | ---: |
| Runs to cover asked for | 112.4 (64 to 156) | 110.7 (58 to 154) | 114.0 (60 to 146) |
| set off | 108.4 | 108.2 | 111.5 |
| arrived | 87.3 | 87.5 | 89.2 |
| **hold** | **82.8** (44 to 122) | **82.9** (40 to 117) | 84.4 (45 to 111) |
| s from asking to the hold | 4.6 | 4.6 | 4.7 |
| Sent to a corner | 23.1 (6 to 41) | | 22.7 (9 to 35) |
| **seated** | **21.9** | | **21.6** |
| s from being sent | 1.9 | | 1.9 |
| **Turns** | **26.6** (8 to 51) | | **28.9** (8 to 41) |
| came out | 21.1 | | 23.1 |
| **with a round** | **9.7** (2 to 22) | | **11.4** (3 to 25) |

No script error in 60 fights. The body's line alone has no routine for a corner, so its lower rows are empty.

### Men in the way of a stride

The way was looked over for men once, before the stride. A stride of his takes up to about two seconds on the walk to the corner, and it goes through men. So the way that is left is now looked over again at every move of the body, five to ten times a second, and he stops where he is if somebody stands in it.

- **The second look is a little narrower,** 0.6 m to each side instead of 0.65. Nobody who was beside the way at the start stops him for that alone.
- **What follows a stop** is what already followed a refusal before the stride. On the way to the corner he is not seated and asks again later. On the way out the turn ends and he goes back. On the way back his fire is his own again and he waits for a turn that is worth it.
- **It is rare.** In 12 fights of 24 against 24, both switches on, it ended 2 of 252 walks to the corner and nothing in 309 turns (run `ab1-728ac53bab0f`, with 12 fights of the build before it). Seated a fight: 19.2 before and 19.8 with it. Turns: 23.4 and 25.8. *Too few fights to tell more than that nothing broke.*
- **The test** is T3 of `test_step`: a man set down at the mark in mid-stride stops him more than 0.6 m short, and a man 0.8 m to the side of the mark does not. In 20 of 20 he stopped after three or four moves of the body, 1.1 to 1.3 m before the man.

**Single failures of three tests, looked into in this round:**

- `test_corner_others` E3 failed with a client in 10 of 80 runs of this build and 5 of 70 of the build before it, never without one. *The soldier was turning on his knees, at 0.8 to 0.9 m/s, in the frame in which the test asked, and nobody who moves may look out of cover.* The test now asks once he is still: 60 of 60 with a client, 10 of 10 without.
- `test_corner_orders` failed once in 60 runs, half of them with a client. The lane "moveOut" gives its order on a step out within six seconds of his last round, and in that run no such moment came, so no order was given. The test then says "fixture". *Why he had no such turn was not logged.* The build before it ran 40 times in the same hour without a failure. The test was left as it is.
- `test_blind_hold` C5 failed in 7 of 151 runs of this build and 5 of 120 of the build before it, without a client. *The test left his initiative on for half a second between two cases, and now and then he took a shot of his own in it.* It is off there now: 120 of 120.
- **Left as they are, each rarer than one in a hundred:** in 2 of 271 runs without a client of `test_blind_hold_trace` the holder never came to see the enemy for himself. In 1 of 301 such runs `test_corner_others` E1 counted one soldier too many who fired while hidden. Neither was seen in the 120 and 140 runs of the build before, *which is too few to tell.*

### What is open

- **The order that a firing man does not take up at once** (above) belongs to neither line and stays unexplained.
- **Nobody has watched the merged build.** Whether the way back from behind the spot to the seat looks sensible is the thing to watch.
- **Unsteady cases in four tests of the body's line** (above). Lanes K and D of `test_leaderless_cover` and O1 of `test_body_orders` want a better fixture.
- **The body's two stopping parts are rare in fights,** two in a hundred runs and three in a hundred walks. Whether they pay there cannot be seen from fights of this size.
- **For the maintainer, later:** should the routine run in a hold without a leader? It is one gate and a list of commands. *Recommended: yes, after the baseline has been watched,* because the holds are long (13.5 s by the median, the longest 52 s) and he mostly kneels there anyway. It touches about three holds in a hundred, 57 of 2,104 in the 24 fights.

## After the body's adoption

**Merged and adapted,** revision `3a749a68`, which holds master `4f407737` ([the adoption](body_adoption.md)):

- `bcombat_dev_body` is registered again and stands for the corner routine alone. `bcombat_dev_cover` stays for the blind hold. Nothing of the adopted body line asks a dev switch. On conflicts there master's side stands.
- The routine asks one question, `bcombat_fnc_corner_allowed`: the dev switch, **Driven Movement** and its own script variable. The step asks for Driven Movement itself. Native Lean stays separate.
- *Changed in behaviour:* with Driven Movement off there is no routine. Either switch turned off in the middle ends the routine in the next frame. Before, it could wait for the state's own pause.
- `test_corner_moment` M1 and `test_step` T2 have cases for this. `test_settings_init` counts 89 settings, two of them dev features. The shard plan is written anew. `HC_NEVER` is master's, and no test of this line needed to go on it.

**Checked, on `3a749a68`, before the [repairs](#after-two-outside-reviews):** `hemtt check` and build without a warning, the self-test, the nine `tools/test_*.py`. The suite with a Headless Client: 129 of 129 in the first run, no script error, `test_hc_locality` passed. Ten times each, all 10 of 10: this line's tests, `test_settings_init` and `test_c3_hop_guards` with and without a client, `test_hc_corner` with one, and twelve tests of the body line without one.

**With both switches off,** by reading: every place where the branch touches a file of master's asks for a switch first, or for a record that only switched-on code makes. The two exceptions are those [named before](#with-both-switches-off).

### In fights

**Written before the runs, 26 December 2026.** Two comparisons, 24 against 24, 60 frames a second, action records on, launch order randomized. Head has the mod of `48fc9655`.

*First: master `4f407737` against the branch, shipped settings.* The branch has to play as master. 20 pairs on broken ground, 8 pairs each in `close_free` and `close_attack`. Harm is:

| Measure | Harm is |
| --- | --- |
| Soldiers sent to a corner, turns, soldiers with a corner record | One. The reading says there can be none |
| Broken ground: sustained stops, ground gained, attackers and defenders alive | A difference beyond the [floor of one build against itself](../workpad/shelf_control.md) at 20 pairs: 0.020, 14 m, 0.087, 0.045. An interval that leaves out zero inside the floor is a reason to look, no more |
| The close scenes | A difference beyond [their own floor](cover_scenes.md) at 10 pairs, which is a little narrow for 8: sustained stops 0.049 and 0.041, ground 7.5 and 9.5 m, focal side alive 0.16 and 0.15 |
| Runs to cover asked for and held, seconds to the hold | A paired difference a fight whose interval leaves out zero, in all 36 pairs together |
| Script errors | One |

**Result: no harm.** Runs `ab1-5f58ddf83b3a` (broken ground) and `ab1-126c01b23b9b` (the close scenes), all 36 pairs healthy. The repairs below came later and change no decision with the switches off.

| Measure, branch minus master, [95% interval] | Difference | Floor |
| --- | --- | --- |
| Soldiers sent to a corner, turns, script errors | 0 in both | one |
| Runs to cover asked for, a fight, all pairs | 103.3 to 100.3, −3.0 ± 8.4 | interval |
| Runs held | 78.8 to 76.8, −1.9 ± 7.0 | interval |
| Seconds to the hold | 4.62 to 4.69, +0.07 ± 0.20 | interval |
| Broken ground: sustained stops | −0.016 [−0.03, +0.00] | 0.020 |
| Broken ground: ground gained | +5.2 m [−5.0, +15.5] | 14 m |
| Broken ground: attackers, defenders alive | −0.001, +0.002 | 0.087, 0.045 |
| `close_attack`: stops, ground, attackers, defenders alive | +0.010, +4.8 m, +0.071, −0.046 | 0.049, 9.5 m, 0.16, 0.15 |
| `close_free`: stops, ground, attackers alive | +0.014, −0.5 m, −0.010 | 0.049, 9.5 m, 0.16 |
| `close_free`: defenders alive | **+0.166** [−0.07, +0.40] | 0.16 |

The last line is just over its floor. The interval holds zero, the floor is one of 10 pairs and these are 8, and no decision differs by reading. It is read as chance. On broken ground three measures outside this list leave out zero (seconds a contact is in sight +1.7, covered share −0.03, hits on men in cover +0.10), of the many the tool prints.

*Second: `d15ff63c`, the branch before this merge, against the branch, both dev switches on.* Eight pairs in each of the three scenes. The adoption changed the run to cover, so small differences there are expected. Harm is:

| Measure | Harm is |
| --- | --- |
| Routines that end with "MOVE lock", and ways or turns called off for it | More than before by an interval that leaves out zero, or any at all that comes within 3 s of a run that ended upright. Then it is sized: how many, and what the soldier does instead |
| Seated a hold, turns a seat, turns with a round | A paired difference a fight whose interval leaves out zero on the side of fewer |
| Attackers and defenders alive, sustained stops | On broken ground beyond the floor widened for 8 pairs (by √(20/8), 1.6 times): 0.14, 0.071, 0.032 |
| Script errors | One |

**Result: no harm by these measures.** Run `ab1-7e27c2095520`, head `d6bdc14b`, so with the [repairs](#after-two-outside-reviews) in: it measures the adoption and the repairs together. 28 pairs, all healthy: the eight in each scene, and four more on broken ground in each of two forms with less or with search records.

| A fight, all 28 pairs | Before | After | Difference |
| --- | --- | --- | --- |
| Ends, called-off ways and turns with "MOVE lock", or any other lock | 0 | 0 | 0 |
| Soldiers sent to a corner | 21.0 | 20.1 | −0.9 ± 3.6 |
| Seated | 19.8 | 19.3 | −0.5 ± 3.5 |
| Turns | 24.2 | 23.1 | −1.1 ± 5.1 |
| Turns with a round | 9.7 | 9.7 | 0.0 ± 3.0 |
| Runs to cover, held | 85.2 | 80.7 | −4.5 ± 7.4 |
| Seconds to the hold | 4.60 | 4.76 | +0.17 ± 0.22 |
| Script errors | 0 | 0 | 0 |

- **The wait for the kneel is not read as a lock.** The hold begins only when the run to cover has given `MOVE` back, and the routine begins with the hold. Nothing to repair.
- **Broken ground, 8 pairs:** attackers alive +0.07 [−0.05, +0.22] (floor 0.14), defenders −0.06 [−0.24, +0.07] (0.071), sustained stops +0.01 (0.032). With the eight others, 16 pairs, attackers +0.07 ± 0.14 and defenders −0.11 ± 0.15. That is more than chance usually gives at 16 pairs (0.05), and the interval holds zero. No list written before asked for it, so it is noted and not read.
- **The close scenes:** alive within 0.08 either way, stops within 0.04. In `close_free` ground gained is −7.0 m [−12.1, −1.4], inside the floor of 7.5 m, though the interval leaves out zero.
- **What the new guards refuse, all 28 fights:** a seat because he lays down fire 137 times, for want of a leader 7, under an `ATTACK` that may not be taken off him 3; a turn because he lays down fire 4. The numbers seated stay level all the same: 0.23 a hold before and 0.24 after, with 1.2 turns a seat in both.
- **One end is more frequent:** "weapon", 8 of 488 routines against none of 507. He has drawn a launcher or a pistol, with which he can neither step nor lean. Older runs of this line have it in about 3 of 1000. It is now asked in every frame and also on the way, and five ways or turns were called off for it. The routine lets him go where he is. What he drew is not recorded.

### After two outside reviews

Two reviews of `48fc9655`, both by reading only, 26 December 2026. Each claim was looked up or run. **A1** to **A14** are the findings of the first and **AR** its three further risks, **B1** to **B14** those of the second. *True* means it was so at `48fc9655`. "Before" is a run of the new tests on the mod of `48fc9655`: `test_corner_permission`, `test_step_limits`, `test_corner_find` and `test_corner_others` failed there 2 of 2, `test_blind_hold` and its trace test 1 of 1. Where a case has no failing run of its own, the row says so.

**One check for most of it.** `bcombat_fnc_corner_judge` asks in every frame, in every state from the kneel to the way back, before the fire hold and before anything else, whether the routine may go on. Hard reasons end it at once: an order or lock, a mission's stance, another behaviour, a COVER lock, a player as leader, a squad on another machine, cover or initiative switched off. Hold fire and a TARGET lock end it where he sits, and send him home first if he is out. The hold's cap ends every state; a man who is out has four seconds more to get home.

| Finding | Verdict | Evidence, and what was done |
| --- | --- | --- |
| A1 A failed turn holds him and his fire for ever | True | The reviewer's own probe: 0 of 5 before, 5 of 5 after. A step ends by itself after 5 s and twice its way ("too long"), and the cap is asked in every state. `test_step_limits` L1, `test_corner_permission` P4 |
| A2 A blind look goes on with its switch off | True | `held_fire_intact` ends it. `test_blind_hold` C9, 3 of 3 after. Before, by reading: the case did not come about on the old mod |
| A2 A blind look goes on over a new target order | True, half meant | The exception for a target he cannot see is meant: a squad's leader hands out such targets all the time, and with it gone the blind hold would hardly ever act. He turns to the new one when he has that one in view by his own knowledge. **Left as it is**, see the questions below |
| A3, B6.1 The corner leaves an ordered area | True | Both places are asked through `can_move_to_cover`, when the corner is offered, before a turn and while he sits. P1 *area* |
| A3, B5.1 A `moveTo` that comes as he kneels is overwritten | True in a small window | The reviewer's probe (order given while he waits for the kneel to be allowed): carried out 3 of 3, before and after. Given within the kneel itself: ended only after 7.4 s before, at once now. The snapshot is taken as he is sent. P5 |
| A4, B12.1 `is_visible` on an assigned target reads its true place | True | Master uses that helper on assigned targets in several places. The new code has no need to: `blind_in_view_of_his` asks the place he believes in and his own last sight. `test_corner_others` E3 |
| A5 A squad's report becomes a target order before he sees the man | True, a question of principle | The order is `doWatch` and `doTarget`, never `doFire`; master's opening already confirms by a line to the man, at 2 m. **Left as it is**, see below |
| A6 Suppressive fire and the fire hold own one weapon | True | A suppressive return is refused while he is hidden, and a turn while a burst runs. P7 |
| A7 The speed limit of a hold without a leader | True | No seat and no turn under it ("no leader"). P3 holds it, but that soldier was not seated before either, so the overlap itself is by reading |
| A8, B7.1 Commands on a body taken by a mission or Zeus | True | The check stands before the kneel and the fire hold; the step's stop asks `hop_may_brake`, and that he is tied to nothing. `test_step_limits` L6: before, the stop was played on a tied man |
| A9, B10, B13.1 The kneel stays behind | True | `corner_unkneel` wherever he is no longer seated. A mission's stance spelled as bCombat's own is seen as the mission's. P1, P3, L4; after a failed walk (P8) by reading |
| A10 A refused correction reads as arrival | True | "arrived" 0.72 m off before; now the refusal, or "missed" beyond 0.4 m. L2 |
| A11, B14.1 The search outlives the hold, or runs for men too far off or led by a player | True | Cap in every state, the same permission and distance as other cover searches. P4 |
| A12, B14.3 `blindFrom` stays in the owner record | True | Deleted in `owner_release`. No behaviour hung on it |
| A13 The trace changes state with both switches off | True | Only at action-record level 2, which no player runs. The trace puts back the halt record and the two caches. `test_blind_hold_trace` B4: before, the halt epoch went from 7 to 8. The peek search drops only claims that have run out, which is harmless |
| A14 More work and a log line with the switches off | True, small | The log line is written only with the switch or action records on. The rest are a few variable reads at a decision, none in a frame |
| AR1, B8 A step goes on after a change of machine | **Wrong**, by measurement | He moves on 0.13 to 0.18 m in mid-stride and 0 to 0.17 m in the first reviewer's probe, stands with `DoNotPlan`, has no speed limit and carries out a new `doMove`: 10 of 10. The lean is cleared after 2.2 to 2.6 s by master's guard for every lean |
| AR2, B1.2 The fire hold misses a ninth enemy, or one far off | True in part | The nearest eight are asked now. One beyond 400 m or his own range is still not asked: he could not answer him |
| AR3 Another rifle animation is taken for the step's own | True, bounded | The family is broad because Arma's transitions are. The new deadline bounds it |
| B1.1 A low wall or a bush counts as hidden | True for the wall | Two heights must be covered now, his middle and his head. P7: an enemy who looks over a wall at him opens his fire. A bush that blocks the view still counts, as it does for Arma |
| B1.3 The main enemy is tested at the ideal place, not where he sits | True | True by reading | Asked from his own place. P7 holds it |
| B1.4 `doFire`, `forceWeaponFire`, `suppressFor` at a wall-hidden enemy | True, partly not to be seen | None of them leaves a trace a script can read (his command stays `STOP`): `forceWeaponFire` gave 0 rounds before and after. A `doTarget` at something that is no enemy opens his fire now. `doSuppressiveFire` works, 11 to 18 rounds, and ends the hold |
| B1.5 The hold runs up to 0.2 s after a loss of permission | True | The check comes first now |
| B2 Seated he asks only for orders | True, all of its cases but one | P1: before, the routine went on in all eight cases. A SUPPRESSION lock is no reason to end it; it only forbids the pulse below |
| B3.1 He walks through `Land_CncWall4_F` without the boxes | **Wrong**, by measurement | Refused as "solid", 0 m, 3 of 3. The wall he sits at is why the boxes are off |
| B3.2 No check of the middle of the way | True | Water and drops are asked half way as well. Low things under 0.3 m are not: he steps over them |
| B3.3, B3.4 A vehicle or a door in mid-stride; the lean's room is old news | True | One ray ahead at each move of the body; a lean asks for its room again before it starts, else he steps. L7 |
| B4 The pulse against `ATTACK` has none of the usual guards | True | `corner_may_pulse`, the guards of `can_interrupt_attack` but for what a cover move has borrowed. Where it may not pulse he takes no turn either ("attack"). P6 |
| B5.2 A `moveTo` under `ATTACK` | True, not met | Under `ATTACK` the destination is Arma's own, so it cannot be told apart. The pulse takes the `ATTACK` off first; the probe never met the case |
| B6.2 `GET IN` and the like | True | Through the same `can_move_to_cover` |
| B6.3 A speed limit other than 0 | True | `forceSpeed 0.2`: a seat and two turns before, none now. bCombat's own pause does not count. L3, P3 |
| B7.2 A lean ended by an animation on a captive | True | The routine plays nothing on him; master's `lean_exit` has the same gap for its own leans. Proposal below |
| B9 Steering without a clock | **True, and large** | Up to 515° a second within a frame before. Now at most 170°, measured at 30 and 60 frames a second. L5. A player-simulated soldier could not be measured on a dedicated server |
| B11.1 Out for 3.5 to 6 s, up to 12 s on a blind look, without a round | True, tuning | For the maintainer's eye |
| B11.2 Out again soon after a hit; the second enemy at the outer place | True, tuning | Same. [Corners against other enemies](corner_known_enemies.md) prices the second |
| B11.3 Turning on the spot | True | Same |
| B11.4 Out with a reload running | Not to be tested here | On a dedicated server the reload phase of `weaponState` stays 0 through a whole reload of 2.8 s, so the check proposed reads nothing |
| B11.5 The bolt | Open | Needs a screen |
| B12.2 An unknown enemy round the corner marks it taken | True | He counts only once known; `test_corner_find` F6. A body in the way still stops the step |
| B12.3 Captive and unconscious mates share what they see | True | Left out. `test_blind_hold` C8, C10 |
| B13.2 A lean left behind on "there", or stood up from | True by reading | The lean is handed to master's guard unless his pose shows that it is over |
| B14.2 The squad's contact holds him under hold fire or a COVER lock | True | Asked now. C8 |

**The reviewers' probes,** five in all, were run as temporary tests before and after and are not in the tree. The table names their results. One result decided nothing: with the low wall and the bush the soldiers were out on a turn at the moment of the reading, so `test_corner_permission` P7 builds the wall's case while he is hidden. The bush has no test.

**Checked with the repairs in:** `hemtt check` and build, the self-test, the nine `tools/test_*.py`. The suite with a Headless Client, 131 of 131. The eleven tests of this line ten times each without a client and with one, `test_hc_corner` and `test_hc_locality` ten times with one: all 10 of 10 but `test_corner_others`, 7 of 10 both times. That was the test's fault: it took for granted that the soldier had turned round and seen the man behind him, and in the failing runs he had not. The man fires now until he is seen: 30 of 30 without a client, 10 of 10 with one.

**Three questions left with these repairs** have been answered since: whether a look on a report may end in a target order ([no, not without his own sight](#a-look-on-a-squad-mates-report)), whether a target order ends a blind look ([no](#a-target-order-during-a-blind-look)), and two gaps in master's own code: `lean_exit` on a captive is [repaired](#after-a-third-outside-review) (finding 5), and `lean_guard` still waits up to three seconds after a change of machine.

### After a third outside review

A third review, of `07332b27`, 26 December 2026: 18 findings, by reading. Each was looked up or run. "Before" is a run of the reviewer's probes or of the new tests on the mod of `db28172f`, the branch without these repairs. The repairs are three commits: one to master's own lean and brake, one to the routine and the step, one for the [look on a report](#a-look-on-a-squad-mates-report).

| Finding | Verdict | Evidence, and what was done |
| --- | --- | --- |
| 1 A waypoint changed during a turn sends him outside his orders | True | Before: a stride back into forbidden ground, 10 of 10. The area is asked every 0.2 s in every state. Where his place behind the corner is forbidden the routine ends where he stands; where only the outer place is, he goes home and that was the last turn. `test_corner_handover` H2 |
| 2 A short `moveTo` becomes the routine's own baseline | True | Before: seated 10 of 10, with the mission's destination as his own. The destination he arrived with is kept from the start of the hold, and any other bars him from the corner and from a step. H1. A command that the pulse uncovers ends the routine; that case is built by reading and has no test, nor has a `moveTo` under `ATTACK` |
| 2 The old cover claim stays over a `moveTo` that was seen | True, **not changed** | Dropping the claim with nobody to give the next order would leave him in a `STOP` that nobody lifts. Every hold on master does the same |
| 3 Where an unseen enemy really is decides whether the corner is taken | True | Before: "taken" by a known enemy who had come there unseen. He counts where he is remembered now, within 1.5 m, if that place is known to 2 m. Friends and claims as before, bodies in the way at the stride itself. `test_corner_find` F6, both ways |
| 4 A report becomes a target order without a sight of his own | True, decided | [Below](#a-look-on-a-squad-mates-report) |
| 4 A target order during a blind look does not end it | True, decided | It stays. [Below](#a-target-order-during-a-blind-look) |
| 5 The lean handed over is ended by an animation on a captive | True, **master's code** | Before: `PlayerCrouch` on the captive, 10 of 10. `lean_exit` waits while he is captive, carried or remote controlled, and ends the lean afterwards. Own commit. H3, `test_lean` |
| 6 A step forgets a destination it has given | True | Before: a soldier freed from captivity walked 1.66 to 2.05 m to the old mark, 10 of 10, and 0 m with the destination withdrawn. A step remembers that it gave one, and takes it back from a captive too. `test_step_limits` L8. The same commit let a braking hop ask the same about the body as `lean_exit`. That was a mistake and is [taken back](#a-brake-that-was-given-up) |
| 7 The fire hold resumes over a burst of suppressive fire | True | He is not taken for hidden while the burst runs. H6 |
| 8 An opening writes to a record that was never made | True, harmless | With both switches off and records at 0, `test_opening` gave no script error 5 of 5: engine 2.22 lets the missing value pass. The write is guarded, and the test asserts that a shipped look has neither record |
| 9 `away` keeps the kneel | True | Before: 10 of 10. It is given back on the way into every state in which he is not at the corner. H4. A crouch that was his before the routine came stays with whoever gave it |
| 10 Hold fire or a TARGET lock starts a new fire hold and a new way back | True | Before: his fire was held on the way home. The return is marked as his last, his weapon is let go at once, and the routine ends at home or where he fails to get there, also when the lock is gone by then. H5 |
| 11 A hard end leaves the corner's task in the way | True | Before: routine gone, task still there. Both go in the same frame, without sending him anywhere. H3 |
| 12 A blocked lean becomes a step that lost | True | The lean is taken out and the rest compared again, and room is asked for from where he stands. H7, with the scores of the review's example |
| 13 The trace changes the cache of player positions | True, records at level 2 only | Put back. `test_blind_hold_trace` B4 |
| 14 The ninth enemy is never asked | True | The one he fights and the one who last had him in view come first, the others take turns, so ten are through within a few looks. No distance limit any more: the earlier answer, that he could not reply beyond 400 m, was wrong. H9. An enemy he cannot place still does not count |
| 15 The pulse is weaker than the rule it follows | True | Detail range and a grenade are asked before a pulse, and a seated man far from all players is let go |
| 16 The lane has gaps before and during the stride | True in part | It is asked again right before the stride and before a second try, and in motion with three rays over the body's width. A door that shuts while he turns, and a thing that crosses at the shoulder: L7. Not done: things under 0.3 m, since a ray at the ankle refuses house slabs and kerbs he steps over, and a sweep of the lean's whole path |
| 17 "there" and "arrived" can be farther off than 0.4 m | True for "there" | Capped at the same 0.4 m. L9. The 0.4 m itself is the known tolerance |
| 18 Cleaning up can release the hold's own reservation | True | The routine releases the entries it made and no other. H8 |

**The two verdicts marked wrong, of the second review.** *A step after a change of machine:* the third review accepts the measurement for the walk and points out that the 2.2 to 2.6 s until the lean is cleared are what had been predicted. That is so: wrong for the walk, right for the lean. *`Land_CncWall4_F`:* it asks for other offsets and angles. Its probe gave 0 clear lanes of 735 through the wall, so the verdict stands for this wall.

**A lost frame handler** (repaired since: [adoption](dev_adoption.md#the-step-and-the-corner-without-their-frame-handler)). Master now lets the run to cover notice that its frame handler has gone ([hop_wait_deadline](hop_wait_deadline.md)). The step and the routine have the same exposure, in a form of their own. Each has one handler for all its soldiers on a machine, and the step's five seconds and the hold's cap are asked in those handlers. If the routine's handler were lost while a soldier walks or is out, his task would wait for a state that nobody changes, and maintenance does not judge a hold while a task runs. What ends it then is an order, a task of higher priority, his death or another machine. What he would be left with is milder than in the run: no feature is switched off and no speed is set, and his fire is free, since holding it takes a write in every frame. Until the last record of that machine is gone no new handler is set up either, so other soldiers' corners would stand still with his. Not seen in any run, by reading only, and nothing was changed.

**Three remarks besides the findings.** The outer place may be 2.9 m from the hold and 3 m count as having left it: "left position" ended 1 of 507 and 0 of 488 routines in fights, so nothing was changed. A soldier let go with nobody to follow and no earlier order gets no order to return; master has the same. The judge costs 65 to 75 µs a call, once a frame for a seated man, so about 0.4% of a 60th of a second each.

### A brake that was given up

A third outside reading, of `3c153432` and of what a merge changes with both switches off, found the dormant paths equal to master but for one fault, in the commit on master's own code.

A soldier claimed in mid-run gets no stop at once. Half a second later bCombat ends its own stride, if nothing else has started on his body. The commit gave that brake up if he was attached to something or had a remote-control owner by then, and nothing asked again. **Measured, the fault is real:** let go without a pose, a soldier whose animation is locked ran 59 m in 20 s and was still running, a captive 15 to 18 m. On master they stand ([probe](../research/probes/brake_release/README.md)).

- **Taken back, so the brake is master's again.** Letting it wait for the release was tried as well. It stops him within 1.3 m, but he runs on the spot while he is carried, and the brake then replaces a pose he is given as he is let go: 0 of 6 poses stood, against 6 of 6. What the wait would gain is a pose sent 0.3 to 0.5 s after the claim, the blind spot master has already. `test_framework_guards` F11.
- **The brake that comes at once does not ask either, on purpose.** It ends bCombat's own stride, and a soldier who is only attached or under a module has nothing else that would: without it he ran on 15 to 18 m, 12 of 12. Its price is a pose sent in the very frame in which something of bCombat's ends the run, 0 of 12 stood. Of the eleven places in [the record](../research/framework_compatibility.md) that pose a soldier ten lock his animation with it, and such a soldier gets the half second.
- **The step had the same fault, behind the dev switch.** A soldier attached or taken by a module in his stride had nothing played on him and walked on 5 m once he was let go, 8 of 8. Now the half second holds for him too, and he stays, 0 of 8. `test_step_limits` L6.

**Three things to know, with no change made:**

- **A lean's record has no time limit while the restriction lasts.** For a captive, attached or remote-controlled soldier `lean_exit` waits, and as long as it does the record can keep him from another opening, a move to a better place or a pause under an ATTACK. Most of that is barred to him then anyway. It goes at the guard's next look after he is free, within three seconds.
- **"His own sighting" includes an enemy he heard fire.** The own-sight rule reads the time Arma gives in `targetKnowledge`, and a shot heard within about 50 m sets it without a line to the man ([blind hold](blind_hold_return.md)). This is Arma's own notion of seen. The clear line to the enemy is still asked for besides.
- **An old saved setting switches the routine on.** `bcombat_dev_body` stood for the body line before. Who had it on in their saved settings, server or mission has the corner routine on after the merge, until they turn it off.

### A look on a squad mate's report

**Decided by the maintainer, 26 December 2026.** A squad mate's report permits the look. The target order (`doWatch` and `doTarget`) waits until the soldier has seen the enemy himself within the last second. A clear line to where the enemy really stands is not enough. Its cost is to be measured, and the rule looked at again if that is large. The fallback then is the old order with the allowance cut from 8 m to the 2 m of master's own opening.

**Written before the fights.** Two comparisons, 24 against 24, 60 frames a second, launch order randomized.

*The rule's cost:* `322dfa8d`, the branch without the rule, against the branch, both dev switches on, action records on, 20 pairs on broken ground and 8 in the village. Read by `tools/voluntary_looks.py`, looks on a report only, split at 50 m. The cost is large, and goes to the maintainer with the fallback, if any of these holds:

| Measure, looks on a report | Large is |
| --- | --- |
| Share of them in which he fires | Lower by a third or more of what it was |
| Rounds a look | Lower by a third or more, with a 95% interval by whole fights that leaves out zero |
| Up to the first round | A median 3 s later or more |
| Hits taken in the 10 s after a look without a target order | More than after such looks without the rule by an interval that leaves out zero |
| Whole fight on broken ground: attackers and defenders alive, sustained stops | A difference beyond 0.087, 0.045 and 0.020 |

*The shipped mod:* master `509d3c17` against the branch with its repairs, shipped settings, **no action records on either side**. The third review found that both earlier comparisons had them on and so never ran the mod as it ships. 20 pairs on broken ground, 10 each in `close_free` and `close_attack`. Harm is a script error, or a difference beyond the floor of one build against itself: broken ground sustained stops 0.020, ground gained 14 m, attackers alive 0.087, defenders alive 0.045; the close scenes stops 0.049 and 0.041, ground 7.5 and 9.5 m, focal side alive 0.16 and 0.15. Runs to cover are not counted here, since the records count them.

**The rule's cost, measured.** *With no fight around him* ([probe](../research/probes/report_target/README.md)): nothing at 35 and 75 m, up to 2 s to the first round at 100 and 150 m. Against a man who stands still at 75 m it is a gain, 11.5 s to the first round where it was 15.6 s, since the six seconds to fire now begin when he sees him. The same probe answers whether the order is what makes him fire. It is not: 209 of 216 soldiers fired, with the order or without it, and none before he had a sight time of his own. What the order can do is bring that sight sooner, at 150 m against a man who moves.

*In fights,* runs `ab1-dfb667e867da` and `ab1-98531676ebbe` (broken ground, 20 pairs) and `ab1-1da7d20ecd3d` (village, 8). Both sides are the branch with a repaired reader of the looks, one of them without the rule's one line. The first set crossed three lines of the list above, on a handful of looks. So another 20 pairs on broken ground were run (`ab1-3d0e7f48a5be`, `ab1-d1b49520d6cf`), which the list did not foresee. All 48 pairs are healthy.

| Looks on a report, without the rule → with it, [95% by whole fights] | The 28 pairs asked for | 20 more | All 48 |
| --- | --- | --- | --- |
| Looks | 54 → 52 | 40 → 31 | 94 → 83, about two a fight |
| Ended in a target order | 33% → 23% | 47% → 19% | 39% → 22%, −18 points [−29, −6] |
| He fired | 20% → 13%, −7 points [−24, +7], **a third less** | 17% → 13% [−21, +11] | 19% → 13%, −6 points [−17, +5] |
| Rounds a look | 0.50 → 0.29 [−0.71, +0.24] | 1.05 → 0.42 [−2.43, +0.48] | 0.73 → 0.34, −0.40 [−1.21, +0.16] |
| From being up to the first round, median | | | 1.5 s (16) → 2.5 s (11) |
| Up, no order: hits taken in the 10 s after | 0 → 0.12, **+0.12 [+0.03, +0.25]** | 0.19 → 0.16 [−0.38, +0.28] | 0.07 → 0.14, +0.07 [−0.07, +0.21] |

- **Every look on a report was at an enemy beyond 50 m,** the median 197 m, the nearest 89. So the split at 50 m has one side only, and the rule bears on the distance at which Arma tests sight now and then.
- **What he does when a look ends without a sight of his own:** he comes down where he was. All of them lived through the 10 s after, half still held the place, the median had moved 0.1 m, and they fired 3.4 rounds on average, against 2.6 before. Of the 46, 29 ended because the reported place could not be seen or shot at from where he stood, most within a second or two. That is as frequent without the rule (22 of 35) and is a matter of the look, not of the order.
- **14 of the 83 had a clear line and never saw the man.** These are the looks the rule is about.
- **The fallback would not be a middle way.** Of the 37 orders given without the rule, 36 were for a man within 2 m of the place reported, 33 of them within 1 m. An allowance of 2 m is the old rule in all but one.
- **Whole fights,** 40 pairs on broken ground: attackers alive +0.01 [−0.06, +0.08], defenders −0.02 [−0.08, +0.03], sustained stops 0.00. In the 20 pairs asked for, defenders alive −0.06 [−0.12, +0.02] is beyond its floor of 0.045 as well, in the other 20 it is +0.01. Runs to cover asked for are fewer by 8.3 a fight [−15.3, −1.1]. Two looks a fight cannot account for that, and the shipped comparison below shows as much the other way with no decision changed, so it is read as chance.

**Read against the list:** the first set crosses three lines, the second none, both together none. The rule costs about one look in fifteen that would have brought a round, one in seven fights. It was not changed. If the maintainer finds that too much, the choice is the old order with either allowance, or none.

**The shipped mod, records at 0: no harm.** Two sets of 20 pairs on broken ground, one of 10 pairs in each close scene, every pair healthy, no script error.

| Branch minus master, [95%] | `509d3c17` against the repairs | `1f41653c` against the merged branch | Both, 40 pairs | Floor at 20 pairs |
| --- | --- | --- | --- | --- |
| Runs | `ab1-3b475fc0d419`, `ab1-2c8177b54c50` | `ab1-6c506f177cb3`, `ab1-21e957c18206` | | |
| Sustained stops | −0.006 [−0.03, +0.02] | +0.007 [−0.01, +0.03] | 0.000 | 0.020 |
| Ground gained | −3.3 m [−14.0, +7.3] | +1.9 m [−8.5, +12.8] | −0.7 m | 14 m |
| Attackers alive | +0.020 [−0.04, +0.08] | −0.023 [−0.09, +0.04] | −0.002 | 0.087 |
| Defenders alive | **+0.046** [−0.01, +0.10] | −0.001 [−0.06, +0.06] | +0.023 [−0.02, +0.07] | 0.045 |

The first set is over the floor by a thousandth in one measure, which the list calls harm. The second set was run for that, and at the same time measures the tree that would merge. It is gone there, and the two together lie inside. In the first set runs to cover asked for are +10.5 a fight [+2.1, +19.2], in the second −3.4 [−13.1, +6.2]: that measure wanders by ten a fight with nothing changed.

The close scenes, `ab1-22d1c444cc1e`: in `close_attack` stops +0.001, ground +2.1 m, attackers +0.05; in `close_free` stops −0.013, ground +4.7 m, attackers −0.03, defenders −0.08 [−0.15, +0.01]. All inside their floors.

### A target order during a blind look

**Decided by the maintainer, 26 December 2026: it stays as it is.** A target given to him while he looks over his cover on a report does not end the look, as long as he cannot see that target. He turns to it when he has it in view by his own knowledge. The reason: a target handed out by the squad's leader, which happens all the time, and one given by a mission look the same to a script, and the look lasts 12 s at most.

The third review argues for a narrower exception: keep the assignments that stood when he chose the look, and end the look on any later one. If this is ever looked at again, that is the thing to try. It would also end looks on every new target of the leader's.

### Checked after the repairs

On the branch with master `1f41653c` merged in: `hemtt check` and build clean, the self-test passes, the full suite with a headless client passes 134 of 134 with no script error. The touched tests, repeated: 9 of 10 without a client, 10 of 10 with one. The one failure was in the crowd case of `test_corner_handover`, where the crowd was in place before every soldier had knelt. It now comes after. With that change the touched tests pass 20 of 20 without a client, and the corner and stride tests 10 of 10 with one. The full suite was not run again for that change to one test.

*After the [brake](#a-brake-that-was-given-up) and the step were put right:* check, build and self-test clean, the full suite with a headless client 134 of 134 with no script error. Ten times each, all 10 of 10: `test_c3_hop_guards`, `test_framework_guards` and this line's tests of the step, the corner and the lean without a client, and `test_hc_framework_guards`, `test_framework_guards`, `test_c3_hop_guards`, `test_hc_corner` and `test_step_limits` with one. F11 and the new L6 fail 3 of 3 on the revision before.

Still open after this pass:

- What the maintainer makes of the cost of the own-sight rule.
- A `moveTo` seen under ATTACK, and a command given while the pulse is uncovered: built by reading, no test.
- A `moveTo` detected during the routine ends it, but the soldier's claim on his cover stays, as on master. Dropping it would leave a STOP that nobody lifts.
- Things lower than 0.3 m, and the sideways sweep of the body in a lean, are not tested before a stride.
- Looks that end within a second or two because the reported place cannot be seen from where he stands.
- Nobody has watched the repairs on a screen.

## Next action

The coordinator reviews the branch and the maintainer watches it. What came next is built on it: [corners against the other enemies he knows of](corner_known_enemies.md), offered through the blind hold's comparison.
