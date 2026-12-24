# Five closed prototypes for movement and fire under contact

[Research index](README.md) · [Roadmap: the advance that stalls during contact](../decision_roadmap.md#movement-fluidity) · Four closed by the maintainer on 23 December 2026, the fifth by the coordinator on 24 December on its contributor's recommendation, with the maintainer's agreement · None merged · Summary written by the coordinator from each branch's own record

Five prototypes tried to get a squad in contact moving, or to make its fire cover a man who moves. Each was built behind a setting, passed its guards and was measured. None helped enough to keep. This page records what each tried, what it showed and what would justify trying again, so that the next attempt starts from these results instead of repeating them.

The code and the full records stay on the branches. Read a record with `git show origin/<branch>:docs/plans/<name>.md`. The record and the readers of the fifth are on `master`.

| Prototype | Branch and tip | The idea | What the measurement showed |
| --- | --- | --- | --- |
| [A bound along the route](#a-bound-to-cover-farther-along-the-route) | `claude/advance_under_contact` `707a734` | A soldier who has gained no ground for a while is offered protected cover farther along the squad's route | Chosen about once per squad in a two-minute fight. No change in the advance beyond the spread of one build against itself |
| [Cover ahead](#a-preference-for-cover-ahead) | `claude/cover_ahead` `8749645` | Progress along the route counts in the choice of reactive cover | Cover choices moved forward. The squad advanced no farther, because there is rarely protected ground near ahead |
| [Covering fire](#covering-fire-from-individual-decisions) | `claude/covering_fire` `8273776` | A settled soldier chooses to fire on the enemy who can see a squadmate running to cover | Almost nobody to recruit. The enemy's fire at the runner did not follow the squad's fire at 170 m. A [second attempt](#second-attempt-fire-at-a-remembered-place) with fire that works without a view was never used in 20 whole fights |
| [Long strides under the alarm](#long-strides-while-armas-alarm-is-up) | `claude/alarm_strides` `b7fd837` | A stopped leader plans a long stretch of his route even while Arma's alarm is up | The mechanism works. Strides are rare in a real fight, the stall hardly moves and the squad does not follow |
| [Formation orders renewed under the alarm](#formation-orders-renewed-while-armas-alarm-is-up) | `claude/alarm_renewal` `366e34b` | A follower behind his place is told to follow his leader again while Arma's alarm keeps long strides away | Sustained stops did not fall in 40 pairs of 24 against 24 with either setting. Few standing men qualify for the order, and a walking man it reaches stops short first |

## How far these negatives reach

Read each result as "this rule, in this scene, did not help", and no further.

- **Review.** The first three were each built, measured and concluded by one contributor in a single unsupervised night, and no second contributor reviewed them. In the round that followed, every second review reproduced its predecessor's numbers and still changed the conclusion. The coordinator recomputed the headline rows of these three from the raw per-trial results on 23 December and they match the records (`gain`, `leadGain`, `standMove`, `bounds`, `sCover`, `cShots`, `sShots`, `eNear`, `coverFwd`, `coverGain`). The fourth was taken over, measured and concluded by a second contributor against criteria written down before the run. The fifth was built and measured by one contributor against criteria written before its first panel, and the coordinator recounted its fights from the per-mission tables.
- **Power.** The bound and cover ahead were measured in a scene of twelve attackers against six, with eight trials a side. Two copies of the same build differed there by 21 to 26 m in mean ground gained. A gain of 6 to 10 m, which is what both prototypes showed, cannot be told from nothing, and a moderate real effect would not have been seen either.
- **Scenes.** One or two synthetic scenes each, on a dedicated server, with nobody watching. No prototype was playtested.
- **Scope.** Each tested one rule with one set of weights. None shows that its idea cannot work.

## What the five say together

- **The stall was not where the first two aimed.** They targeted a soldier standing on his MOVE route with no task, and above all the leader. Later work on [larger fights](larger_fights_baseline.md) found leaders to be about their share of the gap to v1.25, and the rest to be followers: in cover holds early, and standing in formation near their slots late.
- **There is rarely protected ground near ahead.** In scenes with cover every 40 m, the nearest object ahead of a sideways or backward cover move was a median 40 m away. Where something lay within 25 m ahead, the move already went forward. A rule that prefers forward cover has little to prefer.
- **At ordinary range the squad's fire does not change the enemy's.** At 170 m the enemy's fire at a runner was independent of the squad's fire at the enemy. Fire and movement can only emerge once incoming fire changes what the soldier receiving it does. That is a question about suppression, not about who decides to shoot.
- **Moving the leader does not move the squad.** A leader given a long path gains 20 to 24 m in ten seconds while his followers gain 5 to 6 m. The same was found when the old recovery routine was restored for the leader alone.
- **An order to the followers reaches few of those who stand.** Late in a fight the renewal's conditions hold for 9 to 12% of the time followers stand free. Most of the rest are within 8 m of a place that does not move because their leader stands, have just fired or have an enemy in view, or follow a team-mate and not the leader. Half of the men who did qualify set off within five seconds without any order.

## A bound to cover farther along the route

`claude/advance_under_contact` at `707a734`, base `c95a855`. Setting **Experimental: Advance Under Contact** (`bcombat_allow_advance_bounds`). Record: `docs/plans/advance_under_contact.md` on the branch. Control arm `claude/advance_under_contact_control` at `5e0656f`.

- **What was built.** A soldier on a live MOVE route who has gained no ground for a while gets one more candidate in the shared voluntary comparison: a protected position farther along the route, within 50 m of the squad's middle. The existing cover task carries him there. No waypoint is made or moved.
- **Measurement.** `bench_advance_contact`, a 12 against 6 assault with damage on (`contact_assault`) and a sustained contact with damage off and a waypoint moved at 75 s (`contact_sustained`). Eight trials a side. Runs `ab1-a07d734e4426` (prototype) and `ab1-4a6e3e196b53` (control arm).

| `contact_assault` | Master | Prototype |
| --- | ---: | ---: |
| Mean ground gained, m | 82.5 | 88.4 |
| Slowest man's gain, m | 40.7 | 37.0 |
| Leader's gain, m | 87.8 | 97.9 |
| Standing on MOVE without a task | 0.43 | 0.37 |
| Bounds per man | 0 | 0.09 |
| Attackers alive of 12 | 10.75 | 10.50 |

- **Result.** The bound runs end to end: offered, chosen, run by hop, held and handed back. It is chosen about once per twelve-man squad per fight. Master's own mean gain was 82.5 m in one run and 108.1 m in the other, so the difference above is inside the spread. Measured later on the 24 against 24 panel, the bound rarely acts there either.
- **What outlives it.** A leader's stands on MOVE come in stops of about two seconds, not long stands. Following a moved waypoint was not hurt. The record's reading that leaders lose their time to bCombat's own cover moves and holds was an inference from time shares, and the next prototype measured it.
- **Try again if** a scene shows soldiers standing long on a live route with protected cover within reach ahead, or if the offer can be made to followers in formation, who are most of the standing.

## A preference for cover ahead

`claude/cover_ahead` at `8749645`, base `c1302e7`. Setting **Experimental: Cover Ahead on the Route**, off by default. Record: `docs/plans/cover_ahead.md` on the branch. It includes a trace benchmark and reader that record, for every reactive cover move, the direction taken and the candidates that lost.

- **What was built.** One term in the existing cover comparison for progress along the route. Who takes cover, when, how the move runs and how the hold ends are unchanged.
- **Measurement.** Where reactive cover moves of soldiers with a route duty go, what the other candidates were, and how long the holds last. Then the prototype against master on `bench_advance_contact` (`ab1-4bbf44b90a88`, eight trials a side), with a same-build control (`ab1-dfc98fe69cad`) and traced scenes (`ab1-eec132e99dc2`).

| | Master | Prototype | Same build against itself |
| --- | ---: | ---: | ---: |
| Assault: mean ground gained, m | 78.6 | 88.4 | 107.0 and 85.9 |
| Assault: leader's gain, m | 104.7 | 82.9 | 118.2 and 97.7 |
| Sustained: forward share of cover moves | 0.41 | 0.58 | 0.54 and 0.48 |
| Sustained: metres gained per cover move | 5.2 | 9.5 | |
| Sustained: mean ground gained by 75 s, m | 31.5 | 32.3 | 32.0 and 35.2 |

- **Result.** The term does what it says: followers' cover moves went forward in 47% to 50% of cases against 19% to 25%. The squad advanced no farther, and leaders if anything less.
- **Why.** A forward spot that protected as well reached the comparison in 6 of 136 sideways or backward moves in the sparse scenes. With cover every 20 m a forward spot was usually on offer and lost by a median 32 points, mostly to the penalty for closing with the threat and to the extra travel. Only 4 of 80 came within 10 points.
- **What outlives it.** Where a leader's time goes: with damage on, 0.52 of it is standing on his MOVE with no bCombat claim, which is Arma's own stop-and-go, against 0.09 in bCombat's cover cycle. With damage off the cycle takes 0.30 to 0.35. Leaders' holds after a reactive move are short, a median 7.2 s, and most end "order resumed" once the quiet window has passed. Holds are near their floor for a leader. That agrees with the [later count of what ends a hold](../workpad/successor_round.md#what-ends-a-hold), which found the long holds to be the followers'.
- **Try again if** the question becomes how often a route soldier takes reactive cover at all under sustained fire, which this work did not test. The trace benchmark is the tool for it.

## Covering fire from individual decisions

`claude/covering_fire` at `8273776`, base `c95a855`. On by default on the branch. Record: `docs/plans/covering_fire.md` on the branch.

- **What was built.** When a squadmate starts a bCombat cover move, a settled soldier who has seen the threat within three seconds may choose a burst of suppressive fire at it, in the common comparison. A burst that fires nothing ends after two seconds. A corridor rule refuses a burst whose line passes near a friendly. Hold-fire modes, the `disableAI` fire and target locks, player-led groups and the unfit are excluded.
- **Measurement.** `bench_covering_fire`: one man crosses open ground under fire from enemies at 170 m (`flank`, `forward`) or 90 m (`close`). Runs `ab1-9f5a6c289cf3` and `ab1-0a8986fa7f64`, 24 to 32 crossings with contact a side.

| Mean per crossing with contact | Flank, 170 m | Forward, 170 m | Close, 90 m |
| --- | --- | --- | --- |
| Settled soldiers covering, prototype | 0.54 | 0.54 | 0.19 |
| Their rounds while covering | 0.27 | 0.15 | 0.09 |
| Squad rounds in the window, master and prototype | 21.7 and 20.9 | 23.0 and 21.2 | 31.6 and 33.6 |
| Enemy rounds passing the runner, master and prototype | 3.3 and 3.4 | 9.0 and 8.4 | 4.2 and 4.9 |

- **Result.** No measured effect on the runner at either range. At 170 m a covering burst fires no faster than Arma already does, and half the bursts began on an enemy who had gone out of sight, where `suppressFor` fires nothing. At 90 m three of four settled soldiers are already firing and the fourth is usually pinned.
- **Safety.** In 158 crossings no round fired during a covering burst passed within 1.5 m of a friendly. Only 47 such rounds were fired, so this is thin.
- **What outlives it.** In every run at 170 m the enemy's fire at the runner was independent of the squad's fire at the enemy. The enemy's bCombat suppression level averaged 4 to 10 of 100 there, and bCombat's own responses to suppression begin at 35. At 90 m the two did go together (r = −0.41 over 64 crossings, a correlation).
- **It was to be tried again if** incoming fire at 100 to 200 m was shown to change what the receiving soldier does, or `doSuppressiveFire` was shown to fire at a remembered position and to be cleanly owned and ended. [Both were shown](unseen_fire.md), so it was.

### Second attempt: fire at a remembered place

`claude/covering_fire_volume` at `349c9d6`, base `67a037c`. On by default on the branch. Record: `docs/plans/covering_fire.md` on the branch, under “Second attempt”.

- **What was built.** The same decision, but a rifleman who has lost sight of the threat fires at the place he remembers with `doSuppressiveFire`, for the length of the run, and bCombat ends the command cleanly.
- **Measurement.** `bench_covering_fire`, scenes with the enemy behind reeds at 170 m and 90 m, 22 pairs of missions a scene with master against itself beside them, judged by rules written beforehand (runs `ab1-cc9d3f75ccec`, `ab1-8178b3fdbedd`, control `ab1-183543f79d58`, `ab1-7712c8bee3a0`).
- **Result.** 6.3 and 7.5 covering rounds a crossing, nearly all close to the enemy. His fire fell by 12 % and 13 % (−1.8 and −3.0 standard errors), short of the rule. The runner's near passes at 170 m fell no more than between two copies of master.
- **Safety.** One covering round of 2,336 passed 0.73 m from a squadmate, probably while the shooter was still turning. By the rules that is a failure.
- **Reach.** None. In 20 whole fights with 720 runs to cover, no soldier fired such a burst. 67 of 91 lines to a remembered place stopped within three metres of the shooter, at his own cover.
- **Try again if** a soldier first gets a reason to rise or step out of his cover to fire at a place he remembers. More ways to fire from where he sits will not help.

## Long strides while Arma's alarm is up

`claude/alarm_strides` at `b7fd837`, base `c1302e7`. Extends [long strides](../plans/long_strides.md). Record: `docs/plans/alarm_strides.md` on the branch, with probes under `docs/research/probes/alarm_strides/`.

- **What was built.** Long strides cannot act under Arma's alarm, because an alarmed soldier reads COMBAT whatever he was ordered. Switching off his `AUTOCOMBAT` for a planning moment of a quarter of a second lets his ordered behaviour show, and he plans a long path to the waypoint. A stopped leader does this after standing quiet for six seconds, within 25 m of his squad.
- **Measurement.** The 24 against 24 panel, ten mirrored pairs at each of 30 and 60 frames a second, against criteria written down before the run: leader stalls of ten seconds or more down by 25 s a mission, in 8 of 10 pairs.
- **Result.** Leaders made 14 strides in ten fights at 30 frames a second and 5 at 60. Leader stalls fell by 3 s and 8 s a mission, in 5 and 6 of 10 pairs. Standing for the whole squad did not clearly change.
- **Why.** Nearly half of a leader's stall is a leader who fired in the last three seconds. The quiet standing a stride could act on comes in short pieces, 21 to 23 s a mission in all, which is less than the bar. No setting of the pause could reach it.
- **What outlives it, all measured.**
  - The mechanism gives an alarmed leader a long path without any order. A stride is about 35 m on broken ground, against 5 to 8 m for Arma's own next trip.
  - He then stands again. No leader made more than two strides in a fight.
  - The squad does not come with him: followers gain 5 to 6 m in the ten seconds in which he gains 20 to 24 m.
  - The leash bounds where a stride starts, not where it ends. Three of 19 strides put the leader 50 m or more ahead of his squad.
  - It never touched a mission's own `AUTOCOMBAT` lock, and it is safe across a change of machine.
- **Found on the way.** A fault on master by which a soldier's skill can stay lowered after suppression, recorded in the [roadmap](../decision_roadmap.md).
- **Try again if** a use is found for the path mechanism at a better moment, with a bound on where the stride ends. Do not tune the pause.

## Formation orders renewed while Arma's alarm is up

`claude/alarm_renewal` at `366e34b`, base `a8a0b54`. Brings the [formation refresh](../plans/movement_fluidity.md) back where [long strides](../plans/long_strides.md) cannot act. [Record](../plans/alarm_renewal.md) and [readers](probes/alarm_renewal/README.md) on `master`.

- **What was built.** Every three seconds a follower with no other action is told to follow his leader again while the squad is under Arma's alarm, behind a setting with two forms: every follower behind his place, or only those standing still. Every guard of the refresh is kept and the leader gets no order.
- **Measurement.** 24 against 24 on broken ground and in a village, ten mirrored pairs each at 30 and 60 frames a second for each setting and for the build against itself, with criteria written before the first panel. Each ask, refusal and order was logged, and what the man did next.
- **Result.** Sustained stops +0.007 ± 0.008 and +0.011 ± 0.008 over 40 pairs, against −0.004 ± 0.008 for the same build. Ground and attackers alive lean down by 1.2 to 1.7 standard errors. On bare lanes where the enemy is gone after 24 s both settings gain 7 to 9 m before the turn.
- **Why.** It fails at the first step of its funnel: 6 to 48 of 350 to 600 asks a mission found a man who qualified. The order does not move a standing man more often than no order does (0.49 against 0.45, and 0.47 against 0.57 with a same-build swing of 0.13). A walking man drops to a near halt within 1.5 s in 88% of cases against 39%, then walks on for longer.
- **What outlives it, all measured.**
  - Why followers who stand free late in a fight get no order, by share of that standing: the table of the [record](../plans/alarm_renewal.md#results-and-handoff).
  - With only standing men ordered the squad keeps closer: fewer stragglers in all four panels and the leader 3.8 m less far ahead. It does not stand less.
  - The lanes' gain lies in the 45 quiet seconds that the [COMBAT hand-back](../plans/combat_handback.md) waits after a contact. The base is older than the hand-back.
- **Try again if** squads are seen to dawdle in the half minute after a won contact and a shorter wait of the hand-back does not answer it. Then the second form is a candidate for that scene, with marks of its own. Do not try it again for whole fights.

## Measurement pieces on the branches

These are not on master. Each could be brought over without its prototype if the next attempt needs it.

- `bench_advance_contact` and its test (`claude/advance_under_contact`).
- The cover trace benchmark `bench_cover_ahead`, `cover_trace.sqf` and the reader `docs/research/probes/cover_ahead/read.py` (`claude/cover_ahead`).
- `bench_covering_fire` (`claude/covering_fire`).
- The alarm and `AUTOCOMBAT` probes (`claude/alarm_strides`).
