# Replay: does the price of a run in seconds agree with fights already fought

[Research queue](README.md) · 24 December 2026 · Branch `claude/position_replay` from `37d2202` · Readers in [`probes/position_replay`](probes/position_replay/README.md) · Criteria written, nothing computed yet

## Answer

**Untested.** The criteria below were committed before any outcome was compared.

## Question and scope

The [design for one comparison of positions under fire](../plans/position_comparison.md) prices a soldier's choices in seconds of exposure:

> value = price of fire × aimed seconds − exposed seconds − switching cost

It asks for a replay of old fights before anything is built, and gives a rule to stop by. This page is that replay. It uses the logs of the [close-contact study](close_contact.md) and of the prototype built on it. No mod code was changed and no fight was run.

**The squad is six soldiers in every panel.** The ambushers are three, or six in the scene named after them.

## Criteria, written before any outcome was compared

**What I had seen when I wrote this.** The published results of the close-contact study, of its prototype and of the body study. One log file, for its format, and a count of the kinds of notes in panel `P1a`. No outcome of a run by its predicted or actual time.

### Panels, clock and split

| Group | Panels | Scene |
| --- | --- | --- |
| K80 | `P1`, `P2`, `P4`, `P5`, `P7` | 80 m, low barriers, three ambushers who can be killed |
| K200, K300 | `P3`, `P6` · `V2` | The same at 200 and 300 m |
| U80, U200 | `U1` · `V1` | 80 and 200 m, ambushers who take no damage, 20 s |
| Open, tall, advance, six | `X1` · `X2` · `X3` · `X4` | 80 m: no cover, walls that hide a standing man, ambushers who advance, six ambushers |

- The pilots `S` and `T` are not counted. A mission under 27 frames a second (30 panels) or 55 (60 panels) is left out, as in the study.
- The clock starts at the ambushers' first round. *Shipped* is the arm `B`.
- **Even mission numbers fit, odd ones test.** Every fit is made on the even missions only.
- The mission is the unit. Uncertainty comes from drawing missions again with replacement, within the panel. "±" is one standard error.
- The two frame rates are reported apart until their difference lies within two standard errors.

### 1. The join

A request is a note `cover|requested`. For each I look for stance and speed (last sample before it, at most 0.35 s old), heading, place of the cover, distance, first order, first metre gained, end, and ten seconds of what followed. The place is not logged. It is derived from where the probe puts the barriers and from the logged distance, using only what was known at the request. The derivation is checked against where the men who arrived came to rest.

**If fewer than half of the shipped requests of the first 20 s at K80 survive the full join, point 3 cannot be told.**

### 2. Predicted against actual time

The price is the design's own: seconds to gain 2 m by stance, bearing and method, then the rest at 2.9 m/s for a hop and 3.9 m/s for `doMove`. The design's examples do not take the slide off, so neither do I. Between 0°, 90° and 180° I interpolate. A soldier is *still* under 0.5 m/s. A moving one gets the low guess (the hop from rest) and the high guess (`doMove` from rest).

**The table predicts** if, for still starts that arrived, the median error is at most 0.5 s either way and the rank correlation is at least 0.3 and beyond two standard errors from zero.

### 3. Do slow runs end worse? The first half of the stop rule

- **Men:** shipped, K80, requests in the first 20 s.
- **What counts:** hits taken in the ten seconds after the request, and death in them.
- **The comparison:** the change in these for each second more of predicted time, inside the same mission, with time since contact, ambushers alive, ambushers with a view of him, his place in the squad, hits already taken and the column of fields held equal.
- **What the sum predicts:** a second on the run instead of behind cover costs 2.3 − 0.23 weights at 0.13 hits a second: **0.27 hits for each second.**

| Verdict | Rule, for still starts |
| --- | --- |
| Holds | At least 0.09 hits a second (a third of the prediction), beyond two standard errors from zero, and deaths not lower with slower runs |
| Fails | The estimate plus two standard errors lies under 0.09 |
| Cannot be told | Anything else |

Moving starts get the same test with the low and the high guess. If they contradict the still starts beyond two standard errors, the verdict is at best *cannot be told*.

For **actual** time, a man who dies early has a short run. So I compare at a fixed moment: of the men alive and not hit 1.5 s after the request, those who have gained a metre toward the cover against those who have not, and what follows from there to the tenth second.

### 4. The state weights

Hits a second of state, for shipped soldiers and for all arms, compared inside strata: time since contact, ambushers alive, ambushers with a view of him, place in the squad. The ratio is that of Mantel and Haenszel.

**2.3 survives** if the interval of two standard errors holds 2.3 and not 1. It **survives in part** if the interval lies between 1 and 2.3. It **does not survive** if the interval holds 1.

### 5. The known weakness

The difference in hits between staying and running is taken apart: seconds in each state times the common rate, and the rates that differ at the same seconds. An explanation is **supported** if its part is at least half of the difference at U80, has the right sign, and lies beyond two standard errors. At U200 it must not have the wrong sign beyond two standard errors.

| Explanation | What it must show |
| --- | --- |
| Runs called off or repeated | More seconds on the run than one clean run, and hits in these extra seconds |
| His fire lowers theirs | Fewer ambushers' rounds, or fewer hits a round, where he stays, with their suppression higher |
| The weights are wrong | With the weights of point 4 the sum gives the observed sign at both ranges |

### 6. The price and the interval

**The comparison is between arms, not between men who chose.** The first close round that a soldier answers is noted in every bCombat arm. Until then the arms are alike. From there I compare shipped squads (they run) with squads that do not (`B-run+stance`, or `B-cover+stance` where that is missing), and as a second reading with the prototype. This is close to an experiment by lot.

- **Prices** from 0 to 3 at even odds in steps of 0.05, **intervals** of 5, 10, 20 and 30 s. The odds are the true numbers: 3 to 6, or 6 to 6. *The soldier would perceive less. A price that fails with true odds is not saved by worse ones.*
- **A pair agrees with a scene** if the choice it gives to most soldiers there is that of the arm that did better. Better means fewer deaths beyond two standard errors. If deaths do not differ, more kills beyond two standard errors. If neither differs, any choice agrees.
- **Two readings of the ambushers who cannot be killed.** In the first the soldier cannot tell, so the price is the same as for the others. In the second the shot is worthless and the price is 0.
- **One price exists** if at least one pair agrees with every scene in the even missions, and the same pair agrees with every scene in the odd ones.
- **The sum is useful** only if following it, soldier by soldier, does better on the odd missions than the best single rule, always stay or always run, does.

### 7. The verdict

| Stop rule | Condition |
| --- | --- |
| **Passes** | Point 3 holds and one price exists |
| **Fails** | Point 3 fails, or no price exists under either reading |
| **Cannot be told** | Anything else |

A change to these rules after this commit is listed under *Deviations*.
