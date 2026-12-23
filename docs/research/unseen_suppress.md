# bCombat's own burst at an enemy out of view

[Research queue](README.md) · Last updated 2026-12-24 · Tested ref `6ce9de3` (master after v1.29) · Arma 3 2.22 Linux x64 dedicated, CBA 3.20 · [Probes and readers](probes/unseen_fire/README.md#bcombats-own-burst)

## Answer

**In large fights the burst mostly does not fire, and that costs almost nothing. No repair was built.**

- `bcombat_fnc_suppress` is nearly always asked to fire at an enemy the soldier cannot see: 94 to 97 % of its bursts in 24 v 24 fights, 89 to 100 % in first contact.
- In 24 v 24, 90 % of those rifle bursts fire no round. In first contact about half do.
- The main reason in large fights is the soldier's own cover. Half of the unseen bursts there point at something hard within three metres of him.
- The obvious repair, `doSuppressiveFire` at the remembered place, is too slow for a burst of 1.5 s and could reach about a fifth of the cases in large fights.
- A silent burst into his own cover was thought to hold a soldier back from other actions. It did so 12 times in 24 missions, for 0.05 to 0.20 s a soldier a minute.

All fights ran on one engine build and one host at 30 fps. Nothing here ran on a Headless Client.

## Question and scope

[The study of fire at an unseen enemy](unseen_fire.md) found that `suppressFor` fires little at an enemy out of sight, and inferred that bCombat's own burst does the same. Is that so through bCombat's function, how often does it arise, and is it worth repairing? Covering fire for a squadmate is out of scope and [closed](closed_contact_prototypes.md#second-attempt-fire-at-a-remembered-place).

## Reproduction

- **Lanes.** Two missions of 270 lanes on flat VR, seeds 1 and 2, every scene mixed into every wave. A settled soldier sees the enemy in the open, then loses him behind reeds, a wall or a low barrier. After one or four seconds the function is called as its callers call it.
- **Fights.** The 24 v 24 scenes on broken ground and in the village, and the first-contact scenes (six riflemen walking into three shooters). The same build ran on both sides, so every mission counts.
- **Burst lengths.** The shipped 1.5 s for rifles and 4 s for machine guns. The test mission's own settings force 0.2 s for rifles.
- **The watcher changes no decision, by construction.** It wraps the functions, runs the originals with the same arguments and returns their result. It gives no command and draws no random number. To ask a refused choice again without the burst it sets one bCombat variable to 0 and back within a single unscheduled call. It was not compared with an unwatched fight. All fights ran at 29 to 30 fps.
- **Unseen** means that `bcombat_fnc_visibility` was 0.5 or less at the call, which is the function's own test.

Every run passed with no script error.

## Results

### On lanes

Rounds in the first 1.5 s, one rifleman, enemy behind reeds or a wall at 60 to 200 m, 36 lanes a cell (24 for `doSuppressiveFire`):

| Last seen | No call | `bcombat_fnc_suppress` | Fire task | `doSuppressiveFire` at the remembered place |
| --- | --- | --- | --- | --- |
| 1 s ago | 1.67 | 2.08 | 1.17 | not run |
| 4 s ago | 1.03 | 1.94 | 0.33 | 0.92 |

- **It does fire on a lane, but it adds little.** Arma goes on firing by itself for a few seconds after losing sight. The burst adds about one round at four seconds, and 0.56 of its 1.94 rounds went within 3° of the place.
- **Nothing follows.** With knowledge four seconds old no round was fired from 4 to 14 s, with or without the burst. `doSuppressiveFire` fired 11 there.
- **The fire task fires less than doing nothing** at four seconds: silent in 31 of 36 lanes, against 9 of 36 with no call. It switches `AUTOTARGET` off. That this is the cause is *inferred*.
- **In the open** all three gave 2.3 to 2.4 rounds.
- **Real trigger**, three rounds passing close by: 1.17 rounds at a hidden enemy he already knew (24 lanes). At a shooter he had never seen, none in 24 lanes, with a burst laid in one.

### In whole fights

| | 24 v 24 | First contact, shipped scenes | `hidden_120_lethal` |
| --- | --- | --- | --- |
| Runs | `ab1-3a9015420c80`, `ab1-926070fc96b8` | `ab1-9821efb7d856`, `ab1-04c0ab0f6d28` | `ab1-a1f643f932ad` |
| Missions | 16 | 16 | 8 |
| Bursts | 969 | 473 | 441 |
| Begin without a view | 928 | 419 | 440 |
| Unseen rifle bursts without a round | 91 and 90 % | 49 and 51 % | 53 % |
| Rounds in an unseen rifle burst | 0.11 and 0.12 | 1.01 and 1.04 | 0.91 |
| Unseen bursts whose line stops within 3 m of him | 493, of which 472 silent | 133 | 114, of which 104 silent |
| Share of all rounds fired in bursts | 1 % | 4 and 5 % | 11 % |

`ab1-9821efb7d856` also ran variants without bCombat or without cover. Only its 8 missions of `open_200`, `cover_200_lethal`, `cover_80_lethal` and `hidden_120_lethal` are counted. The later run has `open_200_lethal` in place of `open_200`.

- **The callers.** In the first 24 v 24 run 275 of 450 unseen bursts came from return fire, 164 from a fire task and 11 were voluntary.
- **An open line is not enough in a large fight.** 99 of the 142 unseen bursts with an open line were silent too. Why was not found.
- **Seen bursts are often silent as well**: 32 of 51 rifle bursts in the first two runs. A line check does not explain them. All 32 had an open line, and 19 of those soldiers were turned more than 30° away.

### What stands in the way of the obvious repair

| Obstacle | Belongs to | Evidence |
| --- | --- | --- |
| It starts late | The command | First round after 1.7 s (median, 219 lanes with bCombat) and 1.8 s (99 lanes of plain Arma), from this study and the last. In 1.5 s it fired 0.33 rounds. It would need bursts of three to four seconds |
| The line must be open | The command | In the first 24 v 24 run about 98 of 450 unseen bursts had a line that was open or ended near the place |
| An order given meanwhile is lost | The command | [Measured earlier](unseen_fire.md#orders-and-new-enemies-while-it-runs). Only a short burst bounds it, which conflicts with the late start |
| A round passed 0.73 m from a squadmate | Partly the prototype | The early round during the turn is the engine's. The prototype's safety corridor did not cover the turn, and could |

**Safety on master today.** 15 of 210 rounds of unseen bursts in 24 v 24 had a line within 1.5 m of a friendly, and 9 of 1,130 in first contact. This is geometry alone and ignores walls and ground between them. Any later rule needs this as its baseline.

### What a silent burst holds back

While a burst runs, several of bCombat's other choices wait for it. A smaller repair would refuse a burst that points into the soldier's own cover, to free him for that time. The watcher therefore asked every choice refused during a burst again, as if there were no burst.

| Bursts into his own cover | `hidden_120_lethal` | Four lethal first-contact scenes | 24 v 24 |
| --- | --- | --- | --- |
| Run | `ab1-a1f643f932ad` | `ab1-04c0ab0f6d28` | `ab1-926070fc96b8` |
| Bursts | 114 | 72 | 244 |
| Seconds they lasted, a soldier a minute | 0.92 | 0.59 | 0.42 |
| Choices held back, other than a further burst | 3 | 3 | 6 |
| Seconds until that choice was looked at again, a soldier a minute | 0.20 | 0.20 | 0.05 |
| Further bursts refused | 30 | 14 | 20 |
| Next burst by the same soldier, into his own cover again | 49 of 78 | 27 of 48 | 139 of 172 |

- The 12 choices were 3 longer stays in cover, 3 looks or shots on his own initiative and 6 moves to a better position.
- A choice not looked at again within 15 s counts as 15 s. The dead are still in the denominator, so the figures for the living are somewhat higher.
- The limit set before these three runs was about one second a soldier a minute. Below it the refusal was not to be built. In the first set, two missions of `hidden_120_lethal` had given 1.02 s for how long the bursts lasted, which is why that scene was run again with eight.

## Implications

- **Leave the burst as it is.** It is mostly a wasted command in large fights. It is not why soldiers are static after taking cover.
- **Do not swap in `doSuppressiveFire`** at the shipped length.
- **Take it up again if** a soldier first gets a reason to rise or step out to fire at a place he remembers, so that the line is open, or if bursts become several seconds long for another reason.
- The fire task silencing a soldier who would otherwise fire on is the one lead left. It was seen on lanes only.

## Not settled

- Whether `suppressFor` itself makes the engine stand still. Soldiers with a burst into their own cover moved 0.02 to 0.05 m/s while it ran and 0.07 m/s in the three seconds after, so there was little movement to lose.
- Why bursts with an open line stay silent in large fights.
- Headless Client, Altis terrain and 60 fps.
