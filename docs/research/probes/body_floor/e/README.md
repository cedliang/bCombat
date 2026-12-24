# Wounded movement

**A leg wound and an overall wound gave different movement.** At 0.70 leg damage the rifleman could be driven in four forward limp states, an ordinary crawl or the slower injured crawl. The raised crouched limp was fastest among these over two metres. With overall damage 0.70 but legs reset to zero he ran on his own, despite the same hop refusal. Driving the matching limp from a ready stance gave little consistent advantage. Starts that entered idle after the order account for the largest apparent gap.

## Replay

Load the [testing skill](../../../../../.agents/skills/bcombat-testing/SKILL.md) first and follow the [shared instructions](../README.md). From the worktree root

```sh
python3 docs/research/probes/body_floor/e/run.py
```

[run.py](run.py) uses four fresh dedicated VR missions in sequence, plain at 60 and 30, then loaded at 60 and 30. Compare the output in `.hemttout/test/body-e/` with [author timings](cells.tsv) and [speeds, stops and gait counts](details.tsv). Add `--read` for a recount. The [probe](probe.sqf) needs no harness edits. No changes to the mod. The server owned every soldier, with no connected player, HC, enemy or fire. The loaded missions used CBA and `58724f7` with shipped settings. Arma 3 2.22.154089 Stable Linux x64, CBA 3.20.0.261124 when loaded. Detail distance stayed 1250 m with cover and hops enabled. Achieved plain 62.05 and 30.11 fps, loaded 62.11 and 30.11, mission/real time at least 0.9999. All four focused runs passed with no harness script diagnostics. Each logged the pre-mission Linux a3_characters_f content notice.

## What was measured

Five batches per cap and build, four fresh soldiers per condition per batch. Separate west groups, one `B_Soldier_F` each. Start at x 1300 + 65 × lane and y 1700 + 850 × batch. Flat, empty ground. The plain batches had 32 doMove and 40 driven lanes, loaded batches 24 cover moves. Units shared server frames, so the 20 observations are not 20 independent missions. A spread in planning time could depend on simultaneous orders.

Set the mission stance UP, MIDDLE or DOWN. Apply damage, prepare the matching raised stationary rifle animation, allow 0.3 s, then face north and reset the same stationary animation immediately before the request. A pilot that waited after the last reset already showed idle animations. That pilot also saw HEAL SELF after an overall wound. There was no such interruption in the measured windows. The pilot observations only guided setup and are excluded from the counts.

The names in the output refer to the measured pair `damage`, `getHitPointDamage "HitLegs"` at command and finish.

| Case | Overall | Legs | Applied in fixture |
| --- | ---: | ---: | --- |
| well | 0 | 0 | No injury |
| below | 0 | 0.49 | Leg hit point only |
| cut | 0 | 0.50 | Leg hit point only |
| leg | 0 | 0.70 | Leg hit point only |
| both | 0.70 | 0.70 | setDamage 0.7 |
| body | 0.70 | 0 | setDamage 0.7 then reset HitLegs to zero |

A leg hit alone still reported HEALTHY. Both overall wounds reported INJURED. The body case changes other hit points too. The [hop gate](../../../../../addons/main/lib/predicates.sqf) reads either value at or above 0.5. No experiment forced a healthy run onto an injured leg.

Plain AI received a 10 m doMove. Loaded soldiers received the existing move-to-cover task for a point 10 m ahead with trigger "hit", no threat and no object. This bypasses the decision to seek cover. The [task](../../../../../addons/main/lib/task.sqf) attempted the hop and logged its refusal. A temporary wrapper on [owner_move_order](../../../../../addons/main/lib/owner.sqf) marked the first MOVE in the same unscheduled call before passing the original arguments through. This excludes the delay from request to order, reported separately in details.tsv. The forced stance persists, including for the prone comparison.

The shared clock starts at command issue and looks every server frame for 0.5 and 2 m horizontal displacement by 6.5 s. Require at least 0.45 and 1.95 m north, respectively. Speed is observed northward distance between the two sampled positions divided by their time difference. It includes stride phase, blending and any gait change. The soldiers move in coarse steps even when the observer runs every frame. The log's `trial` row carries starting state, mark, local/alive flag, brake time, crossing observations, largest step, reversal and lateral offset, stop time, final observation, self-heal and owner log. Its `path` partner lists observed changes of animation.

All 720/720 plain trials and 229/240 loaded trials met the start checks and crossed both distances. All 240 loaded requests logged doMove and "no hop (wounded)". Exclude eleven already in aidl at actual issue. At 60 these were one leg upright and one body, at 30 two leg crouched, four both and three cut. All eleven crossed 2 m too. Keep idle entries after issue in the comparison. No other exclusions.

Duplicate driven upright leg lanes gave 2.017 [1.838–2.144] s at 60 and 2.0265 [1.891–2.155] at 30, both 20/20. The positive control changed the leg hit from 0.49 to 0.50. Plain upright 0.49 took 0.840 [0.709–1.960] and 0.8135 [0.663–1.891] s respectively, close to healthy 0.821 [0.690–1.901] and 0.832 [0.663–1.957], all 20/20. Every plain trial showed Meva at 2 m with 0.49 and Mlimp there with 0.50. Time to 2 m more than doubled.

## Driving and stopping

The four limp clips and injured crawl come from part A’s rifle inventory (`codex/body_floor_a`, `b05f777`, `a/states.tsv`). From a stationary raised rifle with MOVE disabled, the sequence used for the raised crouched limp was

```sqf
_u playMoveNow "amovpknlmlmpsraswrfldf";
_u playMove "amovpknlmlmpsraswrfldf";
// On the first sample at or beyond 2 m
_u playMoveNow "amovpknlmstpsraswrfldnon";
// On the first frame at least 0.8 s after that request
_u enableAI "MOVE";
```

For upright limp use `amovpercmlmpsraswrfldf` and stop on `amovpercmstpsraswrfldnon`. For the lowered versions change sras to slow in the moving clip only. For prone queue two additional playMove calls for the same clip and stop on `amovppnemstpsraswrfldnon`. Use `amovppnemrunslowwrfldf` for ordinary crawl or `amovppnemsprslowwrfldf_injured` for the injured one. With overall injury and legs clear, the upright run used `amovpercmrunsraswrfldf`. No speed adjustment or position correction.

For a successful stop, require observed speed below 0.10 m/s in an mstp state continuously from at most 1.4 s after braking through the 1.8 s check. At that check require the original stance, MOVE enabled and an empty currentCommand. Stop time is the beginning of that final quiet interval. Slide is northward travel from the actual brake sample. Every driven lane showed its requested gait at 2 m and passed this stop check (400/400). Across both caps the raised upright leg limp slid 0.251–0.485 m and raised crouched 0.287–0.288 m. The lowered upright limp slid up to 0.97 m. The largest backwards step among driven cases was 0.031 m. These are local displacement checks. The camera view, foot contact and ability to accept an intervening order were untested. Native and loaded lanes continued toward a 10 m goal, so there is no matched stop for those lanes. The smallest comparison would issue a stop after the same 2 m crossing.

## Time to 2 m

Each entry gives the median [minimum–maximum] in mission seconds. All 20/20 per cell except where noted. The gap uses the unrounded medians, loaded minus driven. Rows sharing a stance and wound repeat the same native and loaded comparisons. For a lowered gait the start is still rifle raised. The driven gait column gives its median forward m/s from 0.5 to 2 m. See [cells.tsv](cells.tsv) for both distance and stop times and [details.tsv](details.tsv) for speed ranges, gait identities, step sizes and slide.

| Action and cap | Floor (s) | Arma's soldier (s) | bCombat today (s) | Gap (s) | Driven gait (m/s) | Limitation |
| --- | --- | --- | --- | ---: | --- | --- |
| leg upright, raised, 60 | 2.026 [1.853–2.106] | 2.008 [1.875–3.193] | 2.028 [1.914–3.157] 19/20 | +0.0015 | Limp 1.17 | Short slide |
| leg upright, lowered, 60 | 2.542 [2.417–2.610] | 2.008 [1.875–3.193] | 2.028 [1.914–3.157] 19/20 | -0.5135 | Limp 1.21 | Raise to stop |
| leg crouched, raised, 60 | 1.758 [1.627–1.947] | 1.838 [1.643–2.871] | 1.778 [1.678–3.010] | +0.0210 | Limp 1.33 | Short slide |
| leg crouched, lowered, 60 | 2.486 [2.410–2.610] | 1.838 [1.643–2.871] | 1.778 [1.678–3.010] | -0.7075 | Limp 1.30 | Raise to stop |
| leg prone, 60 | 3.626 [3.455–3.772] | 3.605 [3.505–4.030] | 3.625 [3.437–3.913] | -0.0010 | Crawl 0.62 | No useful lead |
| leg prone, injured clip, 60 | 5.482 [5.413–5.607] | 3.605 [3.505–4.030] | 3.625 [3.437–3.913] | -1.8570 | Crawl 0.41 | Slower than ordinary crawl |
| cut upright, 60 | 2.051 [1.838–2.163] | 2.018 [1.885–3.142] | 2.022 [1.913–3.120] | -0.0295 | Limp 1.17 | Gap changes sign |
| both upright, 60 | 2.210 [2.032–2.369] | 2.200 [2.106–3.404] | 2.245 [2.092–3.368] | +0.0350 | Limp 1.01 | Idle after issue |
| body upright, 60 | 0.999 [0.837–1.163] | 1.029 [0.919–2.083] | 1.079 [0.901–2.204] 19/20 | +0.0800 | Run 3.39 | AI uses a different gait |
| leg upright, raised, 30 | 1.994 [1.858–2.165] | 1.998 [1.858–3.187] | 1.994 [1.893–3.190] | -0.0010 | Limp 1.17 | Short slide |
| leg upright, lowered, 30 | 2.556 [2.422–2.620] | 1.998 [1.858–3.187] | 1.994 [1.893–3.190] | -0.5620 | Limp 1.21 | Raise to stop |
| leg crouched, raised, 30 | 1.764 [1.631–1.924] | 1.794 [1.697–2.988] | 1.876 [1.620–2.978] 18/20 | +0.1125 | Limp 1.33 | Short slide |
| leg crouched, lowered, 30 | 2.508 [2.454–2.620] | 1.794 [1.697–2.988] | 1.876 [1.620–2.978] 18/20 | -0.6315 | Limp 1.30 | Raise to stop |
| leg prone, 30 | 3.595 [3.428–3.778] | 3.645 [3.486–3.885] | 3.586 [3.425–3.950] | -0.0085 | Crawl 0.62 | No useful lead |
| leg prone, injured clip, 30 | 5.492 [5.437–5.607] | 3.645 [3.486–3.885] | 3.586 [3.425–3.950] | -1.9060 | Crawl 0.41 | Slower than ordinary crawl |
| cut upright, 30 | 1.990 [1.858–2.097] | 2.024 [1.858–3.082] | 2.056 [1.887–3.123] 17/20 | +0.0655 | Limp 1.17 | Gap changes sign |
| both upright, 30 | 2.222 [2.089–2.396] | 2.210 [2.057–3.387] | 2.770 [2.094–3.358] 16/20 | +0.5485 | Limp 1.01 | Idle after issue |
| body upright, 30 | 0.998 [0.897–1.162] | 0.994 [0.895–2.024] | 0.996 [0.893–2.124] | -0.0015 | Run 3.43 | AI uses a different gait |

## Frequency and limits

In the 30 fps loaded "both" cell, eight of the sixteen ready soldiers entered aidl after issue. The median falls between those eight slower starts and the eight without that detour. Only five of twenty entered idle in the 60 fps counterpart. The 0.5485 s gap shrank to 0.035 s. The long tail deserves attention. These gaps do not establish a stable saving from driving a limp.

The 80 m close-contact study (`claude/close_contact`, `ccc4b50`, `docs/research/close_contact.md`, “The still second of a run”) counted 495 wounded first orders in 4,481 cover runs (11.05%, 53% deaths in the wounded category). It did not give frequencies by stance, idle state or injury type. For scale, if every such run were the same case, the largest two positive 60 fps gaps would give 0.0088 s per cover run for body, then 0.0039 for both. At 30 the same calculation ranks both first at 0.0606 and crouched leg second at 0.0124. These are separate hypothetical products of a two-metre median difference and the whole category's frequency. Do not add them or infer a ranking for full cover runs.

One test of relevance would be to record starting stance, both injury readings, command and 2 m crossings in the 80 m scenario itself. First compare the matched wounded cases, including failures to move. To check hand-back, send a fresh order after braking and observe its destination and a remote client's view. Whether a player can enter the injured crawl while otherwise able to crawl normally remains unconfirmed. A wounded player attempting both gaits on the same flat lane is the smallest check. There is no basis here for a survival claim, a new injury rule or a direct hop on wounded legs.
