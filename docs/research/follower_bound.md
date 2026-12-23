# Ground ahead of a follower who has stopped

[Research queue](README.md) · Last updated 2026-12-23 · Mod under test: master `67a037c` (1.29) · Runner and fight scenes: `7f4778e` · Branch `claude/follower_bound` · Limits committed before the first run: `1ea366d`

## Answer

**No prototype was built: a follower who has stopped almost never has such a move to make.** Counted in 40 traced fights of 24 against 24 on broken ground and 20 in a real town. If every man took the nearest protected place each time he had one:

| In a fight of 150 s | Moves a fight | Moves a squad of eight | What a player would see |
| --- | ---: | ---: | --- |
| Broken ground, the panel scene | 3.5 | 1.2 | Late in the fight, about one man a squad gets up once and runs 20 to 30 m |
| Sofia, a dense town | 2.9 | 1.0 | About one man a squad leaves his wall once and walks 14 m behind other walls |

- **Quiet in cover, broken ground: nothing is ahead.** A place within 40 m of him and 40 m of his leader existed in 1 of 473 quiet holds. The next belt of cover is about 48 m away.
- **Standing near his slot late in the fight, broken ground: something is ahead in 137 of 357 moments (38%),** but there are only about nine such moments a fight for the whole attacking force.
- **Quiet in cover, Sofia: something is ahead in 48 of 100,** but there are five such moments a fight. Followers in the town are under an engine ATTACK order more than half the time, and their holds are fewer.

**Separately, the panel could not have shown an effect.** Those moves are worth 0.004 to 0.011 of the followers' time. The panel cannot resolve less than 0.05. That is a limit of the measure and would not by itself rule the move out. The count above does.

The result covers one individual move to protected ground within 40 m. It says nothing about crossing open ground, and nothing about scenes other than these two.

## Question and scope

Does a squad member who sits in cover after the shooting at him has stopped, or who stands near his formation slot late in a fight, have protected ground ahead that he could move to on his own decision? The answer decides whether a prototype of that move is worth building.

Leaders, squads without a live MOVE waypoint, player-led squads and the search for a formation-wide plan are out of scope.

## Definitions, fixed before the first run

**Scenes.** `broken_ground_24v24_w` and `_e` (the panel scene), and `altis_village_24v24_w` and `_e` (Sofia, real houses and walls) as the denser scene. Both arms of each run carry the same mod and the same trace, so they pool.

**Who counts.** A living member, not the leader, of an AI-led squad whose current waypoint is a live MOVE. He is more than 15 m from that waypoint and his leader more than 10 m. No near miss or hit for 6 s. No engine ATTACK. The leader has not come 5 m nearer the waypoint since the moment began.

**The two moments.**

- *Quiet hold*: bCombat holds him in cover, he stands at the held place and no task runs.
- *Standing free*: no hold and no task, slower than 0.3 m/s, no command or MOVE, no planned destination more than 10 m away, no shot fired for 3 s. *Late* means after 90 s of the fight. Earlier ones are reported for context only.

A moment is a stretch of at least 4 s for which the same condition holds, with gaps under 1.5 s closed. It is examined 2 s after it starts and every 5 s after that.

**A candidate.** A place that the mod's own cover geometry produces, at least 4 m nearer the waypoint than he is, gaining at least half a metre per metre travelled. The object he shelters behind protects him at 0.60 m height from the enemy he perceives, with the mod's own nearby-cover test. Nobody occupies it, nobody in his squad has reserved it, and there is room to stand. If he perceives no enemy whose position the mod would accept, there is no candidate, and that is counted separately.

The search covers 55 m around him and every object in it. The mod's own search takes 40 m for objects, 25 m for buildings and 16 objects. The trace marks which candidates the mod's search would have reached.

**Main count.** Share of moments whose first examination finds a candidate within 40 m of him and 40 m of his leader. The full table has 10, 25 and 40 m from the man by 25, 40 and 50 m from the leader.

**Scores.** Every candidate gets the reactive cover score and the voluntary position score with their terms, next to the score of staying. The heading term is tried in three forms: none, as the comparison would see him today; the weight for an ordinary move; and the weight for an attack.

## What would justify a prototype, fixed before the first run

All three must hold on the panel scene:

1. **It exists.** At least one of the two moments passes one in five on the main count. Below that for both, stop and report the negative.
2. **It is big enough to see.** Take every moment that has a candidate, allow one move to its nearest candidate at 3.5 m/s, and count the seconds of walking. Divide by all living follower seconds. The ceiling must reach 0.04, half of the smallest measured difference in standing between master and v1.25 (0.08). The panel cannot confirm a difference in standing below 0.05, and the real effect will be smaller than a ceiling. So under 0.04 no panel could show this move worked.
3. **It is not refused for a good reason.** Where staying outscores the candidate, name the term that decides. If that term is protection or exposure to enemies he perceives, the refusal is a value the mod holds on purpose and the prototype stops there. If it is the leash or a missing heading, the refusal is an accident for a man whose squad has been ordered forward.

If the first two hold on the denser scene alone, report that and leave the decision to the coordinator, since the panel of record could not measure the prototype.

## Prior evidence

- Master's squads stand more than v1.25's in this scene, by 0.074 to 0.116 of the time after 20 s. Recounted from the raw logs of `ab1-8555fe01baf0`, `ab1-f9be1517fd04`, `ab1-ddcb1da8c53e` and `ab1-c2d2978bc8f4`, 9 or 10 of 10 pairs each. Leaders carry 11% to 21% of it. See [larger fights](larger_fights_baseline.md) and [what v1.25 did](late_stall_origin.md).
- [Four closed prototypes](closed_contact_prototypes.md) left this case open. The bound along the route was offered to followers too, but aimed at the formation slot and refused to a man already near it. So the men studied here were excluded by its design (read in `advance_offer`, `claude/advance_under_contact`).

**The two moments are the right place to look.** Shares of living attacking followers' time after 20 s, from panel logs without the trace, mean over missions with its standard error (`panel_states.py`):

| State while standing | v1.25, cap 30 | Master, cap 30 | v1.25, cap 60 | Master, cap 60 |
| --- | ---: | ---: | ---: | ---: |
| Missions | 10 | 30 | 10 | 30 |
| Quiet in a cover hold | 0.053 (0.006) | 0.094 (0.007) | 0.042 (0.005) | 0.093 (0.007) |
| Free and idle near his slot | 0.043 (0.007) | 0.088 (0.009) | 0.044 (0.005) | 0.078 (0.010) |
| Everything else | 0.561 | 0.541 | 0.549 | 0.559 |
| Standing in all | 0.656 | 0.723 | 0.635 | 0.730 |

The two states differ by 0.086 and 0.085 in all, against a whole gap of 0.067 and 0.095. So this is where master stands more. What v1.25's men had instead was not protected ground: a rough estimate finds none ahead of its quiet holds either.

## The leash is deliberate

Today neither man is ever shown ground ahead. **That is a decision, not a comparison he lost.** Read in code at `67a037c`:

- **A holder** on a live MOVE waypoint searches only 8 m around his formation slot. `bcombat_fnc_cover_claim_move` (`owner.sqf`) fixes that area when the cover task takes the movement order. The area comes from `bcombat_fnc_leash_area` with intent `"hold"` (`movement.sqf`) and the number from `bcombat_halt_radius` (`halt.sqf`). Only a squad with no active waypoint gets the wide area of `bcombat_fnc_position_area`.
- **A free man** is offered no trip at all while the waypoint is live. `bcombat_fnc_position_free` (`predicates.sqf`) requires it to be done. Its comment says why: an advancing formation is ineligible.
- **Where it was decided.** The radius came with the halt posture (`2c5cf38`). `957b061` widened the search for squads without a waypoint and kept the small area for the others on purpose. The records are [successive cover](../plans/successive_cover.md) and [voluntary positioning](../plans/voluntary_positioning_kestrel.md) ("the original small formation area remains on active MOVE duties"). It applies the charter's order of orders, then formation, then initiative.

## Reproduction

Dedicated Linux server, engine 2.22, no Headless Client, all units on the server, default settings, no reveal, damage on. The trace only logs. It lives in the mission, so both arms of a run carry it and the same mod.

```sh
# in a checkout of 7f4778e; PROBE is docs/research/probes/follower_bound on this branch
python3 PROBE/wire.py .
python3 tools/run_tests.py ab --base 67a037c --head 67a037c -k bench_teamfight --scenario broken_ground_24v24_w,broken_ground_24v24_e \
  --repeat 5 -j 4 --fresh-missions --randomize-order --order-seed 20270201 --idle-fps 30      # cap 60: seed 20270202, --idle-fps 60
python3 tools/run_tests.py ab --base 67a037c --head 67a037c --world Altis -k bench_teamfight_altis \
  --scenario altis_village_24v24_w,altis_village_24v24_e --repeat 5 -j 4 --fresh-missions --randomize-order --order-seed 20270203 --idle-fps 30
```

| Reader | Gives |
| --- | --- |
| `read.py RUN` | The moments and the ground ahead |
| `loses_to.py RUN` | Scores by term |
| `bounds.py RUN` | The ceilings |
| `holds.py RUN` | Cover holds and orders, from the ordinary log |
| `panel_states.py LABEL=RUN:ARM` | Standing by state, and the second estimate, from the ordinary log |
| `closer.py RUN` | The charge for coming closer, from the trace of `claude/cover_ahead` |

| Run | Scene | Missions | Frames a second | Lowest simulated against real time |
| --- | --- | ---: | --- | ---: |
| `ab1-9bc9f71e714d` | Broken ground, cap 30 | 20 | 30.0 to 30.1 | 0.92 |
| `ab1-e63eb89fafa3` | Broken ground, cap 60 | 20 | 59.1 to 61.9 | 0.91 |
| `ab1-de3824691e63` | Sofia, cap 30 | 20 | 27.6 to 29.6 | 0.85 |

All 60 missions completed without a script error. The raw logs are not in Git. They are under `.claude/worktrees/agent-a235c47a12e071555/tmp/runner/.hemttout/test/ab/`.

## Results

### What there is to choose

Attacking followers, moments of 4 s or more. Every scene below runs for 150 s.

| | Broken ground, cap 30 | Broken ground, cap 60 | Sofia |
| --- | ---: | ---: | ---: |
| Quiet holds a fight (per follower) | 12.4 (0.59) | 11.2 (0.53) | 5.0 (0.24) |
| Their median length, s | 6.3 | 6.1 | 5.6 |
| Late standing a fight (per follower) | 8.4 (0.40) | 9.4 (0.45) | 0.9 (0.05) |
| Its median length, s | 6.3 | 6.1 | 7.2 |
| Perceives an enemy he can place: quiet hold | 228 of 249 | 212 of 224 | 63 of 100 |
| Perceives an enemy he can place: late standing | 101 of 168 | 133 of 189 | 10 of 19 |
| Leader standing too: quiet hold | 196 of 249 | 182 of 224 | 67 of 100 |
| Leader standing too: late standing | 151 of 168 | 171 of 189 | 14 of 19 |

Share of moments with a candidate at the first examination, by distance from the leader (25 / 40 / 50 m). Bold is the main count.

| Moment, denominator | Within 10 m | Within 25 m | Within 40 m | Within 55 m |
| --- | --- | --- | --- | --- |
| Quiet hold, broken ground 30, 249 | 0 / 0 / 0 | 0 / 0 / 0 | 0.00 / **0.00** / 0.00 | 0.05 / 0.20 / 0.63 |
| Quiet hold, broken ground 60, 224 | 0 / 0 / 0 | 0 / 0 / 0 | 0 / **0** / 0 | 0.07 / 0.23 / 0.62 |
| Late standing, broken ground 30, 168 | 0.01 / 0.02 / 0.02 | 0.19 / 0.21 / 0.21 | 0.25 / **0.36** / 0.39 | 0.29 / 0.49 / 0.56 |
| Late standing, broken ground 60, 189 | 0.02 / 0.02 / 0.02 | 0.16 / 0.16 / 0.16 | 0.25 / **0.40** / 0.42 | 0.29 / 0.55 / 0.63 |
| Quiet hold, Sofia, 100 | 0.16 / 0.23 / 0.28 | 0.31 / 0.44 / 0.51 | 0.35 / **0.48** / 0.52 | 0.38 / 0.51 / 0.57 |
| Late standing, Sofia, 19 | 0.26 / 0.32 / 0.37 | 0.42 / 0.47 / 0.53 | 0.42 / **0.47** / 0.53 | 0.42 / 0.47 / 0.53 |

The mod's search limits (40 m, 16 objects) do not hide the ground. They would have reached a candidate in 58 of 61 and 67 of 76 late moments, and in 42 of 48 holds in Sofia.

Before 90 s, standing free adds 1.0 move a fight on broken ground (0.3 a squad) and 2.8 in Sofia (0.9 a squad). These were set aside as context before the run and are not in the totals above.

### Why so few moments in the town

Not shorter fights: both scenes run 150 s and end with 19 to 20 of 24 attackers alive. From the ordinary logs of the same runs (`holds.py`):

| Attacking followers | Broken ground, caps 30 and 60 | Sofia |
| --- | ---: | ---: |
| Time under an engine ATTACK order | 0.12, 0.12 | **0.56** |
| Near misses a man | 7.4, 7.6 | 4.8 |
| Cover holds a fight | 25.8, 26.1 | 18.0 |
| Mean hold, s | 13.0, 13.5 | 10.6 |
| Holds that reach 10 s without a near miss | 0.76, 0.72 | 0.69 |
| Time quiet in a hold | 0.084, 0.081 | 0.052 |
| Of that, under an ATTACK order and not counted | 0.006, 0.008 | **0.027** |

- **Followers are rarely in either state.** Arma's leader sends them out on ATTACK orders in the town, so they are seldom idle at a slot. Fewer rounds come near, so fewer holds start.
- **Holds end somewhat earlier,** by about 2.5 s on average. This is the smaller part.
- **The definition leaves out half of the quiet hold time,** because a man under ATTACK has an order of his own. Counting those men at the same rate would give roughly two moves a squad instead of one. That is an estimate, not a count.

### What the move is weighed against

Medians for the best candidate within 40 m of man and leader. "Broken ground" is late standing at caps 30 and 60 (61 and 76 moments), where the man has no cover from that enemy. "Sofia" is the quiet hold (48 moments), where 43 have cover already.

| Voluntary position score | Broken ground | Sofia |
| --- | ---: | ---: |
| Total | 0.4, −8.1 | 9.1 |
| Metres in the open | −8.3, −17.8 | 0.0 |
| A shot from the new place | 0.0, 0.0 | 0.0 |
| Travel | −3.0, −3.3 | −2.8 |
| Screen at the new place | +5.8, +5.0 | +5.5 |
| Progress toward the waypoint | +5.8, +6.8 | +6.4 |
| Moments scoring over 8, about what carrying on is worth | 17 of 61, 20 of 76 | 30 of 48 |
| Of these, with an own sighting under 30 s old, which the comparison needs | 9, 12 | 22 |

| Reactive cover score | Broken ground, ordinary move | Broken ground, attack weight | Sofia, ordinary move | Sofia, attack weight |
| --- | ---: | ---: | ---: | ---: |
| Total | 9.5, −0.4 | 45.5, 39.2 | 32.6 | 53.9 |
| Protection | +55, +55 | +55, +55 | +55 | +55 |
| Travel | −22.9, −29.8 | −22.9, −29.8 | −15.2 | −16.8 |
| Coming closer to the threat | −26.1, −27.2 | 0 | −13.1 | 0 |
| Heading | +2.5, +2.5 | +10, +10 | +2.5 | +10 |
| Distance from the slot | −3.2, −5.5 | −3.2, −5.2 | −1.8 | −2.2 |
| Sheltered path | +8.2, +6.9 | +8.3, +6.6 | +5.7 | +6.8 |
| Beats staying in cover | no cover to stay in | no cover to stay in | 0 of 43 | 0 of 43 |

- **Broken ground.** Open metres and the lack of a shot decide the voluntary score. Both are values the mod holds on purpose. With the leash lifted and nothing else changed, 21 moves would win in 40 fights.
- **Sofia.** Against the reactive score, staying wins every time, by a median 48 points with the ordinary weight and 20 with the attack weight. Two protected places cancel out, so the stay bonus of 20 and the walk decide. The charge for coming closer never decides here: without it staying still wins all 43. Against the voluntary score, 30 of 48 candidates would win, 22 with a fresh sighting. There the leash alone stops the move.

### What the panel could show

Share of all living follower time that one move in each moment would turn into walking at 3.5 m/s.

| | Broken ground 30 | Broken ground 60 | Sofia |
| --- | ---: | ---: | ---: |
| **Committed measure:** nearest candidate, both kinds | **0.008** | **0.011** | **0.004** |
| With the early standing added | 0.009 | 0.014 | 0.009 |
| Every second in these states with ground ahead became walking, short stretches and early standing included | 0.025 | 0.033 | 0.029 |
| Needed | 0.04 | 0.04 | 0.04 |

In ground, with the early moves included, it is 3.7, 5.3 and 3.8 m a follower over the whole fight. The standard error of one arm's mean over 20 fights is 3.6 m.

### The wider reading, not built

Allowing 55 m and 50 m from the leader finds ground in 62% to 63% of quiet holds on broken ground and raises the ceiling over all three states to 0.061 and 0.065. That is a different move: 48 m, 26 to 32 m of it in the open, out of cover that protects him now, ending mostly 40 to 50 m from his leader. The position score is −30 and −25. It fails the third limit on exposure. The coordinator agreed not to try it.

### Against the limits

| Limit | Broken ground | Sofia |
| --- | --- | --- |
| 1. It exists, one in five | Quiet hold no (0.00), late standing yes (0.36, 0.40) | Yes (0.48, 0.47) |
| 2. It could be seen, 0.04 | No (0.008, 0.011) | No (0.004) |
| 3. Not refused for a good reason | Open metres and no shot are deliberate | The voluntary score would allow it, the leash does not |

## The charge for coming closer to the threat

Outside this work to change, and recorded here so that it can be found.

- **Where.** `bcombat_fnc_cover_score` (`cover.sqf`), in the direction term: `−bcombat_cover_closer_weight × (1 − drive) × metres closer to the perceived threat`, with the weight at 2.0. A place farther from the threat earns nothing for it.
- **Drive** comes from `bcombat_fnc_cover_drive` (`utility.sqf`): `bcombat_cover_drive_attack` = 1 under an engine ATTACK, `bcombat_cover_drive_move` = 0.25 for any other planned move, 0 for a man standing still. `bcombat_fnc_cover_situation` multiplies it by one minus the pressure of incoming fire.
- **Size.** 2.0 points a metre standing still, 1.5 on an ordinary move, none on an ATTACK until pressure cuts the drive. The credit for progress on an ordinary move is 0.25 a metre up to 10 m. So a man walking to his squad's waypoint, which usually lies toward the enemy, pays about six times what he earns for each metre forward.
- **It acts mostly before the comparison.** `bcombat_fnc_cover_eval_outdoor` keeps a place only if it scores above zero, so the charge removes places that the decision then never sees.

**How often it changes the winner.** Real decisions of master under fire, from the earlier trace on `claude/cover_ahead` (`ab1-eec132e99dc2` and `ab1-640d235e5545`, master `c1302e7`, whose `cover.sqf` and `utility.sqf` equal `67a037c`'s). In 2,278 of 3,882 decisions there was at least one place to go to. Recomputed without the charge:

| Drive in the decision | Decisions | Winner changes |
| --- | ---: | ---: |
| Above 0 and up to 0.25, an ordinary move | 1,275 | 364 (29%) |
| 0, standing still | 146 | 63 (43%) |
| Between 0.25 and 1 | 180 | 57 (32%) |
| 1, attack | 677 | 0 |
| All | 2,278 | 484 (21%) |

- In 446 of the 484 the man would run to cover instead of pressing on, and in 23 he would pick another cover. The new choice lies a median 27 m nearer the waypoint, and at least 4 m nearer in 475.
- Among places that survived the search, only 44 winners change. The other changes come from places it had dropped.
- These counts are floors: a dropped place was never credited for a sheltered path or a shot.
- At the late moments studied here, removing the charge lifts the best place over 10 points in 60 of 61 and 73 of 76 instead of 30 and 27. It also changes which place ahead is best in 22 and 31.

**What this does not show.** That removing it would help. [Cover ahead](closed_contact_prototypes.md#a-preference-for-cover-ahead) added a credit for progress to the same score, moved the choices forward and did not get the squad any farther. The charge also keeps a man from running at the enemy who is shooting at him.

## Checks on the measurement

- **Second method.** `panel_states.py` estimates the same thing from 60 other master missions, with straight lines and none of the mod's code. Quiet holds: 0.00 to 0.01 within 40 m. Late standing: 0.58 of samples in which he perceives an enemy, against 0.60 and 0.57 of such moments here.
- **The trace can find ground.** The same code shows it in 48 of 100 holds in Sofia.
- **The trace does not visibly change the fight.** Master with it and without it: standing 0.732 and 0.723 at cap 30, 0.727 and 0.730 at cap 60, standard errors 0.006 to 0.007. Followers' forward metres 62.0 and 67.8, 65.5 and 64.1, standard errors 3.3 to 4.0.
- **A reader error, fixed.** The first reading joined candidates to examinations by time. An examination takes several frames, so many were dropped and Sofia looked empty. They are now joined by order, and `read.py` stops if any candidate is left over. All figures here are from after the fix.

## Limits

- One layout with belts about 45 to 50 m apart, and one town. Belts at 20 to 35 m would give quiet holds something to choose. That was not measured.
- Protection was tested against the one enemy he is dealing with. Other enemies he knew of had a line to the new place less often than to where he stood on broken ground (0.00 and 0.04 a man against 0.56 and 0.37), and more often in Sofia's holds (0.17 against 0.00).
- 67 of 168 and 56 of 189 late standers perceive no enemy they can place. A rule about protected ground has nothing to say to them.
- Moments are read once a second, so lengths are good to about a second. In Sofia an examination stopped after 14 candidates, nearest first. Seven of these had none within 40 m of the leader and could hide one.
- The counts assume that one move changes nothing afterwards. A man who has moved may draw others or lose his slot.

## Implications

- **Inferred:** late standing is mostly a squad waiting, not a man missing a chance. In 90% of those moments his leader stands too, and he is at his slot.
- **Inferred:** on broken ground the gap to v1.25 lies in crossing the open stretch between belts. That is a question about when a squad accepts exposure under a standing order. It belongs with the [late stall](late_stall_origin.md), not with cover choice.
- **For towns:** a longer look along sheltered ground from a quiet hold costs little risk (a median of 0 m in the open) and only the leash refuses it. It would happen about once a squad in a fight. If a playtest shows men sitting at a wall while the squad works down the street, start here, and judge it by eye.

**Try again if** a scene or a playtest shows quiet holds with cover 15 to 35 m ahead at least ten times a fight, or the maintainer decides that a follower may cross 30 m of open ground on his own to rejoin the advance. The trace runs on any teamfight scene and answers the first in one batch.

## Handoff

Complete. No addon, harness or setting changed, and nothing is left running. The next step is the coordinator's.
