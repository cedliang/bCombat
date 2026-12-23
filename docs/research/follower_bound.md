# Ground ahead of a follower who has stopped

[Research queue](README.md) · Last updated 2026-12-23 · Mod under test: master `67a037c` (1.29) · Runner and fight scenes: `7f4778e`

## Answer

**Untested.** The definitions and limits below were written and committed before the first run.

## Question and scope

Does a squad member who sits in cover after the shooting at him has stopped, or who stands near his formation slot late in a fight, have protected ground ahead that he could move to on his own decision? The answer decides whether a prototype of that move is worth building.

Leaders, squads without a live MOVE waypoint, player-led squads and the search for a formation-wide plan are out of scope.

## Phase one: definitions, fixed before the first run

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

## What would justify a prototype

All three must hold on the panel scene:

1. **It exists.** At least one of the two moments passes one in five on the main count. Below that for both, stop and report the negative.
2. **It is big enough to see.** Take every moment that has a candidate, allow one move to its nearest candidate at 3.5 m/s, and count the seconds of walking. Divide by all living follower seconds. The ceiling must reach 0.04, half of the smallest measured difference in standing between master and v1.25 (0.08). The panel cannot confirm a difference in standing below 0.05, and the real effect will be smaller than a ceiling. So under 0.04 no panel could show this move worked.
3. **It is not refused for a good reason.** Where staying outscores the candidate, name the term that decides. If that term is protection or exposure to enemies he perceives, the refusal is a value the mod holds on purpose and the prototype stops there. If it is the leash or a missing heading, the refusal is an accident for a man whose squad has been ordered forward.

If the first two hold on the denser scene alone, report that and leave the decision to the coordinator, since the panel of record could not measure the prototype.
