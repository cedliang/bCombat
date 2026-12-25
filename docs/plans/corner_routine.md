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
| `setWeaponReloadingTime` | In every frame while seated and hidden from every enemy he can place | Nothing to give back: a frame later he may fire |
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

**Where the first build failed.** The runs themselves were alike: 4.1 s, 0.26 to 0.29 hits on the way, 78% arrived. The loss came after the arrival, at the corner: 0.49 hits against 0.26, and 0.17 killed against 0.08. Half of those who arrived there were never seated, because no turn was permitted or worth it, and took 1.7 hits in 100 s against 0.6 in the middle of the face. The same build's turns from holds whose run had not been moved dealt 23 hits and took 3. So the turn was worth its price and the waiting at the corner was not. That is what changed: he goes there for the turn.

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

**It leaks.** Looked at longer ([probe](../research/probes/corner_routine/test_probe_hold_leak.sqf), 40 to 100 m, 24 to 40 s held a man), 9 of 64 men fired while held, some of them as fast as if they were not. That is about one round in thirty of what all would have fired. A longer time than one shot's is cut to that, and setting it from a second place in the frame, every other frame or anew after a leak changes nothing. A soldier hidden from his enemy mostly has nothing to fire at, so fights show less of it (0.32 rounds a man to 0.03, [below](#the-missions-locks)). A burst already begun can end first, as under the lock. It holds at 10 frames a second as well. He goes on aiming and changes magazines meanwhile in the same 3.2 to 3.7 s. Its state lasts one frame, so there is nothing for a mission to lose and nothing to restore. Not looked at: whether a player beside him sees the bolt of his weapon stand back.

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

### What it costs the machine

One look for a corner takes 3.4 ms by the mean and up to 10 in one of twenty, in fights on a host shared with other runs (0.6 to 2.4 ms in the test). One soldier a frame looks, four times a hold at most, five seconds apart.

### What it lacks to be offered to a blind holder

The trace of blind soldiers (`docs/plans/cover_to_cover.md` on `claude/cover_to_cover`) found that a step of up to 3 m to the side would show them an enemy in 47% of looks in dense cover, 79% in the open scene and 23% in a village, and that another cover seldom would. That is this routine's ground. Nothing of that branch is used here yet. Two of its answers this one had come to by itself: he stays in the middle of the face until a turn is worth it, and a corner is asked about up to five other enemies he can place.

Four things were missing. [Corners against the other enemies he knows of](corner_known_enemies.md) has since closed them, on a branch of its own:

1. **It looks for a corner against one enemy only,** the one he fights. In 8 fights (run `ab1-484139dbea66`, [others.sqf](../research/probes/corner_routine/others.sqf)) 841 looks found none, and 243 of them, 29%, would have found one against one of the four others he could place, hidden from the first as well in all but 4. With them 433 looks in place of 190 end in an offer. **This is the largest thing to be had.**
2. **He may not look at those others.** In 213 of the 243 the rule for every look from a hold (`bcombat_fnc_may_raise_in_cover`) says no, because Arma has given him another man to attack or hold against. The blind hold's branch has the answer: a man without a view may look at another (`bcombat_fnc_may_look_at` with its last argument).
3. **Whom he came for is forgotten once he is seated.** The turn is then weighed against the enemy he fights at that moment.
4. **Two triggers.** With `bcombat_blind_offers` the "watch" state has to leave the going to that comparison: `bcombat_fnc_corner_bid` takes the enemy, his place and the age of the squad's sighting from the caller, and `bcombat_fnc_corner_go` commits.

### Checked

- `hemtt check` and build without a warning, `self-test` passing.
- The suite with a Headless Client: code `b33ad8a2`, 111 of 111 in the second run. In the first `test_halt_player_squad` and `test_voluntary_positioning` failed. Neither touches this code with the dev feature off, and alone both passed three times of three.
- `test_step`, `test_corner_find`, `test_corner`, `test_corner_moment`, `test_hc_corner` are new. A mission's locks, orders, `moveTo`, stance, animation and move in the middle of a step are in `test_step` T2 to T4 and `test_corner` C3 and C6.
- The mission to watch runs on a server with "bCombat's corner routine" as the one who fights.

### Open

- **Nobody has watched it.** The questions are under [to watch in play](#proposed-change).
- One turn in three finds nobody to fire at. Part of it is Arma's rule of looking again only after a while beyond 50 m, part an enemy in cover himself.
- What makes a lean go nowhere in front of some objects.
- Between squads that stand in dense cover without an order it won nothing: 0.42 hits dealt without and 0.35 with it [−0.23, +0.09], and as many taken. With the [corners for other enemies](corner_known_enemies.md) it is 0.35 and 0.48 [−0.05, +0.30].

## Next action

The coordinator reviews the branch and the maintainer watches it. What came next is built on it: [corners against the other enemies he knows of](corner_known_enemies.md), offered through the blind hold's comparison.
