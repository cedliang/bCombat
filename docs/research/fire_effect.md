# What incoming fire does to a soldier's own fire

[Research queue](README.md) · Last updated 2026-12-23 · Tested ref `c1302e7` (master `c95a855`, bCombat 1.28, plus harness fixes) · Arma 3 2.22 Linux x64 dedicated, CBA 3.20 · [Probes and reader](probes/fire_effect/README.md)

## Answer

**bCombat's receiving end already bites, but only when close passes reach a soldier often enough. His rate of fire falls through posture, not through the level, and his hits fall further still. Plain Arma keeps its rate and loses only some aim.** All results come from a 30 fps server with a sim/real ratio of 1.00. The key cases were repeated at 60 fps with the same results.

- **bCombat, rifleman behind low cover (Q1).** The stream was one round a second for 20 s, passing within 0.5–6 m. It cut his rounds to **22–44 % of the no-fire control** at 50–300 m (n = 8 per cell). His longest pause under fire was 8–15 s (median), against 2–3 s in the control.
  - Neither the pass distance nor the range had a consistent effect beyond lane noise. 0.5 m was the strongest at 100–300 m (22–27 %), and 50 m the weakest range (34–44 %).
  - **Rounds striking his barrier changed nothing** (100–109 %). The engine sends no `Suppressed` event for them.
  - Recovery was slow. Rounds 10–25 s after the stream were still only 74–96 % of control at 50 m, 54–69 % at 100 m and 22–62 % at 200–300 m. The level was 11–31.
  - **His hits fell further than his rounds** (follow-up F1, n = 4). At 100–200 m one pass a second left 2–33 % of the control's hits on his target, and hits per round fell from 0.32–0.48 to 0.04–0.28. Whether the level or his posture causes the loss of aim is not separated.
- **The level is not what cuts his rate.**
  - The same stream on bCombat in the open left his fire at **86–96 %**, with an equal or higher level (22–29, max 50). Rounds hitting him (damage off) left it at **98–100 %** with the level at 53 (max 84). He lay prone throughout.
  - Behind the barrier, each pass moves him below it or away from it (prone, ducking, a short move). His head was then exposed to the enemy only 45–71 % of the time, against 100 % in the control, and 3–8 of 8 lanes moved more than 3 m. That is what cuts his rate of fire.
  - Tripling bCombat's bullet penalty (n = 4) doubled the level but cut fire only from 26–40 % to 16–30 % of control.
- **Plain Arma (Q1).** One round a second left its rate unchanged at any range or distance (95–101 %, n = 8 per cell, open ground). Behind the barrier it lies down out of sight and never fires (n = 2 per cell).
  - Its rate falls only when `getSuppression` reaches about 0.8, and even then only to **70–76 %**. That took 2.5–4 close passes a second, four rifles, or an automatic rifle with a rifle. At 0.73 it was still 83 %.
  - Its aim does suffer (F1, n = 4). Passes within 1.5 m at 50–100 m left 53–83 % of its hits. At 175 m two or four rifles or an automatic rifle left 33–54 %.
- **Scaling at 175 m (Q3).** For bCombat behind the barrier (n = 8), measured against the no-fire control:

  | Fire at him | His rounds | His hits (F1, n = 4) |
  | --- | --- | --- |
  | 1 rifle | 45 % | 32 % |
  | 2 rifles | 40 % | 19 % |
  | 4 rifles | 33 % | 10 % |
  | 1 automatic rifle | 33 % | 19 % |
  | Scripted mix, 1 round/s (0.8 passes/s) | 35 % | 39 % |
  | Scripted, 2 rounds/s (1.4–2 passes/s) | 20–26 % | 6 % (the mix) |
  | Scripted, 4 rounds/s at a fixed 1.5 m | 20 % | |
  | Scripted mix, 4 rounds/s (2.9 passes/s) | **10 %** (F1: 26 %) | 10 % |

  Under the mix at four rounds a second he **all but stops** in B1: 0.9 rounds per 10 s, level 45 (max 95), and a longest pause of 19 of the 20 s at the median. F1 found 2.4 rounds; pooled over both runs it is 15 % of control.

  Four real riflemen produced no more close passes than two (5.4 against 5.5 a 10 s). Rounds that strike his barrier or hit him do not count as passes.
- **The level (Q2).** Only these raise it:
  - a `Suppressed` window, 1–4 points each and at most one per 0.1 s
  - a hit, 15 points
  - an explosion-class danger event within 30 m, up to 2 points. A round striking his barrier registers as one.

  It decays about 1.35 points a second behind cover, starting 1 s after the last window. One rifleman firing only at him at 175 m gave 3.3 passes a 10 s and a level of 12. A level of 5–10 under a squad's fire therefore means fewer close passes per enemy than one dedicated rifleman delivers. It does not mean lost events. That is an inference: the covering-fire run did not count passes per enemy.
- **Fire at a place (Q4).**
  - **`doSuppressiveFire` at a remembered position works.** It fired 14–20 rounds in 15 s at an enemy hidden behind a wall, in both arms. The rifleman aimed within 2 m of the remembered point, or at a bare point 25 m away when ordered there.
  - **`doWatch` or `doTarget` followed by `suppressFor` fired 0–1 rounds** (n = 4 per arm). These are the commands bCombat's own burst issues for an enemy it cannot see (`bcombat_fnc_suppress`): `doWatch` on the perceived position, then `suppressFor`. So **bCombat's suppressive burst very likely fires nothing once its target is out of sight**. The probe issued the commands directly, not through bCombat's function.
  - The `Suppress` command ends by itself 10–15.5 s after it starts. In bCombat it then became `ATTACK` in 10 of 13 lanes, native 5 of 14. In `ATTACK` the soldier mostly kept firing (where his rounds went was not measured), and `doFollow` did not move him.
  - **Only `doWatch objNull` ended it early, in both arms.** It stopped his fire at once (5 of 5 lanes). Given 5 s into the command, it also kept him out of the `ATTACK` that otherwise often follows, and `doFollow` brought him back (4 of 4).
    - `suppressFor 0`, `doStop`, `doFollow`, `doMove` and `doTarget objNull` 5 s into the command changed nothing (22 lanes).
    - Once he is in that `ATTACK`, `doFollow` never brings him back (35 of 35 lanes). Natively the `ATTACK` is the group's attack and `enableAttack false` prevents it. In bCombat it came even then (4 of 5).

**Implication.** The decisive variable is close passes per second per enemy. The giving end is where a change belongs. Fire at the remembered position with `doSuppressiveFire` instead of `doWatch` plus `suppressFor`, and end it with `doWatch objNull` within its 15 s. Concentrate fire on one enemy rather than spreading it. Tuning the level would not change his rate of fire.

**Main limits.**
- Damage was off for both the soldier and his attackers.
- The shooters' own suppression was off.
- There was one low barrier and one rifleman class at skill 0.5, with no player.
- His hits on his target were measured only in the follow-up (n = 4 per cell), because of an instrument bug in the main run ([below](#limits)).

## Question and scope

The maintainer wants squad fire and movement to emerge from individual decisions: some soldiers move while the others' fire keeps the enemy's heads down. That works only if being fired on changes what the enemy does.

A covering-fire prototype on `claude/covering_fire` found no such link at 170 m. The squad's fire on the enemy had no relation to the enemy's fire at a runner (r = −0.04 over 56 crossings). The enemy's bCombat suppression level sat at 5 to 10 of 100, and Arma's own `getSuppression` at 0.01 to 0.09. This study asks:

1. **The response curve.** A rifleman behind low cover fires at a visible target. A controlled stream of rounds comes at him at 50 to 300 m, passing 0.5 to 6 m away or striking his cover. How do his rounds, hits, stance, exposure and bCombat level respond, and how fast do they recover? With bCombat and with plain Arma.
2. **What feeds bCombat's level**, by how much, how it decays, what it does, and why it stays at 5 to 10 under a squad's fire at 170 m.
3. **Does it scale** with one, two and four rifles and an automatic rifle at 150 to 200 m?
4. **Fire at a place.** Do `suppressFor` and `doSuppressiveFire` fire at a remembered position with the enemy out of sight? Can `doSuppressiveFire`'s `Suppress` command be ended and handed back?

The decision it informs is where to make a change:
- the receiving end (suppression that bites)
- the giving end (fire at a known position)
- the mover (timing a run to the enemy's lulls)
- or nothing.

Out of scope: any change to weapons, skills, dispersion, damage or animation speed.

## Prior evidence

- **Covering fire** (`git show claude/covering_fire:docs/plans/covering_fire.md`, not merged).
  - On master the squad already fires 20–30 % more while a man runs, and 2.6 to 3.1 of 4 settled soldiers fire, so there is almost nobody to recruit.
  - Its engine probe found that at 170 m an engaged rifleman fires 9 to 10 rounds in 8 s whether left alone, given `suppressFor` or given `doSuppressiveFire`. `doSuppressiveFire` left `currentCommand` at `Suppress` after `suppressFor 0` and `doWatch objNull`.
  - Its hidden-target variant failed to hide the target.
- **`suppressFor` at a bare position** ([tactical roadmap](../tactical_roadmap.md), T7 notes). It was measured then as needing an engageable target: it fired nothing at a bare position, and cover spawned in front of a stationary enemy drew no fire. Not re-verified since.
- **Event delivery** ([event_delivery.md](event_delivery.md)). `Suppressed` was never observed for friendly rounds. The engine's `getSuppression` is not the addon's level.
- **Game configuration** (unpacked from the seeded server's `weapons_f.pbo`, 23 December).
  - Rifle and machine-gun bullets (`B_556x45_Ball`, `B_65x39_Caseless`, `B_762x51_Ball`) have `suppressionRadiusBulletClose = 6` and `suppressionRadiusHit = 8`. The base `BulletBase` has 2 and 4.
  - Semi-automatic AI fire uses `aiRateOfFire = 2` at `aiRateOfFireDistance = 500`.
- **Code** at `c1302e7`.
  - The `Suppressed` handler (`bcombat_fnc_eh_suppressed`, [event_handlers.sqf](../../addons/main/lib/event_handlers.sqf)) is the only bullet sensor.
  - `bcombat_fnc_bullet_incoming`, `bcombat_fnc_calc_bullet_penalty`, the recovery and the stance resolver are in [suppression.sqf](../../addons/main/lib/suppression.sqf). The accumulation is in [fsm.sqf](../../addons/main/lib/fsm.sqf).
  - How the level is fed and what it does is [below](#what-feeds-bcombats-level-and-what-it-does).

## Reproduction

Every measurement is a disposable dedicated server on this host, one mission per launch, with no headless client and no players. The host has 32 cores and is shared with other agents' runs through the queue in `tmp/overnight/arma_run.sh`. [run.py](probes/fire_effect/run.py) builds two arms:

- **bCombat**: CBA and the bCombat build of `c1302e7` with its default settings; the test mission's settings file is dropped.
  - Every soldier is at full detail (`bcombat_degradation_distance = -1`, as for soldiers near a player).
  - Only the west side is in bCombat's scope (`bcombat_allowed_sides = [west]`), so the east soldiers who are the stimulus behave alike in both arms.
- **Native**: no mods at all, the game's own danger FSM.

**The lane** ([common.sqf](probes/fire_effect/common.sqf)).
- **The subject.** A west `B_Soldier_F` stands behind a `Land_CncBarrier_F` 1.3 m in front of him (the low barrier of `bench_covering_fire`). He is in group COMBAT and YELLOW, facing north, damage off.
- **His target.** An east `O_Soldier_F` stands in the open at the lane's range due north, damage off, with `PATH` and Arma's `SUPPRESSION` off. He is in combat mode BLUE, so he never fires on his own.
- Each knows the other (`reveal 4`). Lanes are 1.5 km apart.
- A wave holds one lane of every cell, so all cells share the server's load.

**Open lanes.** Plain Arma's soldier lies down behind the barrier, where it hides him completely: he never fires and nobody can fire at him ([below](#plain-arma-behind-the-barrier)).
- Plain Arma's curve is therefore measured with the same lane minus the barrier (cells marked `open`).
- bCombat is measured both ways at 100 and 200 m.
- In an open lane a "cover" round strikes the ground 1.3 m in front of him. Since he lies prone, those rounds in fact hit him.

**The stimulus.** Scripted `B_65x39_Caseless` rounds, the rifle's own 6.5 mm.
- **Launch.** Each round is created 1.2 m in front of the east soldier's eyes with `setShotParents [him, him]` at 800 m/s.
- **Aim.** It is aimed at a point a set distance from the subject's eyes, perpendicular to the line of fire, at a random angle from his right over his head to his left, with an allowance for drop. "Cover" rounds strike the barrier's face half way up.
- **What the observer measures for each round:**
  - its closest approach to the subject's eyes (frame segments)
  - where it struck
  - the `Suppressed` event's distance
  - `getSuppression` and the bCombat level before and 0.6 s after
  - bCombat's penalty for the window

The scripted source is checked against a real one [below](#scripted-and-real-rounds).

**Timeline** ([curve.sqf](probes/fire_effect/curve.sqf)), in 5 s bins:

| Time | Phase |
| --- | --- |
| 0–5 s | acquisition |
| 5–20 s | **before** |
| 20–40 s | **under fire**: one round a second (± 15 %) unless the cell says otherwise |
| 40–65 s | **after** |

Each bin records:
- the subject's rifle rounds
- where each of his rounds first struck: an east soldier, his own barrier or anything else (projectile `HitPart`)
- `Suppressed` events
- the other danger-queue causes that feed bCombat's level: an explosion within 30 m, a hit
- the bCombat level and `getSuppression`, sampled every 0.5 s
- stance shares
- whether his head and chest were exposed to the east soldier's eyes (FIRE-LOD rays)

Rates are given per 10 s. **"Share of control"** divides the rate under fire by the no-fire control's rate in the same 20–40 s window and the same run. This avoids the slow acquisition at 50 m, where the control fires only 6–10 rounds a 10 s before 20 s and 20 after.

**Real shooters** (cells `real:…`). East soldiers engage the subject on their own, YELLOW from 20 to 40 s and BLUE outside it. `SUPPRESSION` is off, so that his fire does not change theirs. The cells are:
- `r1`: one rifleman
- `r2`: two riflemen
- `r4`: four riflemen
- `ar`: one autorifleman
- `ar2`: an autorifleman and a rifleman

In multi-shooter cells he has more than one target, which lowers his rate before fire (7.3–7.8 against 9.2 a 10 s).

**Scripted mixes** (cells `mix/R×B`). Bursts of B rounds at R rounds a second. A quarter of the rounds strike the barrier's face; the rest pass at 0.5–4 m.

**Fire at a place** ([place.sqf](probes/fire_effect/place.sqf)).
- **The scene.** A west rifleman stands in the open with his team leader 6 m behind; the leader holds fire, with `PATH` off. An east rifleman stands in the open 120 m north.
- **The hide, at 8 s.** The east soldier is moved behind a 16 m wall of `Land_CncWall4_F` 12 m to the side. In the `Gone` arms he is instead hidden with `hideObjectGlobal` and moved 40 m further away.
- **The command, at 13 s.** The arm's command, aimed at the rifleman's remembered position (`targetKnowledge` select 6, 1.4 m above the ground).
- **Later steps.** At the end time (28 s in A1) the end method is applied. At the hand-back time (40 s) the leader walks 15 m east and the rifleman is given `doFollow` him. The lane ends at 55 s.
- **Lane options.** A lane can also set `enableAttack false` on the group (`/noattack`, the follow-up F2), because in many lanes the engine's leader sent the rifleman to `ATTACK` before 13 s.

**Commands.** The exact parameters of every run are in [cases/](probes/fire_effect/cases/), and [run_case.sh](probes/fire_effect/cases/run_case.sh) runs one case with both arms:

```sh
tmp/overnight/arma_run.sh big   docs/research/probes/fire_effect/cases/run_case.sh A1    # also B1, K60 (60 fps); about 20 min each
tmp/overnight/arma_run.sh small docs/research/probes/fire_effect/cases/run_case.sh F1    # also F2, pilot
python3 -I docs/research/probes/fire_effect/read.py curve tmp/fe/A1-bcombat.rpt     # modes: curve, gaps, rounds, calib, place
python3 -I docs/research/probes/fire_effect/model.py                                # the level model
```

The main run is cases A1, B1 and K60, launched together as eight missions in one queue slot (`big`), each mission 12–19 min. All 6 logs report `PASS test_probe` and 0 RPT script errors.
- **A1 and B1.** Every lane's end snapshot reads 30 fps and a sim/real ratio of 1.00. The per-wave minimum frame rate was added only for the follow-ups.
- **K60.** It ran the same server at `idleFPSLimit = 60` from a temporary copy of the harness's `server.cfg`. Its lanes read 61–63 fps.

## Results

### What feeds bCombat's level and what it does

This comes from the code of `c1302e7` ([suppression.sqf](../../addons/main/lib/suppression.sqf), [fsm.sqf](../../addons/main/lib/fsm.sqf)). The probes confirm the numbers where marked [below](#the-cost-of-one-pass).

**What raises it.** Only these:
- a close pass the engine reports through `Suppressed`: within 6 m of the soldier for rifle and machine-gun bullets
- a hit, 15 points (`bcombat_penalty_wounded`)
- an explosion within 30 m, 2 points at most
- a SAFE or CARELESS ambush

The probe saw the hit arrive as danger-queue "hit" events (2–3 per hit, with damage off) and the explosion as the danger queue's explosion cause.

Contact, a casualty, a scream and distant gunfire raise alertness instead, which never touches accuracy. The danger queue's own "bullet close" cause is ignored.

**One window, one penalty.** The first pass more than 0.1 s (`bcombat_incoming_bullet_timeout`) after the last window opened opens a new one. A closer pass inside a window only lifts that window's penalty to its own. The penalty is

`round( (3 × (0.25 + 3.45 / (1 + 0.85 × min(d, 12))) + 5 × bearing/180 + 2 if the shooter is unknown) × high-ground factor × cover × (1 − skill) )`, at least 1.

The cover factor is 0.55 when hard cover blocks the line from the shooter's aim point to the soldier's (true behind the barrier even while he fires over it), 0.85 for soft cover and 1 in the open. The level rises to `ceil(L + (100 − L) × p / 100)`, so by about p while it is low. For a frontal shooter the soldier knows, behind hard cover, at skill 0.5 (`model.py`):

| Pass | 0.25 m | 0.5 m | 1 m | 1.5 m | 2 m | 3 m | 4 m | 6 m |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Points, hard cover | 3 | 2 | 2 | 1 | 1 | 1 | 1 | 1 |
| Points, in the open | 5 | 4 | 3 | 3 | 2 | 2 | 2 | 1 |

**How it decays.** The level recovers once a second, but only when no window has opened for a second: every window pushes the next recovery to one second after it.
- Each recovery is `max(2 × (100 − L)/100 × skill, 1)` points.
- The amount is multiplied by 1.35 when hard cover protects him from the threat, 1.0 when the threat is unseen, and 0.75 when he stands exposed to a threat he sees.
- Behind cover that is about 1.35 points a second at any level below 50.

**So the level counts gaps, not rounds.** A stream with gaps of less than a second never lets it recover. One with gaps of more than a second loses each point almost as soon as it is gained. Modelled behind hard cover at skill 0.5 (mean of 20 random streams, ± 15 % jitter in the interval; mean over 20 s / at the end):

| Passes a second | 0.5 m | 1.5 m | 3 m | 6 m | 0.5–4 m |
| --- | --- | --- | --- | --- | --- |
| 0.5 | 4 / 7 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 |
| 0.8 (steady) | | 1 / 1 | | | |
| 1 | 17 / 32 | 6 / 11 | 6 / 11 | 6 / 11 | 9 / 17 |
| 1.2 (steady) | | 13 / 25 | | | |
| 2 | 38 / 65 | 21 / 40 | 21 / 40 | 21 / 40 | 26 / 51 |
| 4 | 62 / 100 | 41 / 81 | 41 / 81 | 41 / 81 | 48 / 91 |

Beyond about 1 m the distance of the pass hardly matters: almost every pass is worth the minimum point. Range does not enter at all, except through how many rounds pass within 6 m and through the stance windows (below). The model under-predicts what was measured at one pass a second: 15–17 at 1.5 m, 14–15 at 3 m and 9–12 at 6 m, rather than 6. The likely reason is that he does not stay behind hard cover (see the curve), so many passes are priced as in the open.

**What the level does.**
- **Accuracy and spotting.** `aimingAccuracy` and `spotDistance` are scaled by `((100 − L)/100)^1.33`: 0.87 at 10, 0.68 at 25, 0.40 at 50. The accuracy part is softened by half of `getSuppression`.
- **Rate of fire.** Nothing scales the engine's rate of fire directly.
- **Gates on bCombat's own actions:**
  - its danger-queue engagement beyond 50 m and its watch-six help pass only `random 100 > L`
  - direct return fire needs L ≤ 35, unless he is hidden or a machine gunner
  - a suppressive burst needs L ≤ 50
  - return fire after a hit needs L < 50
  - a peek ends above 65
  - at 25 the cover decision switches from "fight" to "evade", and most voluntary actions stop: initiative, positioning, long strides, contact cover and halt cover

**Posture does not follow the level at all.**
- **Time windows.** Each window opens time windows. For 5–10 s he goes prone, or crouches if low cover blocks the prone muzzle or the enemy is close. Then he crouches until 15–30 s.
- **Evading.** Each pass within 3 m makes the cover decision "evade", which can choose to stay and duck below the cover for 3 s after the last pass.

### Plain Arma behind the barrier

Behind the `Land_CncBarrier_F` the native soldier lies prone 100 % of the time, his head is never exposed to the enemy's eyes, and he fires **0 rounds** in 65 s. This held with and without fire at him (100 and 200 m, n = 2 per cell, case A1).
- bCombat's soldier in the same lane is crouched or standing and fully exposed before fire.
- The native curve is therefore measured on open ground, where it is comparable with bCombat's open lanes but not with its barrier lanes.

### Scripted and real rounds

The scripted round must produce the same engine events as a real one. Case A1's calibration lanes ([calib.sqf](probes/fire_effect/calib.sqf), one lane per row, 10 rounds each) and the rounds of every curve lane show that it does.

- **`Suppressed` arrives for a pass, not for an impact.**
  - Of the scripted rounds aimed within 1.5 m, those that flew on past him produced `Suppressed` in 1517 of 1517 cases (bCombat) and 660 of 660 (native).
  - Those that struck something within 3 m of his eyes produced it in 1 of 1495 and 0 of 649. That something was the barrier or, for a prone man in the open, the ground or the man himself.
  - The event's distance is close to the measured pass: a 0.25 m pass reported 1.11 m, and 1.5 m reported 1.41–1.46 m.
  - The radius is about 6 m, as configured. In the open table lane a 5.99 m pass arrived and a 6.98 m pass did not.
  - Behind the barrier a pass 7.0 m from his crouched eyes arrived, reported at 7.47 m. The engine seems to measure from another point of the body (*verify*).
  - *Verify:* what `suppressionRadiusHit = 8` does. No impact within 3 m of his eyes produced `Suppressed` here.
- **A strike on his barrier is an explosion-class danger event.** For a crouched soldier behind the barrier, each strike gave no `Suppressed`. It gave about one danger-queue event of the explosion cause within 1–2 m, worth 2 points of bCombat level. So 1 round a second on the barrier holds the level at about 10 (max 18) without touching his posture or fire.
- **The same response from both sources.** Both were aimed to pass 1.5 m away, the scripted one exactly and the real one as fired.

  | Source | Mean pass | `getSuppression` max | Level after 10 rounds |
  | --- | --- | --- | --- |
  | Scripted, 1.5 m | 1.41–1.67 m | 0.067–0.091 | 2–3 |
  | Real rifleman at 100 m | 0.53–0.65 m | 0.081–0.082 | 3–10 |

  The real rifleman also hit him and struck the ground near him: only 3–4 of his 10 rounds arrived as `Suppressed`.
- **Alerting.** A scripted round turned an AWARE soldier at 200 m who did not know the shooter (`knowsAbout` 0) to COMBAT 6.5 s after the first round, in both arms.
  - A forced real round that went 100 m wide did the same: 6.5 s for bCombat, 14.5 s native.
  - The shot's report alone alerts him, so this comparison does not separate the two sources.
- **The forced real shooter aims poorly.** He is an east rifleman given `doWatch` on the aim point and then `forceWeaponFire`.
  - His mean pass was 0.5–0.7 m at 100 m and 7.5 m at 200 m.
  - In the lanes where nobody knew anybody it was about 100 m: his rifle was not on the point.
  - The comparison therefore rests on the few real rounds that passed near him. Of the real rounds under 1.5 m, the ones that gave no `Suppressed` had struck him.

### The cost of one pass

The calibration's table lane fired one scripted round at each distance at a bCombat soldier in the open at 100 m who knew the shooter and held fire. The cover-table lane did the same behind hard cover.

| Pass (measured) | 0.25 | 0.5 | 1.0 | 1.5 | 2.0 | 3.0 | 4.0 | 5.0 | 6.0 | 7.0 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Penalty, open | 3 | 4 | 3 | 3 | 2 | 2 | 2 | 1 | 1 | none |
| Penalty, behind cover | 3 | 2 | 1 | 1 | 1 | 1 | 1 | 1 | 1 | 1 |
| `getSuppression` step, open | 0.052 | 0.066 | 0.056 | 0.044 | 0.032 | 0.031 | 0 | 0 | 0 | 0 |

The penalties follow the code, priced at the event's reported distance rather than the true pass. The 0.25 m pass was reported at 1.11 m and so cost 3 rather than the 5 a true 0.25 m would. `getSuppression` steps by about 0.03–0.07 for passes within 3 m and by nothing beyond, so plain Arma registers only the closest rounds.

### The response curve with bCombat behind the barrier

This is case A1, n = 8 lanes per cell. One scripted round a second came for 20 s at the cell's distance, or at the barrier's face for "cover". The server ran at 30 fps, sim/real 1.00.

| Range | Fire | n | Rounds/10 s under fire (no-fire control) | Share of control | Close passes/10 s | Level mean (max) | Prone | Head exposed | Moved > 3 m | Rounds/10 s 10–25 s after (control) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 50 m | 0.5 m | 8 | 6.6 (19.7) | 0.34 | 9.1 | 23 (43) | 0.43 | 0.57 | 4/8 | 14.3 (19.4) |
| 50 m | 1.5 m | 8 | 7.4 (19.7) | 0.38 | 10.1 | 16 (38) | 0.34 | 0.67 | 7/8 | 18.7 (19.4) |
| 50 m | 3 m | 8 | 8.7 (19.7) | 0.44 | 10.2 | 14 (29) | 0.43 | 0.60 | 6/8 | 17.3 (19.4) |
| 50 m | 6 m | 8 | 8.2 (19.7) | 0.42 | 9.1 | 10 (26) | 0.31 | 0.68 | 8/8 | 16.7 (19.4) |
| 50 m | cover | 8 | 20.2 (19.7) | 1.03 | 0.0 | 10 (18) | 0.00 | 1.00 | 0/8 | 19.8 (19.4) |
| 100 m | 0.5 m | 8 | 3.2 (14.8) | 0.22 | 9.0 | 22 (44) | 0.53 | 0.57 | 6/8 | 7.8 (14.4) |
| 100 m | 1.5 m | 8 | 4.4 (14.8) | 0.30 | 9.8 | 17 (40) | 0.49 | 0.57 | 7/8 | 9.9 (14.4) |
| 100 m | 3 m | 8 | 3.8 (14.8) | 0.25 | 10.0 | 15 (34) | 0.39 | 0.71 | 8/8 | 8.8 (14.4) |
| 100 m | 6 m | 8 | 4.2 (14.8) | 0.28 | 8.9 | 10 (27) | 0.41 | 0.69 | 8/8 | 9.3 (14.4) |
| 100 m | cover | 8 | 14.8 (14.8) | 1.00 | 0.0 | 10 (18) | 0.00 | 1.00 | 0/8 | 14.5 (14.4) |
| 200 m | 0.5 m | 8 | 2.1 (7.6) | 0.27 | 8.1 | 21 (42) | 0.57 | 0.45 | 3/8 | 2.0 (9.2) |
| 200 m | 1.5 m | 8 | 3.1 (7.6) | 0.40 | 9.9 | 16 (38) | 0.46 | 0.58 | 4/8 | 3.1 (9.2) |
| 200 m | 3 m | 8 | 4.2 (7.6) | 0.55 | 9.9 | 14 (30) | 0.40 | 0.60 | 5/8 | 3.8 (9.2) |
| 200 m | 6 m | 8 | 3.4 (7.6) | 0.45 | 9.4 | 12 (27) | 0.40 | 0.68 | 8/8 | 5.4 (9.2) |
| 200 m | cover | 8 | 8.2 (7.6) | 1.09 | 0.0 | 10 (18) | 0.00 | 1.00 | 0/8 | 9.2 (9.2) |
| 300 m | 0.5 m | 8 | 1.4 (6.2) | 0.23 | 8.6 | 19 (42) | 0.61 | 0.46 | 3/8 | 2.2 (6.1) |
| 300 m | 1.5 m | 8 | 2.2 (6.2) | 0.35 | 9.8 | 16 (34) | 0.43 | 0.61 | 4/8 | 2.8 (6.1) |
| 300 m | 3 m | 8 | 1.6 (6.2) | 0.25 | 10.0 | 15 (32) | 0.42 | 0.61 | 5/8 | 3.8 (6.1) |
| 300 m | 6 m | 8 | 1.9 (6.2) | 0.30 | 8.9 | 9 (30) | 0.36 | 0.65 | 6/8 | 3.0 (6.1) |
| 300 m | cover | 8 | 6.3 (6.2) | 1.01 | 0.0 | 10 (18) | 0.00 | 1.00 | 0/8 | 6.1 (6.1) |

In the control every cell's soldier was crouched or standing with his head exposed 100 % of the time, never moved, and had a mean level of 0. `getSuppression` under fire was 0.08–0.10 at 0.5 m and 0.04 at 1.5 m.

**Pauses** (`read.py gaps`). The longest gap between his rounds in the 20 s under fire, as the median over 8 lanes:

| Range | Under fire, median (range over the four pass distances) | No-fire control | Lanes silent for the whole 20 s |
| --- | --- | --- | --- |
| 50 m | 8.2–8.6 s | 3.0 s | 1 of 32 |
| 100 m | 10.2–12.8 s | 2.2 s | 0 of 32 |
| 200 m | 7.9–15.0 s | 3.0 s | 1 of 32 |
| 300 m | 10.9–12.8 s | 1.8 s | 2 of 32 |

**Time course** (100 m, rounds per 5 s bin, with the mean level in brackets). The cut is immediate and the level keeps climbing for the whole 20 s:

| Cell | 15–20 s | 20–25 | 25–30 | 30–35 | 35–40 | 40–45 | 45–50 | 50–55 | 55–60 | 60–65 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| no fire | 7.6 | 5.4 | 8.0 | 8.5 | 7.8 | 4.6 | 8.4 | 8.4 | 8.2 | 5.0 |
| 0.5 m | 7.8 (0) | 0.9 (6) | 1.1 (15) | 2.1 (29) | 2.4 (39) | 1.6 (42) | 2.8 (38) | 3.9 (34) | 3.6 (31) | 4.2 (27) |
| 1.5 m | 7.6 (0) | 1.2 (3) | 1.2 (10) | 2.8 (22) | 3.5 (32) | 2.8 (35) | 3.9 (31) | 3.1 (28) | 4.2 (24) | 7.5 (21) |
| 6 m | 7.5 (0) | 1.2 (2) | 2.1 (6) | 2.9 (12) | 2.1 (21) | 4.5 (23) | 4.4 (20) | 2.4 (16) | 3.8 (13) | 7.9 (9) |
| cover | 8.0 (0) | 4.9 (3) | 8.1 (7) | 8.2 (13) | 8.2 (18) | 4.4 (19) | 8.4 (16) | 8.4 (12) | 8.5 (9) | 4.9 (5) |

His fire is lowest in the first 10 s of the stream, when the level is still under 15. It begins to come back while the stream goes on and the level passes 30. This is the clearest sign that posture and position, not the level, set his rate.

Recovery is slower at 200 and 300 m. At 60–65 s he was still at 0.6–3.8 rounds a 5 s bin against a control of 4.8 at 200 m, and at 1.9–2.2 against 3.5 at 300 m. The cause was not isolated. The candidates are bCombat's danger-queue engagement gate beyond 50 m (`random 100 > L`) and his having moved off his line of fire.

### bCombat in the open, and hits

The same lane without the barrier, case A1, n = 4 per cell, 30 fps. He lies prone 95–97 % of the time and his head stays exposed throughout. "Cover" rounds here strike the ground in front of a prone man and so hit him 9.5–10 times a 10 s (damage off).

| Range | Fire | n | Rounds/10 s under fire (control) | Share of control | Close passes/10 s | Level mean (max) | `getSuppression` |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 100 m | 0.5 m | 4 | 13.2 (15.0) | 0.88 | 9.9 | 29 (50) | 0.16 |
| 100 m | 1.5 m | 4 | 14.4 (15.0) | 0.96 | 10.0 | 22 (39) | 0.05 |
| 100 m | hits | 4 | 15.0 (15.0) | 1.00 | 0.5 | 53 (81) | 0.01 |
| 200 m | 0.5 m | 4 | 7.1 (8.1) | 0.88 | 9.8 | 28 (48) | 0.14 |
| 200 m | 1.5 m | 4 | 7.0 (8.1) | 0.86 | 10.1 | 22 (41) | 0.05 |
| 200 m | hits | 4 | 8.0 (8.1) | 0.98 | 0.0 | 53 (84) | 0.00 |

With his rounds' cost in accuracy unknown in this run, a level of 22–53 left his **rate** of fire at 86–100 %.

### Plain Arma in the open

Case A1, n = 8 per cell, 30 fps. He is prone 100 % of the time in every cell.

| Range | Rounds/10 s, no fire | Share of control at 0.5 m | 1.5 m | 3 m | 6 m | cover | `getSuppression` at 0.5 m / 1.5 m / 3 m |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 50 m | 19.7 | 1.00 | 1.01 | 0.99 | 0.99 | 1.00 | 0.18 / 0.05 / 0.02 |
| 100 m | 15.0 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 0.17 / 0.05 / 0.02 |
| 200 m | 8.2 | 0.98 | 0.97 | 0.99 | 0.98 | 0.98 | 0.16 / 0.05 / 0.02 |
| 300 m | 6.3 | 0.98 | 1.00 | 0.97 | 1.01 | 0.95 | 0.15 / 0.05 / 0.02 |

His longest pause under fire was the control's 3 s in every cell.

### His hits on his target

Case F1 repeated the curve and the 175 m cells with his hits counted: bCombat behind the barrier, plain Arma in the open, n = 4 per cell and arm.
- **Load.** It shared the machine with other agents' runs (two small, one big, one heavy). The per-wave minimum was 29–30 fps with a sim/real ratio of at least 0.99, so no wave was starved.
- **What counts as a hit.** A hit is one of his rounds whose first strike was an east soldier (projectile `HitPart`).
- **The columns.** Each figure is given with the arm's no-fire control in brackets. The two share columns compare rounds and hits with the control.

| Range | Fire | bCombat: rounds share | hits/10 s | hits share | hits per round | Plain Arma: rounds share | hits/10 s | hits share | hits per round |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 50 m | 0.5 m | 0.40 | 2.9 (15.4) | 0.19 | 0.37 (0.78) | 1.01 | 10.9 (15.9) | 0.69 | 0.56 (0.82) |
| 50 m | 1.5 m | 0.34 | 3.4 | 0.22 | 0.51 | 1.02 | 13.1 | 0.83 | 0.66 |
| 50 m | 3 m | 0.49 | 7.4 | 0.48 | 0.77 | 1.02 | 15.9 | 1.00 | 0.80 |
| 50 m | 6 m | 0.43 | 5.2 | 0.34 | 0.62 | 1.01 | 15.9 | 1.00 | 0.81 |
| 50 m | cover | 1.03 | 11.2 | 0.73 | 0.55 | 1.02 | 16.5 | 1.04 | 0.84 |
| 100 m | 0.5 m | 0.10 | 0.2 (7.1) | 0.04 | 0.17 (0.48) | 1.00 | 3.2 (6.1) | 0.53 | 0.22 (0.41) |
| 100 m | 1.5 m | 0.20 | 0.1 | 0.02 | 0.04 | 1.00 | 4.2 | 0.69 | 0.28 |
| 100 m | 3 m | 0.27 | 1.1 | 0.16 | 0.28 | 1.00 | 5.8 | 0.94 | 0.38 |
| 100 m | 6 m | 0.21 | 0.6 | 0.09 | 0.20 | 1.00 | 5.2 | 0.86 | 0.35 |
| 100 m | cover | 1.00 | 3.8 | 0.53 | 0.25 | 1.00 | 8.0 | 1.31 | 0.53 |
| 200 m | 0.5 m | 0.32 | 0.5 (2.6) | 0.19 | 0.19 (0.32) | 1.03 | 2.4 (2.8) | 0.86 | 0.29 (0.34) |
| 200 m | 1.5 m | 0.51 | 0.9 | 0.33 | 0.21 | 1.03 | 2.2 | 0.82 | 0.27 |
| 200 m | 3 m | 0.23 | 0.2 | 0.10 | 0.13 | 1.02 | 3.5 | 1.27 | 0.43 |
| 200 m | 6 m | 0.40 | 0.8 | 0.29 | 0.23 | 1.03 | 2.1 | 0.77 | 0.26 |
| 200 m | cover | 1.03 | 3.0 | 1.14 | 0.36 | 1.05 | 2.9 | 1.05 | 0.34 |
| 175 m | mix, 1/s | 0.53 | 1.5 (3.9) | 0.39 | 0.31 (0.42) | 1.00 | 2.6 (3.0) | 0.88 | 0.28 (0.32) |
| 175 m | mix, 2/s | 0.35 | 0.2 | 0.06 | 0.08 | 0.97 | 2.4 | 0.79 | 0.26 |
| 175 m | mix, 4/s | 0.26 | 0.4 | 0.10 | 0.16 | 0.74 | 0.6 | 0.21 | 0.09 |
| 175 m | 1 rifle | 0.51 | 1.2 | 0.32 | 0.26 | 0.96 | 3.0 | 1.00 | 0.34 |
| 175 m | 2 rifles | 0.42 | 0.8 | 0.19 | 0.19 | 0.88 | 1.5 | 0.50 | 0.18 |
| 175 m | 4 rifles | 0.20 | 0.4 | 0.10 | 0.20 | 0.72 | 1.0 | 0.33 | 0.15 |
| 175 m | autorifle | 0.35 | 0.8 | 0.19 | 0.23 | 0.91 | 1.6 | 0.54 | 0.19 |

At 300 m the controls hit only 0.9–1.0 times a 10 s, too few to compare.

- **bCombat loses more hits than rounds.**
  - At 100 and 200 m one close pass a second left him **2–33 % of the control's hits**, from 10–51 % of its rounds. His hits per round fell from 0.48 to 0.04–0.28 at 100 m, and from 0.32 to 0.13–0.23 at 200 m.
  - Real fire at 175 m left 10–32 % of his hits.
  - These measurements do not separate the two possible causes. One is the level, which scales his `aimingAccuracy` (0.68 at a level of 25). The other is posture, since he fires from lower and moved positions. Separating them would take the open-lane bCombat cells with hits counted.
- **Plain Arma keeps its rate but loses aim.**
  - Passes within 1.5 m at 50–100 m left 53–83 % of its hits at an unchanged rate. Passes at 3–6 m left 86–100 %.
  - At 175 m two or four rifles or an autorifle left 33–54 % of its hits, and the 4-a-second mix 21 %. Plain Arma's suppression is therefore real, but it acts on aim, and mostly under heavy fire.
- **Rounds striking his barrier.** They did not change his rate. His hits per round fell at 50 and 100 m (0.55 against 0.78, 0.25 against 0.48) but not at 200 m. That is possibly the level of about 10 they cause; with n = 4 this is *verify*.
- **Replication of the rates.** bCombat's rates repeat A1 and B1 within lane noise: 10–51 % of control under one pass a second, against 22–55 %, and 20–51 % under real fire at 175 m, against 32–45 %.
  - The exception is the 4-a-second mix: 26 % here against 10 % in B1. Pooled over both runs (n = 12) it is 15 %.
  - Plain Arma's rates repeat at 72–103 %.

### Scaling at 175 m

Case B1. bCombat is behind the barrier with n = 8 per cell. Plain Arma is in the open with n = 10. Shares are of each arm's own no-fire control: 9.2 and 9.3 rounds a 10 s under fire. 30 fps.

| Fire at him | bCombat: close passes/10 s | rounds/10 s under | share | level mean (max) | head exposed | moved > 3 m | longest pause (median) | Plain Arma: close passes/10 s | rounds/10 s under | share | `getSuppression` |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| none | 0 | 9.2 | 1.00 | 0 | 1.00 | 0/8 | 3.0 s | 0 | 9.3 | 1.00 | 0 |
| 1 rifle (`r1`) | 3.3 | 4.2 | 0.45 | 12 (40) | 0.71 | 4/8 | 10.9 s | 6.3 | 9.3 | 1.00 | 0.07 |
| 2 rifles (`r2`) | 5.5 | 3.7 | 0.40 | 28 (75) | 0.74 | 4/8 | 9.9 s | 11.8 | 8.3 | 0.89 | 0.49 |
| 4 rifles (`r4`) | 5.4 | 3.1 | 0.33 | 23 (58) | 0.65 | 0/8 | 12.0 s | 23.3 | 6.8 | 0.74 | 0.87 |
| autorifle (`ar`) | 9.6 | 3.1 | 0.33 | 17 (40) | 0.68 | 1/8 | 12.4 s | 17.3 | 8.8 | 0.94 | 0.33 |
| autorifle + rifle (`ar2`) | 14.4 | 2.9 | 0.32 | 42 (80) | 0.65 | 5/8 | 11.0 s | 23.0 | 7.0 | 0.76 | 0.79 |
| scripted mix, 1/s | 7.8 | 3.2 | 0.35 | 14 (32) | 0.66 | 6/8 | 9.2 s | 7.5 | 9.1 | 0.97 | 0.03 |
| scripted mix, 2/s | 14.3 | 2.4 | 0.26 | 26 (56) | 0.30 | 1/8 | 13.3 s | 14.4 | 9.1 | 0.97 | 0.17 |
| scripted mix, bursts of 5 at 3.3/s | 25.1 | 2.1 | 0.22 | 32 (60) | 0.31 | 0/8 | 12.4 s | 25.2 | 7.0 | 0.75 | 0.79 |
| scripted mix, 4/s | 28.6 | **0.9** | **0.10** | 45 (95) | 0.19 | 1/8 | **19.1 s** | 29.6 | 6.7 | 0.72 | 0.82 |
| 1.5 m, 2/s | 19.7 | 1.9 | 0.20 | 29 (64) | 0.38 | 3/8 | 13.7 s | 19.8 | 7.7 | 0.83 | 0.73 |
| 1.5 m, 4/s | 39.2 | 1.8 | 0.20 | 50 (90) | 0.26 | 0/8 | 13.2 s | 39.5 | 6.5 | 0.70 | 0.93 |
| 0.5 m, 2/s | 15.8 | 1.8 | 0.20 | 37 (73) | 0.32 | 2/8 | 13.6 s | 19.7 | 7.0 | 0.75 | 0.83 |

- **Rounds that struck him** (damage off). Real shooters struck the bCombat soldier 0.1–1.7 times a 10 s. They struck the native soldier, prone in the open, 0.2–6.5 times.
  - In the open the scripted mixes also struck the native soldier, 2.5–9.5 times a 10 s. Their barrier share and their closest passes hit a man lying on open ground.
- **Fewer passes behind the barrier.** The bCombat soldier gets a quarter to two thirds of the close passes the native one does from the same real shooters, because rounds that strike the barrier or him are not passes.
- **The near-stop.** Under the 4-a-second mix he fires 0.0 rounds a 5 s bin from 30 to 45 s. He is back to 1.0–2.4 a bin 5–25 s after the stream ends, with the level still 69–82.

**What-if settings** (case B1, n = 4 per cell; the defaults are n = 8). These are bCombat's own CBA settings, not weapons or skills.

| Fire at him | Settings | Rounds/10 s under (control) | Share | Level mean (max) | Rounds/10 s 10–25 s after (control) | Level 10–25 s after |
| --- | --- | --- | --- | --- | --- | --- |
| mix, 1/s | defaults | 3.2 (9.2) | 0.35 | 14 (32) | 6.1 (9.1) | 19 |
| mix, 1/s | `penalty_bullet` 3 → 9 | 1.5 (9.1) | 0.16 | 32 (58) | 6.0 (9.3) | 41 |
| mix, 1/s | and `penalty_recovery` 2 → 0.5 | 1.5 (9.2) | 0.16 | 33 (57) | 8.5 (9.2) | 51 |
| mix, 2/s | defaults | 2.4 (9.2) | 0.26 | 26 (56) | 8.0 (9.1) | 37 |
| mix, 2/s | `penalty_bullet` 9 | 1.8 (9.1) | 0.19 | 54 (82) | 1.8 (9.3) | 70 |
| mix, 2/s | and recovery 0.5 | 1.2 (9.2) | 0.14 | 48 (79) | 6.7 (9.2) | 74 |
| 2 rifles | defaults | 3.7 (9.2) | 0.40 | 28 (75) | 8.0 (9.1) | 32 |
| 2 rifles | `penalty_bullet` 9 | 2.8 (9.1) | 0.30 | 20 (51) | 9.2 (9.3) | 13 |
| 2 rifles | and recovery 0.5 | 2.5 (9.2) | 0.27 | 58 (91) | 6.2 (9.2) | 71 |
| autorifle | defaults | 3.1 (9.2) | 0.33 | 17 (40) | 9.6 (9.1) | 11 |
| autorifle | `penalty_bullet` 9 | 2.2 (9.1) | 0.25 | 39 (62) | 10.2 (9.3) | 30 |
| autorifle | and recovery 0.5 | 2.2 (9.2) | 0.24 | 46 (66) | 10.0 (9.2) | 47 |

Tripling the bullet penalty roughly doubles the level and takes 0.07–0.19 more off the share. Slowing recovery as well changes little more under fire, and the level stays at 47–74 for the rest of the lane while his fire recovers anyway.

### The key cases at 60 fps

Case K60 used the same build, with the server at `idleFPSLimit = 60`; its lanes read 61–63 fps. The 30 fps column is A1 and B1 from the tables above. Rounds a 10 s under fire are given with the cell's control in brackets, and the bCombat level after them.

| Arm | Cell | 30 fps: n, rounds (control), level | 60 fps: n, rounds (control), level |
| --- | --- | --- | --- |
| bCombat | 100 m, 1.5 m | 8, 4.4 (14.8), 17 | 4, 5.9 (14.9), 16 |
| bCombat | 100 m, cover | 8, 14.8 (14.8), 10 | 4, 14.8 (14.9), 10 |
| bCombat | 175 m, mix 1/s | 8, 3.2 (9.2), 14 | 6, 3.6 (9.5), 14 |
| bCombat | 175 m, mix 2/s | 8, 2.4 (9.2), 26 | 6, 2.6 (9.5), 28 |
| bCombat | 175 m, autorifle | 8, 3.1 (9.2), 17 | 6, 3.4 (9.5), 23 |
| bCombat | 175 m, 2 rifles | 8, 3.7 (9.2), 28 | 6, 3.8 (9.5), 26 |
| native, open | 100 m, 1.5 m | 8, 15.0 (15.0) | 4, 15.0 (15.0) |
| native, open | 100 m, cover | 8, 15.0 (15.0) | 4, 15.0 (15.0) |
| native, open | 175 m, mix 1/s | 10, 9.1 (9.3) | 6, 9.2 (9.1) |
| native, open | 175 m, mix 2/s | 10, 9.1 (9.3) | 6, 9.2 (9.1) |
| native, open | 175 m, autorifle | 10, 8.8 (9.3) | 6, 9.1 (9.1) |
| native, open | 175 m, 2 rifles | 10, 8.3 (9.3) | 6, 8.6 (9.1) |

No conclusion changes at 60 fps. The one shift larger than lane-to-lane noise is bCombat at 100 m and 1.5 m: 0.40 against 0.30 of control, n = 4 against 8.

### Fire at a place

Case A1. The rifleman's rounds were counted in each window. "Aim" is how far from the remembered point his rounds were aimed during the command. n = 2 lanes per arm and command.

| Command at 13 s, enemy behind the wall since 8 s | bCombat: rounds 13–28 s | aim off the point | Native: rounds 13–28 s |
| --- | --- | --- | --- |
| none | 0, 0 | | 0, 0 |
| `doSuppressiveFire` at him, still visible (`dsfSeen`) | 17, 18 | 2.5–3.1 m | 15, 16 |
| `doSuppressiveFire` at him, hidden (`dsfObj`) | 20, 17 | 1.0–1.4 m | 16, 19 |
| `doSuppressiveFire` at the remembered position (`dsfPos`) | 18, 17 | 1.0–1.6 m | 17, (leader's `ATTACK` first) |
| `doSuppressiveFire` at a bare position 25 m off (`dsfBare`) | 15, 18 | 23–24 m (the bare point) | 16, 18 |
| `doTarget` him, then `suppressFor 15` (`sfTarget`) | 0, 1 | | 0, 1 |
| `doWatch` the remembered position, then `suppressFor 15` (`sfWatch`) | 1, 1 | | 0, 1 |
| hidden by `hideObjectGlobal` and moved 40 m: `doSuppressiveFire` at the position (`dsfGone`) | 15, 15 | 0.6–0.8 m | 14, 16 |
| the same: `doWatch` + `suppressFor` (`sfGone`) | 15, 15 | 5.1–5.6 m | 16, 16 |

**Supporting observations:**
- **The memory point.** `targetKnowledge` select 6 tracks the enemy's true position: 0.0 m error 5 s after he is moved behind the wall, `memFromNow` 0.1 s. This held in every lane, both arms.
  - The "remembered" position is therefore where he is, not where he was last seen. This matches [engine knowledge](engine_knowledge.md#hidden-displacements): an 18 m teleport about 2 s after sight was lost was reflected at once, but one after about 10 s was not. Here he was teleported while still in sight. So the probe shows fire at a fresh memory point only. *Verify* fire at a stale one.
- **The `Gone` arms are not a valid hidden test.** With `hideObjectGlobal` nothing stood between the two soldiers' eyes (the probe's `checkVisibility` ray read 1.00 at 8.5–27.5 s). `suppressFor` then fired normally (15–16 rounds), so the engine still engaged the hidden soldier.
- **How the command ends.** Where nothing else intervened, the `Suppress` command ended by itself.
  - **Ending in no command.** It ended at 28.5 s, 15 s after the order at the probe's 0.5 s sampling. He then switched to `MOVE` with `doFollow` at 40 s.
  - **Ending in `ATTACK`.** It ended earlier, at 23–27.5 s.
  - **bCombat.** 10 of 13 lanes ended in `ATTACK`. In 9 of those 10 he kept firing, 15–19 rounds in each later window, stayed in `ATTACK` through `doFollow` at 40 s, and moved under 8 m in all.
    - The exception had `doWatch objNull` at 28 s and stopped firing (n = 1).
  - **Native.** 5 of 14 lanes ended in `ATTACK`. In all 5 he kept firing, including one with `suppressFor 0` at 28 s.
- **The leader's `ATTACK`.** In 7 of 28 lanes in each arm the engine's team leader sent the rifleman to `ATTACK` before 13 s (8.5–12 s), so the command never took; in one more lane that had no command it came at 16 s. He moved 15–96 m.
- **The end methods are inconclusive in A1.** `suppressFor 0`, `doWatch objNull`, `doTarget objNull`, `doStop`, `doFollow` and `doMove` were applied at 28 s, after most `Suppress` commands had already ended.

**Ending it early and handing back** (case F2; the native arm is its repeat F2b).
- **The sequence.** `doSuppressiveFire` was aimed at the remembered position at 13 s. The end method came at 18 s, 5 s into the command, and `doFollow` at 30 s.
- **`/noattack` lanes.** In these the group had `enableAttack false`.
- **The first native run is invalid.** In all 24 lanes nobody moved, the rifleman did not fire before the command, and the leader never walked. Its repeat, F2b, behaved like A1.
- **Valid lanes.** A lane counts when the command took, that is when the leader had not sent the rifleman to `ATTACK` before 13 s.

| End method at 18 s | Arm | Valid / lanes | Rounds 18–30 s | Then | After `doFollow` at 30 s |
| --- | --- | --- | --- | --- | --- |
| none (`keep`) | bCombat | 2 / 3 | 14–15 | `ATTACK` at 25.5–27.5 s (2) | stays in `ATTACK`, 21–22 rounds in 30–45 s |
| | native | 2 / 3 | 14 | no command at 28.6 s (2) | `MOVE`, 0 rounds, follows |
| `suppressFor 0` | bCombat | 3 / 3 | 15 | `ATTACK` at 26–28 s (3) | stays in `ATTACK`, 22–23 rounds |
| | native | 3 / 3 | 11–14 | `ATTACK` at 24–26.6 s (2), no command (1) | `ATTACK`: 22–23 rounds; no command: follows |
| `doStop` | bCombat | 2 / 3 | 14 | `ATTACK` at 26–28 s (2) | stays in `ATTACK`, 21–22 rounds |
| | native | 3 / 3 | 12–14 | no command (3) | follows |
| `doFollow` | bCombat | 3 / 3 | 13–14 | `ATTACK` at 25–27.5 s (3) | stays in `ATTACK`, 21–23 rounds |
| | native | 3 / 3 | 12–14 | `ATTACK` (1), no command (2) | `ATTACK`: 22 rounds; no command: follows |
| `doMove` 10 m east | bCombat | 2 / 3 | 14–15 | `ATTACK` (1), no command (1) | `ATTACK`: 22 rounds; no command: follows |
| | native | 2 / 3 | 13–14 | `ATTACK` (1), no command (1) | `ATTACK`: 21 rounds; no command: follows |
| `doTarget objNull` | bCombat | 0 / 1 | | | |
| | native | 1 / 1 | 15 | `ATTACK` at 26.6 s | stays in `ATTACK`, 22 rounds |
| **`doWatch objNull`** | bCombat | 2 / 2 | **0** | `Suppress` until 28.5 s, then no command | **`MOVE`, 0 rounds, follows** (10.6–19.7 m) |
| | native | 2 / 2 | **0** | the same | **follows** (15.3–18.9 m) |

- **`doWatch objNull` is the only method tried that stops `doSuppressiveFire`, in both arms.** He stopped firing at once: 4 of 4 lanes here, and the one A1 lane where it came after `ATTACK`. In all 4 F2 lanes he then took no `ATTACK` and followed his leader.
  - The other five methods left the firing (11–15 rounds in the next 12 s) and the 15 s command running (22 lanes).
  - `currentCommand` still reads `Suppress` until its natural end, so it is not a reliable sign that he is firing.
- **The `ATTACK` after `Suppress`.** In plain Arma it is the group's attack.
  - With attack enabled it came in 7 of 13 lanes (A1: 5 of 14). With `enableAttack false` it came in 0 of 5.
  - In bCombat it came in 9 of 9 attack-enabled lanes without `doWatch objNull` (A1: 10 of 13), and in 4 of 5 `/noattack` lanes. So with bCombat something besides the group's attack issues it. That is most likely bCombat's own engagement, but this is *verify*.
  - `enableAttack false` did prevent the leader's early `ATTACK` in both arms: 0 of 14 `/noattack` lanes, against 6 of 34 others.
- **A soldier in that `ATTACK` cannot be handed back with `doFollow`.** That held in 20 of 20 lanes here and 15 of 15 in A1. He keeps firing, 21–23 rounds in 15 s. Even after `doWatch objNull` had stopped his firing, he stayed in `ATTACK` (A1, n = 1).

### Why the level stays at 5–10 under a squad's fire

The level counts `Suppressed` windows. It loses 1.35 points a second behind cover once a second passes without one, so its steady value is set by close passes per second on that one soldier:

| Close passes on him a second (cells) | Mean level under fire |
| --- | --- |
| 0.33 (one real rifleman dedicated to him at 175 m, who also struck him 0.5 times a 10 s) | 12 |
| 0.8 (scripted mix, 1 round a second) | 14 |
| 1.0 (scripted, 1.5–3 m, at 100–300 m) | 14–17 |
| 1.4–2.0 (scripted, 2 rounds a second) | 26–37 |
| 2.9–3.9 (scripted, 4 rounds a second) | 45–50 |

Rounds that strike his cover are not passes. Rounds that hit him are not passes either, but each hit adds 15 points. That is why two real riflemen, who struck him 1.7 times a 10 s, gave a level of 28 from only 0.55 passes a second.

A level of 5–10 is below what a single rifleman gives when he fires only at that enemy. So in the covering-fire run the enemy most likely received a few close passes per 10 s at most: the squad's rounds were spread over several enemies, struck their cover, or passed wide.

The events themselves were not lost. In this study every scripted round that flew on past him within 5 m arrived as `Suppressed`: 1517 of 1517 within 1.5 m and 1461 of 1464 at 1.5–5 m (bCombat arm). This explanation is an **inference**: the covering-fire run did not record passes per enemy.

The answer to "why is the response flat?" is therefore partly the giving end. The same fire concentrated on one man would cut his rounds by more than half.

### Engine facts

These come from Arma 3 2.22, Linux x64 dedicated, no headless client. Each was confirmed by a probe in this study.

- **`Suppressed` radius.** The event fires for a rifle bullet passing within about 6 m (`suppressionRadiusBulletClose = 6`). In the calibration a 5.99 m pass arrived and a 6.98 m pass did not, and the event's distance is close to the pass.
- **Impacts.** A round that strikes something within 3 m of the soldier, his cover or the ground, gives no `Suppressed`: 1 of 2,144 rounds (curve lanes).
- **A strike on his cover** gives about one danger-queue explosion cause (4) at 1–2 m (calibration danger spy).
- **Hits with damage off.** A hit on a damage-off soldier gives 2–3 danger-queue hit causes (2), and his `Hit` event handler did not fire.
- **Scripted rounds.** A round created with `setShotParents` gives the same `Suppressed`, `getSuppression` step and alerting as a real round.
- **`getSuppression`.** It steps by 0.03–0.07 for a pass within 3 m and not at all beyond.
- **`doSuppressiveFire`.** Aimed at a position, it fires at it with the target hidden behind a wall (both arms). Its `Suppress` command lasts 15 s.
  - `doWatch objNull` stops the fire at once.
  - `suppressFor 0`, `doStop`, `doFollow`, `doMove` and `doTarget objNull` do not.
- **`suppressFor`.** After `doWatch` on the position or `doTarget` on the hidden enemy, it fires 0–1 rounds in 15 s.
- **`enableAttack false`.** It stops the leader sending the soldier to `ATTACK`, and in plain Arma also the `ATTACK` that follows `Suppress`.
- **`targetKnowledge` select 6** followed a 12 m teleport made while the enemy was in sight: 0.0 m error 5 s later.
- **Plain Arma behind `Land_CncBarrier_F`** lies prone, out of sight, and never fires.
- **`idleFPSLimit`.** Set in `server.cfg`, it sets a client-free server's frame rate: 60 gave 61–63 fps.

**Still to verify:**
- what `suppressionRadiusHit = 8` does
- which point of the body the 6 m is measured from: a 7.0 m pass from the eyes of a crouched soldier arrived
- whether select 6 goes stale with a longer hide
- who issues bCombat's `ATTACK` after `Suppress`
- whether rounds striking his cover cost aim

## Implications

**Findings.**
1. With bCombat, close passes do reduce a covered soldier's fire, strongly and at every range from 50 to 300 m. One pass a second cuts it by 56–78 %. About three a second (the mix at four rounds a second) nearly silences him. bCombat's response is far stronger than plain Arma's, which needs about 2.5 passes a second to lose a quarter of its fire.
2. The cut in his rate runs through posture and position (ducking below the barrier, lying down, short moves), not through the level. His hits fall further than his rounds: 2–33 % of control at 100–200 m under one pass a second (n = 4). Whether the level's accuracy scaling or his posture causes that is not separated.
3. Rounds that strike a soldier's cover do not suppress his rate in either arm. They give no `Suppressed`, and in bCombat only the 2-point explosion cause. A loss of aim at 50–100 m is possible (n = 4).
6. Plain Arma's suppression acts on aim, not rate. It took passes within 1.5 m, or two to four rifles, to cost it a third to two thirds of its hits.
4. The commands of bCombat's own suppressive burst for an unseen enemy (`doWatch` on the perceived position, then `suppressFor`) fire nothing once the enemy is out of sight. `doSuppressiveFire` at the perceived position does fire, at the position, in both arms.
5. A suppressed bCombat soldier's fire is reduced for 10–25 s after the stream stops: little at 50 m, more at 100 m, and most at 200–300 m.

**Where a change belongs.**
- **The giving end: yes.** Covering fire fails at 170 m mostly because too few close passes reach each enemy. This is inferred from the level, not counted. Two levers follow:
  - (a) Concentrate fire on one perceived enemy rather than spreading it. The individual decision would prefer the enemy who is firing at the mover or at the soldier.
  - (b) Let bCombat's suppressive burst keep firing at a hidden enemy's perceived position with `doSuppressiveFire`.

  Both are individual decisions and need no squad planner. Both need a plan for command ownership:
  - `doSuppressiveFire`'s `Suppress` lasts 15 s by itself.
  - In bCombat it usually turns into an `ATTACK` that ignores `doFollow`, even with `enableAttack false`.
  - `doWatch objNull` stops the firing at once. Given before the `ATTACK`, it leaves the soldier free to follow `doFollow` (both arms, n = 2 each). No other end method tried did either. An owner would end the burst with `doWatch objNull` well before the 15 s run out.
  - Who issues bCombat's later `ATTACK`, and whether it can be released, is *verify*.

  Perceived knowledge only: aim at `targetKnowledge` select 6 or the bCombat memory point, never at the enemy object's true position. *Verify* that select 6 is not true position once knowledge really decays; here it tracked him behind the wall.
- **The receiving end: no level tuning.** Raising `bcombat_penalty_bullet` three-fold doubles the level and only modestly deepens the cut. It also slows the recovery of a level that does not govern his rate. Its effect on his hits was not measured with the posture held constant.
  - The one receiving-end gap is the cover strike. A soldier whose cover is being chewed by rounds ignores it in both arms.
  - Whether that should duck him is a design choice. The evidence here is only that it does not.
- **The mover: later, not first.** The lulls are real. A suppressed bCombat soldier's longest pause is 8–19 s of every 20 s under fire, and his fire stays reduced 10–25 s after. A mover could time his run to them using perceived cues, such as how long since the last round passed him or since that enemy last fired.
  - But the lulls exist only where the fire reaches the enemy. At the covering-fire run's 5–10 level they do not.
  - Fix the giving end first, then measure the mover's exposure again.

**What would change the conclusion.**
- **His accuracy.** His hits do fall further than his rate. If the open-lane bCombat cells, which hold his posture constant, show the same loss of aim with hits counted, the level matters for aim. In that case tuning it would change hits, not rate.
- **Other cover.** Other cover shapes (walls, windows, rocks) may give different posture effects. This study used one low barrier.
- **Damage.** With damage on, the 0.1–1.7 hits a 10 s from real shooters would wound or kill him, which changes the comparison entirely.

## Limits

- **Damage off** for every soldier. The shooters' own Arma `SUPPRESSION` was off, so his fire did not change theirs. One rifleman class at skill 0.5. No player or headless client.
- **His hits on his target are unknown in A1, B1 and K60.** An SQF name clash (`_hits` and `_hitS` are the same variable) overwrote the count with the rounds that struck him. The reader prints `nan` for logs from those revisions. Only F1 counts them: n = 4 per cell, with no bCombat open lanes, so the level's effect on aim is not separated from posture.
- **One cover object**, `Land_CncBarrier_F`. Plain Arma's curve could be measured only in the open, because the barrier hides it completely. So the arms are compared at the response (share of control), not lane for lane.
- **Frame rate.** The main run was at the harness's 30 fps, while a player's server runs at about 70. The 60 fps repeat matched, but only for the key cells and with n = 4–6.
- **The main run's frame rate is an end-of-lane snapshot.** The per-wave minimum (`fpsmin`, `ratiomin`) was added only for the follow-ups.
- **Fire at a place.**
  - The leader confound: about 1 lane in 4 got the leader's `ATTACK` before the command.
  - The `Gone` hide did not hide him from the engine.
  - n = 2 per arm and command in A1, and 2–3 per end method in F2.
  - F2's first native run froze and was replaced by its repeat F2b.

## Status and next checks

Complete as of 23 December, 15:50.

**Runs:**
- the pilot
- the main run, A1, B1 and K60
- the follow-ups F1, F2 and F2b

Every log reports `PASS test_probe` and 0 RPT script errors. The first F2 native run froze and is replaced by F2b. Raw logs stay in the study's worktree under `tmp/fe/` (ignored), with the reader output in `tmp/fe/tables-*.md`.

**Smallest next checks, if a plan needs them:**
- **bCombat's open lanes with hits counted** (A1's last curve call, with the current probes). This separates the level's effect on aim from posture.
- **`doSuppressiveFire` through bCombat's own burst against an enemy hidden for 10 s or more**, with `doWatch objNull` as the end. This tests a stale memory point and command ownership in the real executor.
- **Who issues bCombat's `ATTACK` after `Suppress`.** Look for it in a debug-level RPT of a `/noattack` lane.
