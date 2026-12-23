# What incoming fire does to a soldier's own fire

[Research queue](README.md) · Last updated 2026-12-23 · Tested ref `c1302e7` (master `c95a855`, bCombat 1.28, plus harness fixes) · Arma 3 2.22 Linux x64 dedicated, CBA 3.20 · [Probes and reader](probes/fire_effect/README.md)

## Answer

DRAFT

## Question and scope

The maintainer wants squad fire and movement to emerge from individual decisions: some soldiers move while the others' fire keeps the enemy's heads down. That works only if being fired on changes what the enemy does. A covering-fire prototype on `claude/covering_fire` found that at 170 m the squad's fire on the enemy had no relation to the enemy's fire at a runner (r = −0.04 over 56 crossings), with the enemy's bCombat suppression level at 5 to 10 of 100 and Arma's own `getSuppression` at 0.01 to 0.09. This study asks:

1. **The response curve.** For a rifleman behind low cover firing at a visible target, how do his rounds, hits, stance, exposure and bCombat level respond to a controlled stream of rounds at 50 to 300 m passing 0.5 to 6 m away or striking his cover, and how fast do they recover? With bCombat and with plain Arma.
2. **What feeds bCombat's level**, by how much, how it decays, what it does, and why it stays at 5 to 10 under a squad's fire at 170 m.
3. **Does it scale** with one, two and four rifles and an automatic rifle at 150 to 200 m?
4. **Fire at a place.** Do `suppressFor` and `doSuppressiveFire` fire at a remembered position with the enemy out of sight, and can `doSuppressiveFire`'s `Suppress` command be ended and handed back?

The decision it informs: whether to change the receiving end (suppression that bites), the giving end (fire at a known position), the mover (timing a run to the enemy's lulls), or nothing. Out of scope: any change to weapons, skills, dispersion, damage or animation speed.

## Prior evidence

- **Covering fire** (`git show claude/covering_fire:docs/plans/covering_fire.md`, not merged). On master the squad already fires 20–30 % more while a man runs and 2.6 to 3.1 of 4 settled soldiers fire, so there is almost nobody to recruit. Its engine probe found that at 170 m an engaged rifleman fires 9 to 10 rounds in 8 s whether left alone, given `suppressFor` or given `doSuppressiveFire`, and that `doSuppressiveFire` leaves `currentCommand` at `Suppress` after `suppressFor 0` and `doWatch objNull`. Its hidden-target variant failed to hide the target.
- **`suppressFor` at a bare position** ([tactical roadmap](../tactical_roadmap.md), T7 notes): measured then as needing an engageable target; it fired nothing at a bare position, and cover spawned in front of a stationary enemy drew no fire. Not re-verified since.
- **Event delivery** ([event_delivery.md](event_delivery.md)): `Suppressed` was never observed for friendly rounds; the engine's `getSuppression` is not the addon's level.
- **Game configuration** (unpacked from the seeded server's `weapons_f.pbo`, 23 December): rifle and machine-gun bullets (`B_556x45_Ball`, `B_65x39_Caseless`, `B_762x51_Ball`) have `suppressionRadiusBulletClose = 6` and `suppressionRadiusHit = 8`; the base `BulletBase` has 2 and 4. Semi-automatic AI fire uses `aiRateOfFire = 2` at `aiRateOfFireDistance = 500`.
- **Code** at `c1302e7`: the `Suppressed` handler (`bcombat_fnc_eh_suppressed`, [event_handlers.sqf](../../addons/main/lib/event_handlers.sqf)) is the only bullet sensor; `bcombat_fnc_bullet_incoming`, `bcombat_fnc_calc_bullet_penalty`, the recovery and the stance resolver are in [suppression.sqf](../../addons/main/lib/suppression.sqf), the accumulation in [fsm.sqf](../../addons/main/lib/fsm.sqf). How the level is fed and what it does is [below](#what-feeds-bcombats-level-and-what-it-does).

## Reproduction

Every measurement is a disposable dedicated server on this host (32 cores, shared with four other agents' runs through the queue in `tmp/overnight/arma_run.sh`), one mission per launch, no headless client, no players. Two arms, built by [run.py](probes/fire_effect/run.py):

- **bCombat**: CBA and the bCombat build of `c1302e7` with its default settings (the test mission's settings file is dropped), every soldier at full detail (`bcombat_degradation_distance = -1`, as for soldiers near a player), and only the west side in bCombat's scope (`bcombat_allowed_sides = [west]`), so that the east soldiers who are the stimulus behave alike in both arms.
- **Native**: no mods at all, the game's own danger FSM.

**The lane** ([common.sqf](probes/fire_effect/common.sqf)). A west `B_Soldier_F` stands behind a `Land_CncBarrier_F` 1.3 m in front of him (the low barrier of `bench_covering_fire`), group COMBAT and YELLOW, facing north, damage off. An east `O_Soldier_F` stands in the open at the lane's range due north, damage off, `PATH` and Arma's `SUPPRESSION` off, combat mode BLUE so he never fires on his own. Each knows the other (`reveal 4`). Lanes are 1.5 km apart. A wave holds one lane of every cell, so all cells share the server's load.

**Open lanes.** Plain Arma's soldier lies down behind the barrier, where it hides him completely: he never fires and nobody can fire at him ([below](#plain-arma-behind-the-barrier)). Plain Arma's curve is therefore measured with the same lane minus the barrier (cells marked `open`), and bCombat is measured both ways at 100 and 200 m. In an open lane a "cover" round strikes the ground 1.3 m in front of him.

**The stimulus.** Scripted `B_65x39_Caseless` rounds (the rifle's own 6.5 mm) created 1.2 m in front of the east soldier's eyes with `setShotParents [him, him]` and 800 m/s, aimed at a point a set distance from the subject's eyes, perpendicular to the line of fire at a random angle from his right over his head to his left, with an allowance for drop. "Cover" rounds strike the barrier's face half way up. The observer measures each round's closest approach to the subject's eyes (frame segments), where it struck, the `Suppressed` event's distance, `getSuppression` and the bCombat level before and 0.6 s after, and bCombat's penalty for the window. The scripted source is checked against a real one [below](#scripted-and-real-rounds).

**Timeline** ([curve.sqf](probes/fire_effect/curve.sqf)), 5 s bins: 0–5 s acquisition; 5–20 s **before**; 20–40 s **under fire**, one round a second (± 15 %) unless the cell says otherwise; 40–65 s **after**. Per bin: the subject's rifle rounds, where each first struck (an east soldier, his own barrier, anything else; projectile `HitPart`), `Suppressed` events, the danger-queue causes besides them that feed bCombat's level (an explosion within 30 m, a hit), the bCombat level and `getSuppression` (0.5 s samples), stance shares, and whether his head and chest were exposed to the east soldier's eyes (FIRE-LOD rays). Rates are given per 10 s.

**Real shooters** (cells `real:…`): east soldiers who engage the subject on their own, YELLOW from 20 to 40 s and BLUE outside it, `SUPPRESSION` off so that his fire does not change theirs: one rifleman (`r1`), two (`r2`), four (`r4`), one autorifleman (`ar`), or an autorifleman and a rifleman (`ar2`).

**Fire at a place** ([place.sqf](probes/fire_effect/place.sqf)). A west rifleman in the open with his team leader (holding fire, `PATH` off) 6 m behind; an east rifleman in the open 120 m north. At 8 s the east soldier is moved behind a 16 m wall of `Land_CncWall4_F` 12 m to the side (or, in the `Gone` arms, hidden with `hideObjectGlobal` and moved 40 m further away); at 13 s the arm's command, aimed at the rifleman's remembered position (`targetKnowledge` select 6, 1.4 m above the ground); at 28 s the end method; at 40 s the leader walks 15 m east and the rifleman is given `doFollow` him; 55 s end.

Commands (exact parameter lists in the [resume](#resume)):

```sh
tmp/overnight/arma_run.sh small python3 docs/research/probes/fire_effect/run.py ARM batch.sqf --case A1 --params "$(cat paramsA)" --timeout 1800
python3 -I docs/research/probes/fire_effect/read.py curve LOGS        # and rounds, calib, place
python3 -I docs/research/probes/fire_effect/model.py                  # the level model
```

## Results

### What feeds bCombat's level and what it does

From the code of `c1302e7` ([suppression.sqf](../../addons/main/lib/suppression.sqf), [fsm.sqf](../../addons/main/lib/fsm.sqf)); the numbers are confirmed by the probes [below](#the-cost-of-one-pass) where marked.

**What raises it.** Only a close pass the engine reports through `Suppressed` (within 6 m of the soldier for rifle and machine-gun bullets, or an impact within 8 m), a hit (`Hit`, 15 points), an explosion within 30 m (2 points at most), and a SAFE or CARELESS ambush. Contact, a casualty, a scream and distant gunfire raise alertness instead, which never touches accuracy. The danger queue's own "bullet close" cause is ignored.

**One window, one penalty.** The first pass more than 0.1 s (`bcombat_incoming_bullet_timeout`) after the last window opened opens a new one. A closer pass inside a window only lifts that window's penalty to its own. The penalty is

`round( (3 × (0.25 + 3.45 / (1 + 0.85 × min(d, 12))) + 5 × bearing/180 + 2 if the shooter is unknown) × high-ground factor × cover × (1 − skill) )`, at least 1,

with cover 0.55 when the line from the shooter's aim point to the soldier's is blocked by hard cover (true behind the barrier even while he fires over it), 0.85 soft, 1 in the open; and the level rises to `ceil(L + (100 − L) × p / 100)`, so by about p while it is low. For a frontal shooter the soldier knows, behind hard cover, at skill 0.5 (`model.py`):

| Pass | 0.25 m | 0.5 m | 1 m | 1.5 m | 2 m | 3 m | 4 m | 6 m |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Points, hard cover | 3 | 2 | 2 | 1 | 1 | 1 | 1 | 1 |
| Points, in the open | 5 | 4 | 3 | 3 | 2 | 2 | 2 | 1 |

**How it decays.** Once a second, but only when no window has opened for a second (every window pushes the next recovery to one second after it): `max(2 × (100 − L)/100 × skill, 1)` points, times 1.35 when hard cover protects him from the threat, 1.0 when the threat is unseen, 0.75 when he stands exposed to a threat he sees. Behind cover that is about 1.35 points a second at any level below 50.

**So the level counts gaps, not rounds.** A stream with gaps of less than a second never lets it recover; one with gaps of more than a second loses each point almost as soon as it is gained. Modelled behind hard cover at skill 0.5 (mean of 20 random streams, ± 15 % jitter in the interval; mean over 20 s / at the end):

| Passes a second | 0.5 m | 1.5 m | 3 m | 6 m | 0.5–4 m |
| --- | --- | --- | --- | --- | --- |
| 0.5 | 4 / 7 | 1 / 1 | 1 / 1 | 1 / 1 | 1 / 1 |
| 0.8 (steady) | | 1 / 1 | | | |
| 1 | 17 / 32 | 6 / 11 | 6 / 11 | 6 / 11 | 9 / 17 |
| 1.2 (steady) | | 13 / 25 | | | |
| 2 | 38 / 65 | 21 / 40 | 21 / 40 | 21 / 40 | 26 / 51 |
| 4 | 62 / 100 | 41 / 81 | 41 / 81 | 41 / 81 | 48 / 91 |

Beyond about 1 m the distance of the pass hardly matters: almost every pass is worth the minimum point. Range does not enter at all, except through how many rounds pass within 6 m and through the stance windows (below).

**What the level does.** Accuracy and spotting: `aimingAccuracy` and `spotDistance` are scaled by `((100 − L)/100)^1.33` (0.87 at 10, 0.68 at 25, 0.40 at 50), the accuracy part softened by half of `getSuppression`. Nothing scales the engine's rate of fire directly. Gates on bCombat's own actions: its danger-queue engagement beyond 50 m and its watch-six help pass only `random 100 > L`; direct return fire needs L ≤ 35 (unless hidden or a machine gunner), a suppressive burst L ≤ 50, return fire after a hit L < 50; a peek ends above 65; at 25 the cover decision switches from "fight" to "evade" and most voluntary actions (initiative, positioning, long strides, contact cover, halt cover) stop. **Posture does not follow the level at all.** Each window opens time windows: for 5–10 s he goes prone, or crouches if low cover blocks the prone muzzle or the enemy is close; then crouches to 15–30 s. And each pass within 3 m makes the cover decision "evade", which can choose to stay and duck below the cover for 3 s after the last pass.

DRAFT

## Implications

DRAFT
