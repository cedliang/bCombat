# The first seconds of contact

[Research queue](README.md#current-gameplay-investigations) · 23 December 2026 · Tested ref: branch `claude/first_contact` from `c1302e7` (master `c95a855`, bCombat 1.28, with harness fixes; nothing under `addons/` changed) · Arma 3 2.22.154089 Linux x64 dedicated, CBA 3.20.0.261124 · [Benchmark](../../tools/test_harness/bcombat_test.VR/bench/bench_first_contact.sqf) · [Trace reader](probes/first_contact/trace.py)

## Answer

**Most of the missing fire is two things, and only one of them is a fault.** The figures are rounds per soldier in the first 10 s, pooled over two same-build runs (40 or 32 trials of six soldiers per scene). In the scene closest to the hand-back's (a squad caught walking, a low barrier a few metres toward three riflemen at 200 m), Arma's soldiers fire 6.2 rounds and bCombat's 2.0.

1. **About 1.8 of those rounds are not Arma's.** The reference squad in the hand-back benchmark, and in `_plain` here, runs bCombat's own fallback danger FSM, which stops a soldier for 4 to 8 s when he could fire. Arma's soldiers run no danger FSM at all. With that one stop switched off (`_bare`), Arma fires 4.3. Plain Arma's lead over bCombat in the hand-back is about half reference artefact. The rest of this answer compares with `_bare`.
2. **About 2.4 rounds go to the cover move at first contact.** With Reactive Cover off, bCombat fires 4.4, the same as `_bare`. With it on, the squad starts 0.84 cover moves per soldier in the first 10 s. In 194 of 201 moves the soldier could already see an ambusher. A move lasts 3.7 s on average and yields 0.01 rounds. Behind a 0.78 m barrier, 71 of the 201 movers lose sight of every ambusher. Half the squad has fired its first round by 8.8 s, against 5.1 s with Reactive Cover off and 4.8 s for `_bare`.
3. **In the open, bCombat returns as much fire as Arma** (4.1 against 3.8 rounds; 170 against 155 over 60 s). bCombat soldiers detect the ambushers as fast as Arma's (median 4.0 s against 3.8 s). Neither perception, the fire task, nor a decision forbidding fire costs rounds.

**Whether the cover move pays depends on whether the squad can win the exchange.** Against ambushers who cannot be hurt, it does: hits taken over 60 s fall from 21 to 13 and deaths from 3.8 to 2.2 of 6. Against ambushers who can be killed, at 200 m it does not. With Reactive Cover on, the squad kills 1.6 of 3 ambushers in 60 s and clears the ambush in 11 of 32 trials. With it off, it kills 2.6 and clears 24 of 32, and loses no more men (0.9 against 1.4 dead, intervals overlapping). Both builds of the same-build control agree. **That is a fault:** a soldier who can see and shoot the man firing at him, from 200 m with nothing pinning him yet, leaves the fight to lie behind a low wall. At 80 m the move is neutral: the same kills (1.6 against 1.7) and the same losses (3.5 against 3.5). In smoke it costs nothing measurable.

A second, smaller gap is not about cover. bCombat soldiers who stand or lie still without a bCombat task, seeing an ambusher, fire under half as fast as Arma's in the same state (0.3 against 0.75 rounds a second at 200 m, mostly lying down). bCombat's own fire task makes up the difference at 200 m. At 80 m with killable ambushers this shows as a slower start (first round median 3.3 s against 2.3 s, 0.4 against 1.5 kills in 10 s) whether or not cover is on. In smoke Arma's soldiers keep firing at where the ambushers were (8.2 rounds blind in 10 s against 3.4) and kill more (2.8 against 1.8) for the same losses. This study did not trace why.

**What a player sees.** A squad caught walking at 200 m mostly breaks for the nearest low wall within a couple of seconds and is slow to answer: half the soldiers have fired by 8.8 s, against 4.8 s for Arma's. Several end up lying blind behind it while the enemy keeps firing. Against an enemy it could have beaten, the fight lasts longer and ends with ambushers still alive.

## Question and scope

The combat hand-back benchmark (branch `claude/combat_handback`, `docs/plans/combat_handback.md`, scene `lull_ambush`) caught a bCombat squad walking in AWARE with a second ambush. Its soldiers fired 63 rounds against plain Arma's 127 and hit 2.8 times against 6.3. Deaths were 3.7 against 4.35, within the noise. That plan left the cause untraced. This study asks what bCombat's soldiers do in the first ten seconds after a squad walking in AWARE on a MOVE waypoint is fired on by enemies it has not seen, where the missing fire goes, and whether what they get for it is worth it.

Out of scope: vehicles, group orders and anything the charter rules out. Production code was to change only if the traces showed a clear fault, behind an experimental setting.

## Method

### The scene

[`bench_first_contact`](../../tools/test_harness/bcombat_test.VR/bench/bench_first_contact.sqf) builds the scene in VR. A team leader, an autorifleman and four riflemen (NATO, default skill) walk north in WEDGE on a MOVE waypoint 1.4 km away, AWARE and YELLOW. After 8 s three CSAT riflemen appear at the given range, 35° right of the route, 6 m apart. They know the squad (`reveal` 4), the squad does not know them. They hold their ground (`disableAI "PATH"`), fight in COMBAT and RED with skill 0.3 and aiming accuracy 0.15, and keep firing for 60 s. Rounds that strike the squad count and can kill. The ambushers cannot be hurt except in the lethal scenes, so in most scenes returned fire can only suppress them, never end the ambush.

| Scene | What is there |
| --- | --- |
| `open_80`, `open_200` | Flat ground, nothing to hide behind within 40 m |
| `cover_80`, `cover_200` | As open, and when the ambush starts each soldier gets a concrete barrier (`Land_CncBarrier_F`) 6 m toward the ambushers and 1.5 m to the side |
| `hidden_120` | As cover, and a line of smoke 12 m in front of the ambushers, laid 5 s before they fire and renewed every 25 s. They cannot see the squad either, so each lays a scripted suppressive burst every 3–6 s at a living soldier |

The barrier is 2.62 m long, 0.36 m thick and **0.78 m high** (`boundingBoxReal`, logged by the benchmark). It covers a soldier lying behind it. A kneeling soldier's chest stays above it.

### Arms

| Suffix | The squad |
| --- | --- |
| none | bCombat, defaults |
| `_plain` | Arma's own soldiers: `bcombat_allowed_sides = [east]`, the hand-back benchmark's reference. bCombat's danger FSM override stays installed on every `CAManBase` and runs its fallback for soldiers outside its scope. That fallback stops a soldier for 4–8 s when he could fire (`Stop_to_fire`, `forceSpeed 0`) |
| `_bare` | As `_plain` with that stop switched off (`bcombat_fnc_danger_fallback_may_stop` returns false). Closer to Arma without the mod |
| `_lethal` | The ambushers can be killed |
| `_nocover` | bCombat with Reactive Cover Under Fire off (`bcombat_allow_cover` false): no cover moves and no ducking behind cover, everything else bCombat |

**Why `_bare`.** Arma's own soldiers run no scripted danger FSM: `CAManBase` sets `fsmDanger = "-"` in `characters_f` (unpacked from the server's `addons/characters_f.pbo`, `config.bin` line 1577 after derapification). Only civilians get `formationCDanger.fsm`. bCombat replaces `fsmDanger` for every soldier, so the reference squad in `_plain` runs bCombat's fallback, not Arma's behaviour. `_bare` removes the one fallback state that commands the soldier. The `Signal_enemy` gesture remains. A native arm with no mod loaded was not possible here because the trace uses the harness helpers, which need CBA.

The ambushers are CSAT, so they are bCombat soldiers in every arm and follow the same rules whichever squad they fight. In `_plain` and `_bare` the squad is outside bCombat's suppression effects (stance, aiming accuracy and spot distance) while its opponents are not.

### What was recorded

Every 0.25 s for the first 12 s, then every second, one line per soldier: stance, speed, current command, bCombat task, whether the cover hold owns his movement, the last cover decision, forced speed, danger state, behaviour, suppression, whether he can see an ambusher (`checkVisibility` VIEW from his eyes to the ambusher's aim point above 0.5), whether an ambusher could hit him (the harness's `BCB_isExposed`: a FIRE ray from the ambusher's eyes to a point 1.0 m above the ground, 0.35 m when prone), knowledge, rounds fired, rounds passing and rounds taken. Each round fired, passing (`Suppressed`), taking (`HitPart`) and each death is logged with its time. While a bCombat scene runs, pass-through wrappers log every task request (`bcombat_fnc_task_set`), cover decision (`bcombat_fnc_evasive_cover` with the scores), return-fire check and suppressive burst, and return the original result. At the end the soldier's [decision log](../../addons/main/lib/owner.sqf) is printed, kept to 80 entries for the scene. Times are seconds from the ambushers' first round.

The [reader](probes/first_contact/trace.py) splits each soldier's first ten seconds into one state per sample, in order of what governs him: dead, bCombat cover move, fire task, other task, the fallback's stop to fire, bCombat cover hold, walking (1 m/s or more), standing still. It counts the rounds fired in each state, separately for samples in which he could see an ambusher.

### Runs

Both runs compare `c1302e7` with a working tree whose addon is identical, so each is a same-build control and its two halves are pooled.

| Run | Command | Scenes | Trials per scene |
| --- | --- | --- | --- |
| `ab1-27e4cff26dd2` (pilot) | `ab --base c1302e7 --head . -k bench_first_contact -j 2` | the twelve `open`, `cover`, `hidden` and `_plain` scenes | 8 |
| `ab1-3ee993a5b749` | `ab --base c1302e7 --head . -k bench_first_contact --repeat 4 -j 8` | all 27 | 32 |

The original twelve scenes are pooled over both runs (40 trials, 240 soldiers). The rest have 32 trials (192 soldiers). Every container passed with no script errors and no fixture failures. Brackets are 95% bootstrap intervals over trials. Each figure below holds in both builds of the control unless it says otherwise. The noise between halves is large for squad totals at 60 s (for example 121 against 151 rounds in `open_80`), so only differences well outside it are claimed.

## Results

### Where the rounds go

Rounds fired per soldier in the first 10 s after the ambushers' first round, and the seconds spent in each state. *Sees* means a VIEW line from his eyes to an ambusher.

| Scene | Plain | Bare | bCombat, cover off | bCombat |
| --- | ---: | ---: | ---: | ---: |
| `cover_200` | 6.15 | 4.31 | 4.41 | 1.96 |
| `cover_80` | 10.78 | 6.97 | 7.10 | 5.61 |
| `hidden_120` | 9.65 | 5.61 | — | 4.38 |
| `open_200` | 5.28 | 3.83 | — | 4.05 |
| `cover_200_lethal` | — | 5.10 | 3.07 | 2.38 |
| `cover_80_lethal` | — | 8.66 | 6.28 | 4.64 |
| `hidden_120_lethal` | — | 9.17 | 3.96 | 3.77 |

`cover_200`, seconds and rounds per soldier over the first 10 s:

| State | bCombat | | cover off | | Bare | | Plain | |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| | s | rounds | s | rounds | s | rounds | s | rounds |
| Cover move | 2.65 | 0.01 | | | | | | |
| Cover hold | 2.32 | 0.41 | | | | | | |
| Fire task | 2.14 | 1.31 | 3.57 | 3.10 | | | | |
| Fallback stop to fire | | | | | | | 4.17 | 4.69 |
| Standing or lying still | 1.24 | 0.21 | 3.95 | 1.23 | 5.00 | 3.68 | 2.26 | 1.20 |
| Walking | 1.20 | 0.03 | 1.81 | 0.07 | 4.62 | 0.63 | 3.11 | 0.25 |
| Dead | 0.33 | | 0.53 | | 0.28 | | 0.34 | |

- **Plain against bare.** The fallback's stop to fire accounts for 4.2 s and 4.7 rounds of plain's 6.2. Without it Arma's soldiers stand or crouch and fire 3.7 rounds. The stop adds 1.8 rounds at 200 m, 3.8 at 80 m and 4.0 in smoke. The hand-back's plain reference carried the same stop.
- **Bare against bCombat with cover off.** The same rounds at 200 and 80 m (4.3 against 4.4, 7.0 against 7.1). bCombat's fire tasks fire 0.87 rounds a second while it runs, as fast as Arma's soldiers standing still at 200 m (0.74).
- **Cover off against cover on.** The cover move costs 2.6 s and the hold 2.3 s per soldier at 200 m, together 2.4 rounds. At 80 m the move takes 2.2 s and 1.5 rounds. In smoke the soldiers spend 4.3 s holding behind the barrier, 4.0 of it blind, and fire 2.7 rounds from there at where they think the ambushers are.
- **Nothing else forbids fire.** Fire tasks refused were 13 of 293 requests in `cover_200`. Forced speed appears only inside a cover move (20) and in the fire task's own stop to fire (0), never as a cap on a soldier who could fire. Of 827 return-fire checks, 420 found the target not visible.

### Time to first round

Quartiles of each soldier's first round, in seconds from the ambushers' first, and how many fired at all in the 74 s window:

| Scene | Plain | Bare | Cover off | bCombat |
| --- | --- | --- | --- | --- |
| `cover_200` | 2.8 / 4.0 / 5.1 (230 of 240) | 3.5 / 4.8 / 6.9 (180 of 192) | 3.5 / 5.1 / 9.1 (176 of 192) | 4.7 / 8.8 / 15.5 (224 of 240) |
| `cover_80` | 1.8 / 2.2 / 3.1 | 2.1 / 2.9 / 3.6 | 1.9 / 2.9 / 4.9 | 1.9 / 3.7 / 6.5 |
| `hidden_120` | 2.1 / 2.7 / 4.0 | 3.4 / 4.4 / 6.2 | — | 2.9 / 4.4 / 8.3 |
| `open_200` | 3.8 / 4.9 / 6.3 | 4.8 / 5.8 / 7.7 | — | 4.6 / 6.3 / 8.8 |
| `cover_80_lethal` | — | 1.6 / 2.3 / 3.3 | 2.4 / 3.3 / 5.3 | 1.9 / 4.2 / 6.9 |

Perception is not the delay. A soldier's knowledge of an ambusher reaches 4 at a median of 4.0 s (bCombat) and 3.8 s (bare) in `open_200`, 2.7 s and 2.9 s in `cover_200`, 1.2 s and 1.5 s in `cover_80`. bCombat's suppression lowers spot distance, but by the time a soldier knows the ambusher his suppression is still low (median 4 to 6).

### What a cover move buys in sight

Cover moves begun in the first 10 s. *Settled* is the first sample at least 1 s after the move ended. *Exposed* is the harness's FIRE ray from an ambusher to a point above the soldier.

| Scene | Moves (per soldier) | Saw an ambusher at the start | Exposed at the start | Settled, sees | Settled, exposed | Sees → blind | Fired again (median delay) | Travel, duration |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- | --- |
| `cover_200` | 201 (0.84) | 194 | 193 | 127 | 80 | 71 | 186 (3.4 s) | 5.7 m, 3.7 s |
| `cover_80` | 209 (0.87) | 205 | 204 | 105 | 86 | 102 | 152 (2.4 s) | 3.9 m, 2.8 s |
| `hidden_120` | 216 (0.90) | 155 | 203 | 12 | 99 | 143 | 174 (1.3 s) | 4.3 m, 2.9 s |
| `cover_200_lethal` | 174 (0.91) | 174 | 173 | 110 | 105 | 64 | 157 (4.4 s) | 5.0 m, 3.7 s |
| `cover_80_lethal` | 169 (0.88) | 168 | 168 | 81 | 72 | 87 | 108 (2.0 s) | 4.6 m, 3.3 s |

Almost every mover could already see and be seen. Afterwards about half were both blind and still exposed: kneeling, their chest stays above the 0.78 m barrier, and lying behind it they see nothing. At each soldier's first scored decision in the pilot, cover won 35 of 48 times at 200 m, 41 of 48 at 80 m and 44 of 48 in smoke. Typical scores were press 8 to 9 against cover 42 to 46. Press has no term for being able to fight from where the soldier stands: for a follower its score is about a quarter of the drive weights less the pressure penalty. Most moves carried the `evade` intent (35 of 44 in the pilot at 200 m).

### Does sheltering pay

Squad totals, pooled. Ambushers invulnerable:

| Scene | Rounds 30 s | Rounds 60 s | Hits 60 s | Hits taken 10 / 30 / 60 s, per soldier | Dead at 60 s, of 6 |
| --- | ---: | ---: | ---: | --- | ---: |
| `cover_200` | 46.6 | 95.4 | 9.2 | 0.53 / 1.26 / 2.16 | 2.2 [1.7, 2.7] |
| `cover_200_nocover` | 95.0 | 153.5 | 21.8 | 0.71 / 1.97 / 3.51 | 3.8 [3.2, 4.5] |
| `cover_200_bare` | 89.8 | 142.5 | 21.9 | 0.80 / 2.12 / 3.57 | 4.2 [3.7, 4.8] |
| `cover_80` | 82.3 | 111.2 | 21.1 | 1.75 / 2.91 / 3.98 | 4.8 [4.3, 5.2] |
| `cover_80_nocover` | 91.3 | 121.9 | 29.9 | 3.31 / 5.12 / 5.76 | 5.5 [5.1, 5.9] |
| `cover_80_bare` | 113.1 | 159.7 | 32.6 | 2.05 / 3.60 / 4.31 | 5.1 [4.6, 5.6] |
| `hidden_120` | 55.5 | 73.8 | 10.2 | 0.64 / 0.93 / 1.17 | 0.8 [0.6, 1.1] |
| `hidden_120_bare` | 101.3 | 158.1 | 25.0 | 1.44 / 2.22 / 3.14 | 3.4 [2.8, 4.0] |
| `open_200` | 105.6 | 170.1 | 21.0 | 0.87 / 2.20 / 3.85 | 3.2 [2.7, 3.8] |
| `open_200_bare` | 90.4 | 155.2 | 20.4 | 0.67 / 1.87 / 2.98 | 3.3 [2.6, 4.0] |

When the ambush cannot end, sheltering pays. At 200 m it cuts the hits taken by 40% and saves 1.6 soldiers of six in sixty seconds. At 80 m it saves 0.7. In smoke bCombat loses 0.8 soldiers against Arma's 3.4.

Ambushers killable (32 trials each):

| Scene | Ambushers killed by 10 / 30 / 60 s, of 3 | Cleared in 60 s | Dead at 30 / 60 s, of 6 | Hits taken 60 s, per soldier |
| --- | --- | ---: | --- | ---: |
| `cover_200_lethal` | 0.2 / 0.9 / 1.6 [1.2, 2.0] | 11 | 1.0 / 1.4 [0.9, 1.8] | 1.40 |
| `cover_200_lethal_nocover` | 0.1 / 1.6 / 2.6 [2.3, 2.8] | 24 | 0.8 / 0.9 [0.6, 1.2] | 1.17 |
| `cover_200_lethal_bare` | 0.2 / 1.6 / 2.2 [1.7, 2.6] | 20 | 1.8 / 2.3 [1.6, 3.0] | 1.98 |
| `cover_80_lethal` | 0.6 / 1.4 / 1.6 [1.2, 2.1] | 15 | 3.2 / 3.5 [2.8, 4.3] | 3.34 |
| `cover_80_lethal_nocover` | 0.4 / 1.5 / 1.7 [1.2, 2.2] | 15 | 3.3 / 3.5 [2.8, 4.3] | 4.61 |
| `cover_80_lethal_bare` | 1.5 / 2.3 / 2.4 [2.0, 2.8] | 25 | 2.5 / 2.5 [1.9, 3.2] | 2.32 |
| `hidden_120_lethal` | 0.2 / 1.5 / 1.8 [1.3, 2.2] | 14 | 0.8 / 0.8 [0.5, 1.1] | 0.88 |
| `hidden_120_lethal_nocover` | 0.2 / 1.2 / 1.6 [1.1, 2.0] | 12 | 1.0 / 1.0 [0.7, 1.3] | 1.54 |
| `hidden_120_lethal_bare` | 0.8 / 2.6 / 2.8 [2.5, 2.9] | 27 | 0.8 / 0.9 [0.5, 1.4] | 1.32 |
| `open_200_lethal` | 0.2 / 1.8 / 2.7 [2.4, 3.0] | 28 | 1.0 / 1.1 [0.7, 1.5] | 1.42 |
| `open_200_lethal_bare` | 0.2 / 2.1 / 2.6 [2.2, 2.9] | 27 | 1.5 / 1.8 [1.2, 2.4] | 1.64 |

- **At 200 m the cover move loses the exchange.** Without it the squad kills one more ambusher per ambush and clears more than twice as many, and loses no more soldiers. Kills hold in both builds (1.8 and 1.5 against 2.8 and 2.4). The lethal scene matters more than the invulnerable one for play: an ambush is usually a few men the squad can shoot.
- **At 80 m the move neither costs nor saves.** Kills, clears and deaths match. Hits taken fall from 4.6 to 3.3 per soldier with cover, but they no longer change who dies. Arma's own soldiers do better here than bCombat with or without cover: 1.5 kills in the first 10 s against 0.4 to 0.6, and one soldier fewer lost.
- **In smoke the move costs nothing measurable.** bCombat with and without cover match. Arma's soldiers kill more by firing at where the ambushers were.
- **In the open bCombat matches Arma** on kills and clears and loses 0.7 soldiers fewer (intervals overlap).
- **Hit rate per round** over 60 s is between 0.12 and 0.20 in every lethal arm, with no consistent difference between bCombat and Arma. The gaps are rounds, not accuracy.

### The gap that is not cover

With cover off, bCombat soldiers standing or lying still with sight of an ambusher and no bCombat task fire 0.32 rounds a second at 200 m (3.9 s, 1.2 rounds) against 0.75 for `_bare` (4.9 s, 3.7 rounds). Lying down makes up 3.1 s of bCombat's 3.9 s, against 1.3 s of 4.9 s for `_bare`, who mostly crouch. Restricted to samples in which the soldier knows the ambusher (knowledge 4), the rates are 0.53 and 0.90. At 80 m the same state fires 0.69 against 1.35 rounds a second. bCombat's fire task, which runs for about 3.5 s per soldier at 200 m and 4.5 s at 80 m, fires at Arma's standing rate. In smoke the gap is fire at remembered positions: 3.4 rounds blind in 10 s with cover off against 8.2 for `_bare`.

*Not traced:* why a bCombat soldier lying still fires more slowly than an Arma soldier crouching. Candidates are bCombat's suppression stance (prone under fire), its aiming-accuracy reduction under suppression, and the time the engine takes to aim from prone. None was isolated.

## Limits

- **One scene family.** VR flat ground, one barrier type per soldier, three riflemen at skill 0.3 holding still, default squad skill. Real terrain offers taller cover and folds in the ground, which would change what a move buys in sight. The ambushers never move, and their own reactions are bCombat's in every arm.
- **The squad never sees the ambush coming.** Every scene starts with the squad in AWARE, unaware. Contact Cover and the other pre-contact behaviours are not exercised.
- **Arma without bCombat was not run.** `_bare` is the nearest arm: Arma's soldiers inside a bCombat mission with bCombat's fallback FSM installed but its only commanding state switched off. The ambushers are bCombat in every arm, so in `_plain` and `_bare` the squad is outside bCombat's suppression effects while its opponents are not.
- **Hits taken are not wounds.** The squad's hits come from `HitPart` and include hits that did not kill. Deaths are the outcome that matters, and they are noisy at 32 trials (intervals of about ±0.5 soldiers).
- **Not traced:** why bCombat soldiers lying still fire more slowly than Arma's crouching, and why they fire less at remembered positions in smoke. *Verify* with a trace of `aimingAccuracy`, stance requests and the engine's target per sample.

## Recommendation

- **The hand-back's fire gap is not mainly its own.** Half of plain Arma's lead in `lull_ambush` is bCombat's fallback stop to fire, which Arma's soldiers do not have. Future references should switch it off (`bcombat_fnc_danger_fallback_may_stop = {false}`), as `_bare` does, or be labelled as including it.
- **The first-contact cover move is the fault to fix.** A soldier who can see and shoot the man firing at him from 200 m, before he is pinned, should weigh fighting back against moving. Today the comparison gives carrying on no credit for being able to fire, so any low cover wins.
- **Next study:** the slow fire of a bCombat soldier lying still without a task, and blind fire in smoke. Both cost kills at 80 m and in smoke with cover on or off.

## Reproduce

```sh
python3 tools/run_tests.py ab --base c1302e7 --head . -k bench_first_contact --repeat 4 -j 8
python3 docs/research/probes/first_contact/trace.py .hemttout/test/ab/<run_id> [--scenario cover_80] [--by-build]
python3 docs/research/probes/first_contact/trace.py .hemttout/test/ab/<run_id> --summary shots10,shots60,hits60,taken60,dead60
```

The A/B runner only provides the two copies. Both builds carry the same addon, so base against head is a same-build control. `--scenario` selects scenes by substring.
