# Hand grenades and the wall in front of the thrower

**Question** (25 December 2026): a soldier who held cover 1.3 m behind a 2.4 m wall threw a hand grenade into it in 8 of 8 lanes ([side finding](step_and_corner.md#side-findings)). How often does that happen, from which distances, and what repairs it?

**Answer.** bCombat's check before a throw looks along a line 0.33 to 0.37 m higher than the grenade flies. A wall whose top lies in that gap passes the check and sends the grenade back.

- **Among walls it matters.** In close fights 32 of 325 grenades (10%) burst within 8 m of the thrower, every one with something over 1.2 m high ahead of him. Within a second 19 throwers and 11 of their own side were dead, against 54 enemies killed by all 325.
- **In the large benchmark fights it does not show**, because nobody throws there: no hand grenade in 8 watched fights, and at most 4 of 1,196 throws in 300 stored ones.
- **One more ray repairs the check,** and is built on this branch. In the lanes the check now passes no throw that comes back (36 before). In the close fights 12 of 305 (4%) still burst near him, and 8 throwers died.

## What happens

`bcombat_fnc_throw_envelope` asks a line from the thrower's eye up at 45° and one from the enemy's eye to the same point. The grenade leaves elsewhere (720 throws, `lanes`):

| | Eye over his feet, m | The hand lets go: ahead, up, m | The line of the throw passes under the eye by, m |
| --- | --- | --- | --- |
| Kneeling | 1.05 | 0.98, 1.70 | 0.33 |
| Standing | 1.53 | 0.97, 2.13 | 0.37 |
| Prone | 0.38 | 0.83, 1.48 | −0.28, it is higher |

It leaves at 45° and then falls away from that line, 0.45 m after 3 m on a throw of 20 m. Height includes the half metre bCombat adds as the grenade leaves.

So for each height of wall there is a band of distances, a few tenths of a metre wide, where the check is wrong. Each throw at 20, 30 and 42 m:

| Top of the wall | Kneeling, the check passes and it comes back | Standing |
| --- | --- | --- |
| Up to 1.3 m: sandbags, barriers | never | never |
| 1.6 m | at 0.8 m | never |
| 2.4 m | at 1.4 m always, at 1.8 m 1 of 3 | at 1.1 and 1.2 m |
| 2.6 m, container | at 1.8 m | at 1.1 and 1.4 m |
| 3.4 to 4 m | at 3 m | at 2.3 m |
| House front | never, refused up to 3.4 m | at 3.4 m |

Closer than the band the check refuses, farther away the grenade gets over. Prone soldiers hit only the 3.4 m wall, twice at 3 m.

## How often

**In fights already held** (`stored.py`, 300 fights of 24 against 24): the rows give a soldier's place and that he is throwing, but not what, nor where it lands. A living enemy was within 45 m, the most for a hand grenade, in 0.09% of the soldiers' time. 4 of 1,196 throws had one that near. The rest are smoke. Eight fights watched for the purpose (`fights`) had 32 smoke grenades and no hand grenade.

**Where they do throw** (`close`: eight fields a mission, six against six, 52 m apart among 24 walls, fences and small houses; 64 fights a build):

| | Master `76455a41` | With the ray |
| --- | --- | --- |
| Hand grenades thrown by bCombat | 325 | 305 |
| Something over 1.2 m high within 6 m ahead of the thrower | 150 | 121 |
| Burst within 8 m of him | 32 (10%) | 12 (4%) |
| Dead within 1 s of the burst: himself, his own side | 19, 11 | 8, 4 |
| The same: enemies, by all grenades | 54 | 61 |

The difference in grenades that come back is 3.0 standard errors. The deaths move the same way and are too few to size alone.

**Where bCombat's cover puts him:** of the 150 throwers with something high ahead a quarter stood within 1.3 m of it, half within 1.8 m. That is where the bands of 1.6 to 2.6 m walls lie. The fault takes 6 of 16 throws made under 1 m from it, 11 of 37 at 1 to 1.5 m, 7 of 33 at 1.5 to 2 m and 8 of 64 beyond.

## The repair

One ray more in `bcombat_fnc_throw_envelope`, asked last and so only where the throw would have been allowed. It covers the first four metres, from 0.11 m under the eye to 0.45 m under the arc's height at that point. Prone, where the hand is above the eye, it is not lowered.

| Lanes, 720 throws a build | Passes, gets over | Passes, comes back | Refuses, would get over | Refuses, would come back |
| --- | --- | --- | --- | --- |
| Master | 405 | 36 | 30 | 249 |
| With the ray | 383 | **0** | 56 | 281 |

- It costs about one good throw in twenty, at the edge of the bands. Over sandbags and low barriers it is 3 of 216.
- Smoke asks the same check. It is thrown only at an enemy the soldier sees, so nothing high stands ahead of him, and the ray changes nothing there.
- [`test_throw_over_wall`](../../tools/test_harness/bcombat_test.VR/tests/test_throw_over_wall.sqf) holds both sides: three walls it must refuse, which master allows, and four it must allow, thrown over for real.

**What is left, as a plan only.** Of the 12 that still burst near him, three left after something had changed so that the check, asked again, said no. In the half of the fights where the direction was logged, two of five left 20° or more off the enemy. The check is asked when the throw is decided and the grenade leaves 0.4 to 1.2 s later. Smoke asks again just before the hand opens, hand grenades do not. Asking there too would be the next step: in `bcombat_fnc_task_throw`, beside `bcombat_fnc_may_open_fire`, with the throw given up when the answer is no. It changes when a soldier gives up a throw, so it is not built here.

## Limits

- Flat ground, and walls set in rows of right angles. The close fights are built to bring grenades and walls together. They size the fault where it can happen, not how often a mission brings it.
- The direction is the enemy's place as the throw task knows it. The roof over a soldier was not looked at.

## Reproduce

```sh
python3 docs/research/probes/throw_at_wall/run.py lanes --out DIR [--ref 76455a41]
python3 docs/research/probes/throw_at_wall/run.py close --missions 4 --out DIR [--ref 76455a41]
python3 docs/research/probes/throw_at_wall/run.py fights --missions 2 --out DIR
python3 docs/research/probes/throw_at_wall/read.py lanes|close|fights DIR...
python3 docs/research/probes/throw_at_wall/stored.py .hemttout/test/ab --most 300
```

`lanes` with `--ref 76455a41` gives the faults of master, without it the build with the ray. `close` was run twice for each build. Raw records are not in the repository: `.hemttout/sc/tw_…` of the worktree of `claude/throw_at_wall`. Cost: 30 missions, 1.2 process hours, at normal speed. Discarded: four fights stopped by hand for a fault in the observer.
