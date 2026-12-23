# The first seconds of contact

[Research queue](README.md#current-gameplay-investigations) · 23 December 2026 · Tested ref: branch `claude/first_contact` from `c1302e7` (master `c95a855`, bCombat 1.28, with harness fixes; nothing under `addons/` changed) · Arma 3 2.22.154089 Linux x64 dedicated, CBA 3.20.0.261124 · [Benchmark](../../tools/test_harness/bcombat_test.VR/bench/bench_first_contact.sqf) · [Trace reader](probes/first_contact/trace.py)

## Answer

**Most of the missing fire is two things, and only one of them is a fault.** The figures are rounds per soldier in the first 10 s, pooled over two same-build runs at the harness's 30 server frames a second (40 or 32 trials of six soldiers per scene). In the scene closest to the hand-back's (a squad caught walking, a low barrier a few metres toward three riflemen at 200 m), Arma's soldiers fire 6.2 rounds and bCombat's 2.0.

1. **About 1.8 of those rounds are not Arma's.** The reference squad in the hand-back benchmark, and in `_plain` here, runs bCombat's own fallback danger FSM, which stops a soldier for 4 to 8 s when he could fire. Arma's soldiers run no danger FSM at all. With that one stop switched off (`_bare`), Arma fires 4.3. Part of the hand-back's gap is likely the same artefact (*inferred*: its scene was not rerun). At 60 fps the difference did not show. The rest of this answer compares with `_bare`.
2. **About 2.4 rounds go to the cover move at first contact.** With Reactive Cover off, bCombat fires 4.4, the same as `_bare`. With it on, the squad starts 0.84 cover moves per soldier in the first 10 s. In 194 of 201 moves the soldier had a line of sight to an ambusher, though fewer than half had yet placed one. A move lasts 3.7 s on average and yields 0.01 rounds. Behind a 0.78 m barrier, 71 of the 201 movers lose sight of every ambusher. Half the squad has fired its first round by 8.8 s, against 5.1 s with Reactive Cover off and 4.8 s for `_bare`.
3. **In the open, bCombat returns as much fire as Arma** (4.1 against 3.8 rounds; 170 against 155 over 60 s). bCombat soldiers detect the ambushers as fast as Arma's (median 4.0 s against 3.8 s). Neither perception, the fire task, nor a decision forbidding fire costs rounds.

**Whether the cover move pays depends on whether the squad can win the exchange.** Against ambushers who cannot be hurt, it does: with Reactive Cover on the squad takes 13 hits in 60 s against 21 with it off, and loses 2.2 soldiers of 6 against 3.8. Against ambushers who can be killed, at 200 m it costs fire for certain and kills probably, by an uncertain amount. Three bodies of evidence, [kept apart](#at-200-m-three-bodies-of-evidence), agree that Reactive Cover on kills fewer ambushers in 60 s, with no consistent difference in losses, but not on how many fewer: 0.97 [0.47, 1.44] fewer of 3 in the eight-server run (32 trials), 0.21 [−0.38, 0.79] in three two-server checks (24 trials) and 1.44 [0.69, 2.12] at 60 fps (16 trials). The kill gap is therefore somewhere between none and one ambusher; a [quiet-machine run](#open-checks) is the first open check. **The lost fire is a fault, but not in the first decision alone.** Most soldiers decide on the incoming rounds before they have placed the shooter, so moving to cover is a fair choice on what they perceive. The cost in fire runs on long after the move and holds in all three: between 10 and 30 s a soldier with Reactive Cover on spends 4.8 to 5.6 s lying blind behind the barrier and fires 5.9 to 6.3 rounds, against 9.6 to 11.3 with it off. At 80 m the move is neutral: the same kills (1.6 against 1.7) and the same losses (3.5 against 3.5). In smoke it costs no measurable kills.

A second, smaller gap is not about cover. bCombat soldiers who stand or lie still without a bCombat task, seeing an ambusher, fire under half as fast as Arma's in the same state (0.3 against 0.75 rounds a second at 200 m, mostly lying down). bCombat's own fire task makes up the difference at 200 m. At 80 m with killable ambushers this shows as a slower start (first round median 3.3 s against 2.3 s, 0.4 against 1.5 kills in 10 s) whether or not cover is on. In smoke Arma's soldiers keep firing at where the ambushers were and kill more (2.8 against 1.6 with cover off) for the same losses. The rounds behind that are load-sensitive: Arma's 8.2 blind rounds in 10 s against bCombat's 3.4 in the eight-server run, whose smoke scenes were short of CPU, but 7.6 against 5.9 with two servers, where kills were 3.0 against 2.0. This study did not trace why.

**What a player sees.** A squad caught walking at 200 m mostly breaks for the nearest low wall within a couple of seconds and is slow to answer: half the soldiers have fired by 8.8 s, against 4.8 s for Arma's. Several end up lying blind behind it while the enemy keeps firing. Against an enemy it could have beaten, the fight tends to last longer and end with ambushers still alive (by how much is the open question).

**The prototype did not help, and is not on this branch.** Two versions gave carrying on a value for being able to fire back from where the soldier stands, behind an experimental setting. Neither changed the fight beyond the noise of a same-build control in two A/B runs each: at the first decision the value was open for only 13 to 21 of 95 soldiers at 200 m. The patches are kept for the record ([prototype](#a-prototype-fight-back-before-cover)).

**At 60 frames a second the cover finding holds** (one run, 16 trials a scene): with killable ambushers at 200 m Reactive Cover on killed 1.4 of 3 against 2.8 off and lost 1.6 soldiers against 0.9. The fallback's extra fire in the reference did not show at 60, so item 1 may hold only at the harness's 30 fps ([60 fps check](#the-same-scenes-at-60-frames-a-second)). Everything else here ran at 30.1 to 30.2 fps.

**The smoke scenes cost the server over three cores, and bCombat is not why.** A squad lying behind its barrier, facing ambushers it cannot see through smoke, costs each server 3.1 to 3.2 cores, and Arma's own squad in the same scene costs 3.0 to 3.7. Without smoke the same squads cost about half a core. With eight servers at once that left the smoke scenes short of CPU, which is why their rounds-fired figures are quoted with a two-server check ([Runs](#runs)).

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

Every run compares `c1302e7` with a working tree whose addon is identical, so each is a same-build control and its two halves are pooled.

| Run | Command | Scenes | Trials per scene |
| --- | --- | --- | --- |
| `ab1-27e4cff26dd2` (pilot) | `ab --base c1302e7 --head . -k bench_first_contact -j 2` | the twelve `open`, `cover`, `hidden` and `_plain` scenes | 8 |
| `ab1-3ee993a5b749` | `ab --base c1302e7 --head . -k bench_first_contact --repeat 4 -j 8` | all 27 | 32 |
| `ab1-95b436557ed3` | `ab --base c1302e7 --head . -k bench_first_contact --scenario hidden_120,cover_200_lethal -j 2` | the six smoke scenes and the three `cover_200_lethal` scenes, two servers, machine shared | 8 |
| `ab1-facf9c44e9e6` | `ab --base c1302e7 --head . -k bench_first_contact --scenario cover_200_lethal -j 2` | the three `cover_200_lethal` scenes, two servers, machine shared (`PERF` 30.1 fps, minima 20.4 and 22.7) | 8 |
| `ab1-76a101f0976e` | the same | the same (`PERF` 30.1 fps, minima 21.7 and 17.9) | 8 |

**Frame rate.** Every mission in these runs averaged 30.1 to 30.2 server frames a second (the benchmark's `PERF` line; minima 12 to 21), because a dedicated server with no client is capped at 30 by default (`idleFPSLimit`). Real servers run faster, so the [60 fps check](#the-same-scenes-at-60-frames-a-second) repeats the headline scenes once. Figures at the two rates are never pooled. The two-server run shared the machine with three other agents' runs (load average about 9). Its `PERF` lines (30.2 fps, minima 18.5 and 12.0, lowest sim/real ratio 0.93) match the pilot's, which had the machine to itself (30.1 and 30.2, minima 18.2 and 18.5, ratio 0.93 and 0.94).

**The smoke scenes cost each server over three cores, whoever the squad is.** Every shard plays the scenes in the same order at the same moment, so in the eight-server run all eight servers played each smoke scene together. During the last smoke scene of a later eight-server run (`hidden_120_lethal_fix`, prototype runs below) the machine's monitor saw 26 of 32 CPUs busy, about 3.3 per server, with 34% of CPU time spent waiting. The smoke scenes were therefore run again with two servers (`ab1-95b436557ed3`, 8 trials per scene, with the three `cover_200_lethal` scenes as a reference without smoke), sampling `docker stats` every 5 s. Cores per server over the middle 60 s of each scene, mean of the two servers:

| Scene | bCombat squad | Arma's squad (`_plain`, `_bare`) |
| --- | --- | --- |
| Smoke, invulnerable ambushers | 3.2 (`hidden_120`) | 3.7 (`_plain`), 3.3 (`_bare`) |
| Smoke, killable ambushers | 3.1 (`hidden_120_lethal`), 3.2 (`_nocover`) | 3.0 (`_lethal_bare`) |
| No smoke, killable ambushers, 200 m | 0.6 (`cover_200_lethal`), 0.4 (`_nocover`) | 0.5 (`_lethal_bare`) |

A squad lying behind its barrier, facing ambushers it cannot see through smoke, costs the server over three cores, but bCombat's squad is not the cause: Arma's own squad in the same scene costs as much, and both cost about half a core in the scene without smoke. What the smoke scenes add is the smoke itself, renewed every 25 s, ambushers who cannot see the squad, and the benchmark's scripted bursts from them. The ambushers are bCombat in every arm. That the cores go to the engine's handling of smoke is *inferred*, not isolated (*verify* with a smoke-only scene and with the ambushers outside bCombat).

The mission-wide `PERF` line cannot separate scenes, but the trace's own sampler shows the load per scene ([`cadence.py`](probes/first_contact/cadence.py)): it sleeps 0.25 s and resumes on the next frame the scheduler gives it, so its interval grows when frames or scheduled scripts slow. Mean interval in the first 12 s of each trial:

| Run | Smoke scenes | Other scenes |
| --- | --- | --- |
| Pilot, 2 servers, machine to itself | 0.291 (bCombat), 0.301 (`_plain`) | 0.268–0.296 |
| 8 servers | 0.320–0.339, all six arms | 0.270–0.303 |
| 2 servers, machine shared (`ab1-95b436557ed3`) | 0.302–0.342 | 0.276–0.303 |
| 60 fps check, 8 servers | not run | 0.260–0.272 |

The smoke findings below come from the eight-server run. At two servers they mostly hold: ambushers killed in 60 s were 1.8 [1.2, 2.4] with cover on, 2.0 [1.0, 2.8] with it off and 3.0 for `_bare`, against 1.8, 1.6 and 2.8 at eight. The exception is rounds: with cover off the squad fired 36 [31, 42] rounds in the first 10 s at two servers against 24 [18, 29] at eight, so the smoke claim below is limited to kills and losses. The invulnerable smoke scenes agree within their intervals across all three runs (pilot, eight servers, two servers shared).

The original twelve scenes are pooled over the first two runs (40 trials, 240 soldiers). The rest have 32 trials (192 soldiers). The two-server checks are reported on their own and pooled only where stated. Every container passed with no script errors and no fixture failures. Brackets are 95% bootstrap intervals over trials. Each figure below holds in both builds of the control unless it says otherwise. The noise between halves is large for squad totals at 60 s (for example 121 against 151 rounds in `open_80`), so only differences well outside it are claimed.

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
- **Bare against bCombat with cover off.** The same rounds at 200 and 80 m (4.3 against 4.4, 7.0 against 7.1). bCombat's fire tasks fire 0.87 rounds a second while they run, as fast as Arma's soldiers standing still at 200 m (0.74).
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

| Scene | Moves (per soldier) | Line of sight at the start | Exposed at the start | Settled, line of sight | Settled, exposed | Lost line of sight | Fired again (median delay) | Travel, duration |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- | --- |
| `cover_200` | 201 (0.84) | 194 | 193 | 127 | 80 | 71 | 186 (3.4 s) | 5.7 m, 3.7 s |
| `cover_80` | 209 (0.87) | 205 | 204 | 105 | 86 | 102 | 152 (2.4 s) | 3.9 m, 2.8 s |
| `hidden_120` | 216 (0.90) | 155 | 203 | 12 | 99 | 143 | 174 (1.3 s) | 4.3 m, 2.9 s |
| `cover_200_lethal` | 174 (0.91) | 174 | 173 | 110 | 105 | 64 | 157 (4.4 s) | 5.0 m, 3.7 s |
| `cover_80_lethal` | 169 (0.88) | 168 | 168 | 81 | 72 | 87 | 108 (2.0 s) | 4.6 m, 3.3 s |

Almost every mover had a line of sight to an ambusher and could be hit. Afterwards 74 of 201 at 200 m and 104 of 209 at 80 m had no line of sight, while 80 and 86 could still be hit. In the pilot's stance samples a soldier kneeling behind the barrier was always exposed, and one lying behind it either saw nothing or was exposed as before.

A line of sight is not a sighting. A soldier's first scored cover decision comes at a median of 2.4 s at 200 m (quartiles 1.2 and 4.2 s), 2.1 s at 80 m and 1.2 s in smoke. By then 104 of 238 soldiers at 200 m knew an ambusher at knowledge 4, 143 of 240 at 80 m and 66 of 240 in smoke. The rest decided on the incoming rounds alone. At each soldier's first scored decision in the pilot, cover won 35 of 48 times at 200 m, 41 of 48 at 80 m and 44 of 48 in smoke. Typical scores were press 8 to 9 against cover 42 to 46. Press has no term for being able to fight from where the soldier stands: for a follower its score is about a quarter of the drive weights less the pressure penalty. Most moves carried the `evade` intent (35 of 44 in the pilot at 200 m).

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

- **At 200 m the cover move costs fire, and probably kills.** In this run, without it the squad kills one more ambusher per ambush and clears more than twice as many, and loses no more soldiers. Kills hold in both builds (1.8 and 1.5 against 2.8 and 2.4). Two-server checks found a smaller gap; see [the three bodies of evidence](#at-200-m-three-bodies-of-evidence) below.
- **At 80 m the move neither costs nor saves.** Kills, clears and deaths match. Hits taken fall from 4.6 to 3.3 per soldier with cover, but they no longer change who dies. Arma's own soldiers do better here than bCombat with or without cover: 1.5 kills in the first 10 s against 0.4 to 0.6, and one soldier fewer lost.
- **In smoke the move costs no measurable kills or losses.** bCombat with and without cover match, here and in the two-server rerun (see [Runs](#runs); rounds fired did not agree between the two). Arma's soldiers kill more by firing at where the ambushers were.
- **In the open bCombat matches Arma** on kills and clears and loses 0.7 soldiers fewer (intervals overlap).
- **The cost runs on after the move.** From 10 to 30 s (`ab1-3ee993a5b749`, 192 soldiers each):

  | Seconds and rounds per soldier, 10–30 s | `cover_200_lethal` | | `cover_200_lethal_nocover` | |
  | --- | ---: | ---: | ---: | ---: |
  | Cover hold, no line of sight | 5.55 s | 0.48 | | |
  | Cover hold, line of sight | 2.01 s | 0.95 | | |
  | Further cover moves | 1.90 s | 0.06 | | |
  | Fire task | 6.03 s | 3.85 | 6.62 s | 5.25 |
  | Standing or lying still | 1.60 s | 0.58 | 10.21 s | 4.24 |
  | Rounds in all | | 5.94 | | 9.64 |

- **Hit rate per round** over 60 s is between 0.12 and 0.20 in every lethal arm, with no consistent difference between bCombat and Arma. The gaps are rounds, not accuracy.

#### At 200 m: three bodies of evidence

The lethal 200 m scene was run under three conditions. They are kept apart because the conditions differ, not pooled. Every run is a same-build control at the tested ref, with no script errors.

| | Eight servers, 30 fps | Two servers, 30 fps | Eight servers, 60 fps |
| --- | --- | --- | --- |
| Runs | `ab1-3ee993a5b749` (all 27 scenes, machine to itself) | `ab1-95b436557ed3`, `ab1-facf9c44e9e6`, `ab1-76a101f0976e` (machine shared with other agents' runs) | `ab1-738acb18329c` (the seven `cover_200` scenes, machine to itself) |
| Trials per arm | 32 | 24 (8 + 8 + 8) | 16 |
| `PERF` fps / fpsmin / ratiomin per mission | 30.1 / 12.3–16.4 / 0.92–0.94 | 30.1–30.2 / 12.0–22.7 / 0.92–0.93 | 62.0–62.2 / 25.0–40.0 / 0.92 |
| Sampler interval, `cover_200_lethal` | 0.280 s | 0.281–0.295 s | 0.272 s (floor 0.258 at 60) |
| Killed of 3 in 60 s, on / off | 1.6 / 2.6 | 2.2 / 2.4 | 1.4 / 2.8 |
| Gap, off − on | 0.97 [0.47, 1.44] | 0.21 [−0.38, 0.79] | 1.44 [0.69, 2.12] |
| Cleared, on / off | 11 / 24 of 32 | 14 / 17 of 24 | 5 / 15 of 16 |
| Dead of 6 in 60 s, on / off | 1.4 / 0.9 | 1.1 / 1.5 | 1.6 / 0.9 |
| Squad rounds in 10 s, on / off | 14.2 / 18.4 | 13.7 / 23.0 | 16.3 / 23.6 |
| 10–30 s: blind hold; rounds per soldier on / off | 5.6 s; 5.9 / 9.6 | 4.9 s; 6.3 / 10.3 | 4.8 s; 5.9 / 11.3 |

The two-server checks one by one: 2.6 against 2.1, 1.9 against 2.4 and 2.1 against 2.8 killed. The missions of `ab1-95b436557ed3` also played the smoke scenes, which set its fpsmin of 12.0; the others played only these three scenes.

- **Certain in all three:** the early cost in fire (4 to 9 fewer squad rounds in 10 s), the blind hold from 10 to 30 s, and fewer rounds over that window. Losses show no consistent difference (dead with cover on against off: 1.4 / 0.9, 1.1 / 1.5, 1.6 / 0.9).
- **Uncertain: the size of the kill gap.** I would not trust any one of the three for it. The eight-server run has the most trials, and the sampler shows its 200 m scenes were not short of CPU (0.280 s, against 0.281 to 0.295 at two servers): its low fpsmin comes from the smoke scenes in the same missions. The two-server checks shared the machine with other agents' runs, though their `PERF` lines match the machine-alone pilot's. The 60 fps repeat is the cleanest single run, but it has the fewest trials and a different frame rate. Nothing measured shows the 30 fps runs distorted, and the two 30 fps intervals overlap (0.47 to 0.79), so the difference between them may be sampling noise. State the gap as between none and one ambusher until the [quiet-machine run](#open-checks).


### The gap that is not cover

With cover off, bCombat soldiers standing or lying still with sight of an ambusher and no bCombat task fire 0.32 rounds a second at 200 m (3.9 s, 1.2 rounds) against 0.75 for `_bare` (4.9 s, 3.7 rounds). Lying down makes up 3.1 s of bCombat's 3.9 s, against 1.3 s of 4.9 s for `_bare`, who mostly crouch. Restricted to samples in which the soldier knows the ambusher (knowledge 4), the rates are 0.53 and 0.90. At 80 m the same state fires 0.69 against 1.35 rounds a second. bCombat's fire task, which runs for about 3.5 s per soldier at 200 m and 4.5 s at 80 m, fires at Arma's standing rate. In smoke the gap is fire at remembered positions: 3.4 rounds blind in 10 s with cover off against 8.2 for `_bare`. With two servers that gap shrank to 5.9 against 7.6 (8 trials), so most of it may come from the eight-server run's shortage of CPU in the smoke scenes (see [Runs](#runs)).

*Not traced:* why a bCombat soldier lying still fires more slowly than an Arma soldier crouching. Candidates are bCombat's suppression stance (prone under fire), its aiming-accuracy reduction under suppression, and the time the engine takes to aim from prone. None was isolated.

### The same scenes at 60 frames a second

The seven `cover_200` scenes ran once more with the server's cap raised to 60 (`idleFPSLimit = 60` in an uncommitted copy of the harness's `server.cfg`, branch tip `f84d2dc`): `ab1-738acb18329c`, `ab --base c1302e7 --head . -k bench_first_contact --scenario cover_200 --repeat 2 -j 8`, 16 trials per scene, both sides the same addon. Every mission averaged 62.0 to 62.2 frames a second (minima 25 to 40). No script errors.

| 60 fps, 16 trials | Rounds per soldier, first 10 s | First round, median | Squad rounds 60 s | Killed of 3, 60 s | Cleared | Dead of 6, 60 s |
| --- | ---: | ---: | ---: | --- | ---: | --- |
| `cover_200` | 2.06 | 8.7 s | 94.0 | | | 2.2 |
| `cover_200_nocover` | 3.92 | 5.4 s | 160.8 | | | 3.2 |
| `cover_200_bare` | 4.80 | 4.8 s | 145.9 | | | 5.1 |
| `cover_200_plain` | 4.49 | 5.1 s | 140.1 | | | 4.7 |
| `cover_200_lethal` | 2.72 | 7.2 s | 97.6 | 1.4 [0.8, 2.0] | 5 of 16 | 1.6 [0.8, 2.4] |
| `cover_200_lethal_nocover` | 3.94 | 5.7 s | 107.6 | 2.8 [2.4, 3.0] | 15 of 16 | 0.9 [0.4, 1.6] |
| `cover_200_lethal_bare` | 4.26 | 5.4 s | 93.5 | 2.5 [2.1, 2.9] | 11 of 16 | 2.4 [1.6, 3.4] |

- **The cover move's cost holds at 60.** A move took 4.2 s on average and yielded no rounds. Against killable ambushers Reactive Cover on killed half as many as off and cleared a third as often, with no fewer dead. Against invulnerable ones it again cut deaths (2.2 against 3.2).
- **The fallback's extra fire did not show at 60.** Plain and bare fired the same in the first 10 s (squad 26.9 [20.3, 32.8] against 28.8 [23.9, 33.7] rounds; at 30 fps 36.9 [33.5, 39.8] against 25.8 [21.3, 30.3]). The stop ran 3.2 s per soldier instead of 4.2 s and its soldiers fired later. The reference artefact may depend on the frame rate. *Verify* with more than one run.

### A prototype: fight back before cover

The cover comparison gives carrying on (`press`) no credit for being able to fire from where the soldier stands. The prototype added one term to press, behind an experimental setting (**Experimental: Fight Back Before Cover**, `bcombat_cover_fight_from_here`, off by default), worth as much as low hard cover (45) while the soldier is unsuppressed and fading to nothing as pressure reaches 1. A hit, hold fire, a mission fire lock, no ammunition or a shooter out of range closes it. No command was added: when press wins, the existing return-fire check fires as before. The `_fix` scenes switch the setting on in the head build only, so in an A/B run against `c1302e7` the base side is default bCombat on the same scenes.

**First version: a sighting within the last second.** The term needed `bcombat_fnc_sight_fix` (a personal sighting no older than 1 s) and a VIEW line from the soldier's eyes to where he saw the shooter. Two A/B runs (`ab1-0f915b173b39`, `ab1-de5aa5f23839`, `--scenario _fix --repeat 4`, 16 trials per side each) and a same-build control on the same scenes (`ab1-d97f0124a23d`, `c1302e7` against `a287827`, identical mounted addon bytes) gave **no change outside the control**. In `cover_200_lethal_fix` the ambushers killed in 60 s were 1.8 against 1.4 and 1.6 against 1.4 (base against setting on), the control's two sides 1.9 and 1.7. Of the analyzer's changes that held in both runs, deaths in `cover_200_fix` (−0.6) and the first round (+0.4 s) moved less than between the control's identical sides (+0.6, +0.8 s). Soldiers firing in the first 10 s fell by 0.4 against 0.25 in the control, slightly beyond it and the wrong way for the intended effect.

The term rarely opened when it mattered. At each soldier's first scored decision at 200 m it was open for 13 to 14 of 94 soldiers, and cover still won for 73 to 79. A soldier fired on from 200 m seldom has a sighting less than a second old when his first decision comes, and by the time he has one he is already moving or holding, where staying (65) outscores press with the term (about 53).

**Second version: the evidence of aimed return fire.** The term then opened on what `bcombat_fnc_react_return_fire` already needs for aimed return fire: the shooter visible (`bcombat_fnc_is_visible`) and his position known to within 2 m (`bcombat_fnc_knprec`). Two more A/B runs (`ab1-b129ba1d7576`, `ab1-81bcc75746c0`, same scenes and sizes) against the same control:

| Δ setting on − base (run 1, run 2) | `cover_200_lethal_fix` | `cover_200_fix` | Control's identical sides, lethal / invulnerable |
| --- | --- | --- | --- |
| Rounds, first 10 s | +6.3, +4.1 | −4.8, −6.8 | −3.1 / −1.3 |
| Rounds, first 30 s | +10.3, +15.6 | −8.1, −14.5 | −11.3 / −1.1 |
| Rounds, 60 s | +15.5, +0.7 | −18.1, −23.2 | — / +16.6 |
| Ambushers killed, 60 s | +0.31, +0.50 | | −0.25 / |
| Hits taken, 60 s | +0.9, −1.4 | +4.4, +0.3 | — / +2.7 |
| Dead, 60 s | +0.12, −0.06 | +0.6, +0.2 | +0.31 / +0.56 |

The term opened at the first decision for 17 to 21 of 95 soldiers at 200 m. Cover still won for 71 to 73. **The changes are no larger than the noise.** The first 10 s of the two scenes are the same fight, since almost no ambusher dies before 10 s (0.03 to 0.09 kills), yet the rounds fired in them moved by +5 in one scene and −6 in the other, consistently across both runs. That is the size of the difference between two 16-trial sides. The kills gained in the lethal scene (+0.3 and +0.5, against the control's 0.25) close at most two fifths of the gap to Reactive Cover off (2.6). Both versions passed their guard test alone and in ten copies. Neither is on this branch. The two commits are kept as [patches](probes/first_contact/prototype/) with the benchmark scenes that use them.

A one-term change to the first decision cannot fix this. Most soldiers make that decision before they have placed the shooter, so a rule that uses only what they perceive has nothing to act on. Most of the cost comes later, in the blind hold behind a barrier too low to fight from.

## Review, 23 December 2026: plan of the arms runs

*Written before the runs it describes. Build under test: v1.29 (`67a037c`), unmodified.* The review of this study found that no arm of it is plain Arma, that its scenes always run in the same order on the same ground, and that its "standing still" state leaves out the time a bCombat soldier spends in a fire task. The [arms probe](probes/first_contact/arms/run.py) repeats the `cover_200` scene with those three faults removed.

**Design.** Every mission fights four waves of nine squads on nine fields 2.9 km apart. Each field holds one squad of one arm, and the arms rotate over fields and waves, so load, time and ground are shared. The ambushers are Arma's own soldiers (`fsmDanger "-"`, outside bCombat's allowed groups) in every arm, held in place, not killable. bCombat runs at its shipped defaults, in particular 1.5 s bursts instead of the 0.2 s the benchmark missions force. The unit is the squad. Arms are compared inside a mission, and standard errors are those of the per-mission differences. The main measure is **rounds per soldier in the 10 s after the ambushers' first round**.

| Run | Missions | Arms |
| --- | --- | --- |
| Set A, 30 and 60 fps | 24 mixed, 8 with no mod loaded, 8 with `bcombat_enable` off from the start | N (Arma's danger handling), X (outside bCombat's scope), XB (X without the fallback's stop), FAR (beyond the detail distance), B (bCombat), B with 0.2 s bursts |
| Set C, 30 and 60 fps, Reactive Cover off | 40 mixed | B, N, XB and B with one thing cut out: suppressed skill, stance requests, fire tasks and bursts, the switch to COMBAT, the suppression level, and all of them; B with 0.2 s bursts |

**What counts.**

1. *The instrument is sound* if N squads inside mixed missions match the missions with no mod loaded, and X squads match the missions with the setting off: within 2 standard errors, each no larger than 0.35 rounds. If N does not match, only the missions with no mod loaded stand for Arma.
2. *"Switched off is not Arma" is confirmed* if X differs from N by 3 standard errors or more at both frame rates. The fallback's stop is named as the cause only if taking it out (XB) returns at least three quarters of the difference.
3. *The gap at rest.* The gap is N − B with Reactive Cover off. A cut explains part of it if it gives back rounds by 2.5 standard errors or more at both frame rates; its share is (cut − B) / (N − B). What the arm with everything cut does not give back is unexplained by these causes. If the gap itself is below 3 standard errors, there is nothing to share out and the study's item is withdrawn.
4. A mission below 28 or 55 fps, or slower than 0.97 of real time, is run again.

**Added after set A and set C at 30 fps, before the runs it describes.** Those two runs say that Reactive Cover and bCombat's own drop to the ground each cost rounds in the first ten seconds. Whether that buys anything is a separate question, which needs ambushers who can be killed.

| Run | Missions | Arms |
| --- | --- | --- |
| `cover_200_lethal`, 60 s, 30 and 60 fps | 40 mixed, three waves | B and B with the Reactive Cover setting off for that squad alone, B without stance requests, B with neither, N, XB |
| `hidden_120` (smoke), 20 s, 30 fps, two servers | as many as fit in 40 minutes | B, B with 0.2 s bursts, N |

5. *Reactive Cover costs kills* if B kills fewer ambushers in 60 s than B with it off by 3 standard errors or more at both frame rates. It *buys lives* if fewer of B's soldiers die by the same standard. The size is quoted with its 95% interval. The same rule is applied to the stance requests.
6. *The 0.2 s burst matters* if rounds fired while no enemy is in sight, or close passes and suppression at the ambushers, differ between B and B with 0.2 s bursts by 2.5 standard errors or more.

**Added after the first smoke run, before the run it describes.** That run shows the largest gap of all where nobody can be seen: in 20 s Arma's soldiers fire 14 rounds each through the smoke and bCombat's 6, and lying down explains only part of it. One more run says what does, because rounds fired at an enemy out of sight matter to other work.

| Run | Missions | Arms |
| --- | --- | --- |
| `hidden_120`, 20 s, 30 fps, two servers | 14 mixed, six waves of six fields | N, B, B with Reactive Cover off, and that with one thing more cut: stance requests, fire tasks and bursts, the switch to COMBAT, 0.2 s bursts; everything cut |

7. *Rounds out of sight.* The gap is N − B in rounds fired with no enemy in sight, in 10 and in 20 s. A cut explains part of it if it gives back rounds by 2.5 standard errors or more against the arm it was cut from. One frame rate, so a cause named here is a lead to check and not a finding to build on.

By rule 4, the seven missions of set C at 60 fps that averaged under 55 fps (46 to 53, while other runs shared the machine) are run again on two servers and replaced.

## Limits

- **One scene family.** VR flat ground, one barrier type per soldier, three riflemen at skill 0.3 holding still, default squad skill. Real terrain offers taller cover and folds in the ground, which would change what a move buys in sight. The ambushers never move, and their own reactions are bCombat's in every arm.
- **30 frames a second.** All runs but one ran at the harness's no-client cap. The 60 fps check is one run of the 200 m scenes with 16 trials each.
- **Load.** The main run had eight servers play each scene at the same moment. For the smoke scenes that was over three cores per server and most of the machine, and the smoke results that depend on rounds fired changed with two servers. The 200 m scenes cost about half a core per server and their sampler shows no shortage, yet their kill gap was 0.21 in 24 two-server trials against 0.97 in 32 eight-server ones. Whether that is noise or a dependence on load is open ([open checks](#open-checks)).
- **The squad never sees the ambush coming.** Every scene starts with the squad in AWARE, unaware. Contact Cover and the other pre-contact behaviours are not exercised.
- **Arma without bCombat was not run.** `_bare` is the nearest arm: Arma's soldiers inside a bCombat mission with bCombat's fallback FSM installed but its only commanding state switched off. The ambushers are bCombat in every arm, so in `_plain` and `_bare` the squad is outside bCombat's suppression effects while its opponents are not.
- **Hits taken are not wounds.** The squad's hits come from `HitPart` and include hits that did not kill. Deaths are the outcome that matters, and they are noisy at 32 trials (intervals of about ±0.5 soldiers).
- **Not traced:** why bCombat soldiers lying still fire more slowly than Arma's crouching, and why they fire less at remembered positions in smoke. *Verify* with a trace of `aimingAccuracy`, stance requests and the engine's target per sample.

## Recommendation

- **Correct the reference.** Plain Arma's squad in these scenes, and in the hand-back benchmark, runs bCombat's fallback stop to fire, which Arma's own soldiers do not have. Here it accounts for 1.8 of plain's 4.2-round lead per soldier in the first 10 s at 200 m and 3.8 of 5.2 at 80 m, and for 16 of 63 squad rounds over 60 s at 200 m. The hand-back's `lull_ambush` reference carried the same stop, so part of its gap is the same artefact (*inferred*, not rerun). At 60 fps the extra fire did not show (one run), so the size of the artefact may depend on the frame rate. Future references should switch the stop off (`bcombat_fnc_danger_fallback_may_stop = {false}`), as `_bare` does, or say that they include it.
- **Look at the hold, not the first decision.** At 200 m most of the cover move's cost comes in the 20 s after it, lying blind behind a barrier too low to fight from. A change to the first decision has little to act on, because most soldiers have not placed the shooter when they make it, and the prototype confirmed that. The next question is why a soldier holding behind a 0.78 m barrier, with the shooter placed and visible from a kneel, stays down. Candidates are the stance under suppression, the stay bonus and the rules studied in [participation from cover](cover_participation.md). The lethal 200 m scene and its `_nocover` arm here are a ready benchmark for it.
- **Next study:** the slow fire of a bCombat soldier lying still without a task, and blind fire in smoke. Both cost kills at 80 m and in smoke with cover on or off. Run the smoke scenes with two servers: at eight they are short of CPU and the blind-fire gap shrinks without the shortage.

## Open checks

1. **Is the 200 m kill gap real, and how large?** On a quiet machine (no other agent's runs), from this branch:

   ```sh
   python3 tools/run_tests.py ab --base c1302e7 --head . -k bench_first_contact --scenario cover_200_lethal --repeat 4 -j 4
   ```

   Four servers at once, eight missions of three scenes, about 11 minutes, 32 trials per arm (16 per build). Read it with `trace.py <run> --summary kills60,shots10,dead60` and check `PERF` and `cadence.py` beside it.
   - **The gap is real** if `cover_200_lethal_nocover` kills at least 0.5 more of 3 than `cover_200_lethal` in 60 s, the bootstrap interval of the difference excludes zero, and both builds show it. The eight-server figure (0.97) then stands as the estimate, and the hold behind the barrier is worth a design study.
   - **The gap depends on conditions** if the difference is 0.3 or less with an interval including zero, while the early cost in rounds (about 5 fewer squad rounds in 10 s) remains. To tell load from run size, repeat the same command with `-j 8`, still on a quiet machine. A gap that returns there and not at four servers is load. A gap that stays small at eight is noise in the first run. In either case quote the kill cost as unproven and keep only the cost in fire.
   - Anything between 0.3 and 0.5 needs a second run of the same command before any claim.
2. **The fallback's extra fire at 60 fps.** One run showed none. *Verify* with a second 60 fps run of the `cover_200` scenes.
3. **What the smoke scenes' cores go to.** *Verify* with a smoke-only scene and with the ambushers outside bCombat, two servers.

## Reproduce

The full benchmark is 27 scenes of 74 s each in every mission. The runs here used `--repeat 4 -j 8`, eight servers at once. On a shared machine run it in parts with at most four, for example `--scenario cover_200 --repeat 2 -j 4` (two missions per build, 16 trials per scene), and repeat that run for more trials. The smoke scenes cost each server over three cores (see [Runs](#runs)), so give them their own run with two servers.

```sh
python3 tools/run_tests.py ab --base c1302e7 --head . -k bench_first_contact --scenario cover_200 --repeat 2 -j 4
python3 docs/research/probes/first_contact/trace.py .hemttout/test/ab/<run_id> [--scenario cover_80] [--by-build]
python3 docs/research/probes/first_contact/trace.py .hemttout/test/ab/<run_id> --summary shots10,shots60,hits60,taken60,dead60
python3 docs/research/probes/first_contact/cadence.py .hemttout/test/ab/<run_id>   # load per scene
```

The A/B runner only provides the two copies. Both builds carry the same addon, so base against head is a same-build control. `--scenario` selects scenes by substring.

To replay a prototype, apply its patches to the benchmark commit in a scratch worktree. The first patch adds the setting, the guard test `test_cover_fight_here` and the `_fix` scenes; the second changes the gate.

```sh
git worktree add --detach ../fight_back a287827 && cd ../fight_back
git am <this checkout>/docs/research/probes/first_contact/prototype/0001-*.patch   # first version
git am <this checkout>/docs/research/probes/first_contact/prototype/0002-*.patch   # second version, on top
python3 tools/run_tests.py ab --base c1302e7 --head . -k bench_first_contact --scenario _fix --repeat 2 -j 4   # run twice
```

The prototype runs used `--repeat 4 -j 8`, which starved the smoke scene `hidden_120_lethal_fix` of CPU (see [Runs](#runs)); the prototype's verdict rests on the 200 m scenes, which do not load the host.

For 60 fps add `idleFPSLimit = 60;` to `tools/test_harness/server.cfg` in a scratch checkout, run the A/B there, check the `PERF` lines, and do not commit the line.
