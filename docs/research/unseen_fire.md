# Fire at an enemy who has gone out of sight

[Research queue](README.md) · Last updated 2026-12-24 · Tested ref `67a037c` (v1.29) and plain Arma · Arma 3 2.22 Linux x64 dedicated, CBA 3.20 · [Probes, parameters and readers](probes/unseen_fire/README.md)

## Answer

**Yes, with one command.** `doSuppressiveFire` given a position makes a rifleman fire about a round a second at that position for up to 15 s, whether or not he can see anyone there. `commandSuppressiveFire` does the same. Nothing else tested fires more than a round or two at an enemy out of sight, `suppressFor` included.

**It can be ended cleanly, by one means.** Set the soldier's own combat mode to `BLUE` until the command has gone, then give the old mode back. That took one or two frames in nearly every case and left nothing behind.

**Its main fault is that it swallows orders.** A `doStop`, `doMove`, `commandStop`, `commandMove` or `doFollow` given while it runs is never carried out, and nothing tells a script so. Only a short burst bounds that.

Three limits on where it works, all measured:

- The line to the place must be open. Something hard may stand on it only within about 6 m of the place, and something that merely hides only within about 25 m. A bush beside the shooter is enough for the engine to drop the command.
- The object form, `doSuppressiveFire enemy`, aims at the enemy's **real** position. It must not be used.
- Machine gunners throw about one round in twenty far off the line, some of them into the ground close by. Riflemen do not once they have turned.

Everything here is from one engine build, on flat VR terrain, with one soldier a lane.

## Question and scope

The closed [covering fire prototype](closed_contact_prototypes.md#covering-fire-from-individual-decisions) found almost nobody to recruit: the soldiers who were free to fire were those who knew where the enemy was and could not see him. Can such a soldier be made to fire there, from his own knowledge only, and can bCombat own and end it? The question it rests on, what fire does to the man who receives it, was studied on `claude/fire_effect` and is [reviewed below](#review-of-the-fire-effect-study).

## Reproduction

One rifleman (`B_Soldier_F`), autorifleman or marksman a lane, 24 to 30 lanes at a time 300 m apart on VR, at 30 fps (sim/real at least 0.99 in every run). The enemy is seen in the open for eight seconds and then goes out of sight: behind a four-metre wall, behind reeds that stop no round, or prone behind a low barrier. Sight is checked with VIEW rays from the eye to head, chest and pelvis. The command then goes to the soldier's own knowledge of the enemy (`targetKnowledge` select 6). In *stale* lanes the enemy is moved 40 m behind the same screen first.

Two arms: plain Arma with no mod at all, and bCombat `67a037c` with its shipped settings. The test mission's settings file is left out, because it forces riflemen's bursts to 0.2 s. Commands, their argument types and their existence were read from the engine with `supportInfo`.

Every run passed with no script error. [The probe's README](probes/unseen_fire/README.md) names the parameter file of each run.

## Results

### Which commands fire

Rounds in the first five seconds and from five to ten, at an enemy hidden behind a wall or reeds:

| Command | 0–5 s | 5–10 s | Lanes a cell |
| --- | --- | --- | --- |
| `doSuppressiveFire` position, rifleman, 100 to 200 m | 3.3–4.8 | 4.0–6.3 | 6 |
| the same, marksman | 3.2–5.7 | 4.5–5.7 | 6 |
| the same, autorifleman | 10–13 | 7–18 | 6 |
| `suppressFor 15` after `doWatch` or `doTarget`, `doFire`, `fireAtTarget`, `forceWeaponFire` | 0.8–2.8 | 0 | 4 |
| no command | 0.5–1.2 | 0 | 4 |

- Range and arm made no consistent difference. The first round leaves 1.7 to 2.2 s after the command (median), because he turns first.
- The command lasts 15 s. He reloads in the middle of it when his magazine is nearly empty and goes on.
- **Implication for master, inferred from the code and these lanes:** `bcombat_fnc_suppress` on an enemy out of view issues `doWatch` and `suppressFor`. It should fire a round or two and then nothing, and so should a voluntary burst at a remembered enemy. This was not measured through bCombat's own function.

### Where the rounds go

- **At the place.** The median round passed 0.4 to 0.6 m from the commanded point for a rifleman and 0.9 to 1.8 m for an autorifleman.
- **Not at the enemy.** In stale lanes the rounds passed 32 to 45 m from him. The position form does not leak.
- **The object form leaks.** It aimed 0.4 to 0.6 m from the enemy's true hidden position and 2.7 to 3.6 m from where the soldier believed him.
- **Spread after the first two seconds.** Rifleman: no round of 480 left the line by more than 1° in plain Arma; with bCombat 36 of 465 did, and none by more than 4°. In the first two seconds he may still be firing at his last target while he turns (up to 29° off). Autorifleman: 50 of 908 rounds in plain Arma left it by more than 5°, one by 84°.

### What a soldier "remembers"

Arma's own knowledge follows a hidden man for a while. An enemy moved 40 m within 1.5 s of vanishing was followed at once, to 0.4 m, in 8 of 8 lanes of each arm. Moved after 2.5 s or more, he was lost: the remembered place was over 20 m from him in 25 of 28 lanes of each arm. So for about two seconds after sight is lost, "the place he remembers" is the true one. Every bCombat decision that reads `targetKnowledge` shares this. [Engine knowledge](engine_knowledge.md) measured the same two to three seconds another way.

### When the engine takes the command

| The line from the soldier to the place | Command still held after 1 s, plain Arma | bCombat |
| --- | --- | --- |
| Open to rounds, hidden only near the place | 356 of 356 | 362 of 362 |
| A wall 3 m in front of the shooter | 0 of 8 | 0 of 8 |
| Reeds 3 to 25 m short of the place (150 m) | 20 of 20 | 20 of 20 |
| Reeds 50 or 80 m short of the place | 0 of 8 | 1 of 8 |
| Reeds 6 m in front of the shooter | 0 of 16 | 0 of 16 |

A low barrier 1.3 m in front of him, as in cover, did not prevent it (5 of 6 in each arm). Whether the 25 m is an absolute distance or a share of the range is *not* settled. Giving the command again does not help.

### What ends it

| Given while it runs | Effect |
| --- | --- |
| Group `BLUE` or `GREEN`, or the soldier's own `BLUE` | Rounds and command gone within 0.3 s. Given beforehand, no round is fired |
| `disableAI "FIREWEAPON"` | Rounds stop. The command stays for its 15 s |
| `doWatch objNull` | Rounds stop within 0.3 s. The command stays |
| `disableAI "TARGET"`, `"AUTOTARGET"`, `"SUPPRESSION"`, `"PATH"` | None. bCombat must check these locks itself |
| `suppressFor 0`, `doTarget` or `doFire objNull`, `doSuppressiveFire objNull` or `[0,0,0]`, `forgetTarget`, one frame of `BLUE` | None |
| `doStop`, `doMove`, `doFollow`, `commandStop`, `commandMove` | None, and the order is lost |
| Another `doSuppressiveFire` position | He turns to the new place within a second |

- **The clean end.** The soldier's own `BLUE`, held until `currentCommand` is no longer `Suppress`, then his old mode. It took at most 0.14 s in all 422 endings of the probes. No engine attack followed, `doStop`, `doMove` or `doFollow` given straight after was obeyed, and a group `BLUE` given later still held him.
- **In a fight it can be slower.** One ending of the first ten in the benchmark had not finished after a second. The prototype therefore waits as long as it takes.
- **Left to run out**, the engine sometimes turns the command into an `ATTACK` on the invisible object that marks the place, and he goes on firing there without end and ignores `doFollow`. That happened in 2 of 202 and about 5 of 92 lanes of plain Arma, and in 17 of 112 and about 27 of 92 with bCombat. Which part of bCombat makes it commoner was not found. The clean end stops it too.

### Orders and new enemies while it runs

- An order at three seconds was never carried out: he walked to his formation slot when the command ended. `currentCommand` goes on reading `Suppress` and `expectedDestination` `DoNotPlan`. The group event `CommandChanged` fired only for the group's own waypoint.
- A `STOP` or a walk that was under way before the command is replaced for good. A cover hold must be given its `STOP` again.
- An enemy who comes into view is ignored until the command ends. After the clean end the soldier fired on him within one to four seconds.

### The man at the other end

`Suppressed` events, the only sign of a near pass that the engine sends, in 15 s of one rifleman's fire at the remembered place:

| The enemy is behind | Close passes, plain Arma / bCombat |
| --- | --- |
| A tall hard wall | 0–1.7 |
| Reeds, 100 m | 17 / 48 |
| Reeds, 150 m | 3 / 29 |
| Reeds, 200 m | 5 / 1 |
| A low barrier, lying down | 17 / 16 (autorifleman 32 / 28) |

Fire at a remembered place can press a man behind a bush or a low wall. It does nothing to one behind a house.

### On a Headless Client

The same 30 lanes a side with every soldier local to a Headless Client behaved the same: the command was taken, ended cleanly in 13 of 13 lanes of each arm, and a `STOP` given afterwards held.

## Review of the fire-effect study

The study on `claude/fire_effect` was recounted from its raw logs with [separate code](probes/unseen_fire/README.md#the-review-of-the-fire-effect-study) before any of the above was built on.

- **Its rate cells reproduce**, all of them, and so do its two controls: rounds that strike his cover change nothing (1.00 to 1.09 of the control), and plain Arma keeps its rate until about 2.5 passes a second.
- **Its headline range is too narrow.** One pass a second left 0.22 to 0.55 of the control's rounds over 50 to 300 m in its own table, not 22 to 44 %. A single cell of eight lanes is good to about ±0.15.
- **Posture is the main cause of the lost rate, not the only one.** Five-second bins in which he lay hidden held 0.00 to 0.03 of the control's rounds. Bins in which he was up and exposed still held only 0.44 to 0.62.
- **It is a switch more than a dial.** At 175 m his share of the control was 0.32 to 0.37 anywhere from 2 to 20 passes in ten seconds, and stayed at 0.26 to 0.45 until about 12 s after the last pass. The first passes on a man nobody is firing at do nearly all of the work. More fire on one who is already taking some buys little.
- **Rate carries most of the loss of hits.** In the only case with hits counted (F1, 18 cells of four lanes, 50 to 200 m, each against its own control):

  | | Rounds | Hits per round | Hits | Part of the loss (log) that is rounds |
  | --- | --- | --- | --- | --- |
  | bCombat, behind a low barrier | 0.34 (0.30–0.38) | 0.66 (0.55–0.75) | 0.22 (0.17–0.28) | 72 % (65–79) |
  | Plain Arma, in the open | 0.98 (0.97–0.99) | 0.83 (0.77–0.89) | 0.81 (0.75–0.87) | 12 % (6–20) |

  Bracketed: 95 % bootstrap intervals. The two rows differ in cover as well as in build. What the lost accuracy consists of (bCombat's lowered `aimingAccuracy`, Arma's own suppression, firing on the move) is not separated.

- **What it did not test.** The enemies of the closed prototype were already taking 2.3 to 3.0 passes in ten seconds before a run at 170 m, and 3.5 to 4.2 at 90 m. By the result above, that is past the switch.

## Implications

- A soldier without a view can add fire, from his own knowledge, in a burst that bCombat can own. The plan on `claude/covering_fire_volume` (`docs/plans/covering_fire.md`, under “Second attempt”) carries a prototype that covers a squadmate's run with it.
- **It is seldom of use from where he sits.** In 12 whole fights 67 of 91 lines from a settled soldier to the place he remembered stopped within three metres of him, at his own cover, and none was closed to the eye alone. In 20 fights the prototype never fired one such burst.
- Any use has to check the locks, the line and the friendlies near it by itself, because the engine checks none of them. That includes the sweep from where the rifle points to the place: in the first two seconds a round may still go to his last target. It has to be short, because an order given meanwhile is lost.
- The gain can only be large against an enemy nobody is firing at yet, behind something that rounds pass through or over.

## Not settled

- The share of the range behind the 25 m limit, and the exact moment at which knowledge stops following a hidden man (between 1.5 and 2.5 s here).
- What makes the follow-up `ATTACK` commoner with bCombat.
- `setUnitCombatMode` on a soldier who changes machine in the frame or two of the clean end. He could be left holding fire. *Verify.*
- Broken ground. All lanes were on flat VR.
