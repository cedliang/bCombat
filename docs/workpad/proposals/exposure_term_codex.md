# A term for exposure in the cover score: Codex's design

**Unreviewed proposal.** Written by Codex (GPT-6.3 Astra, xhigh) on 26 December 2026, reading `master` at `4860348d` without running anything. Nobody has checked it against the code or a run. Treat every statement as a claim to be tested, and its file and line numbers as of that commit. Filed for the builder who takes the work up. [Index](README.md)

**The question put to it:** A design, not code, for a term in the cover score that prices what a candidate place is open to: every enemy the soldier and his squad can place, and how wide an arc the place screens against what is not known; priced for the finalists only, behind the dev switch for cover. Asked for: the quantities and how they are computed, the arc, how it enters the comparison, where it lives, failure modes, tests and benchmark measures, stages, open questions.

---

## Exposure at the chosen cover

[Decision model](../../decision_roadmap.md#1-decision-model) · [Moving between positions](../../decision_roadmap.md#moving-between-positions) · **Proposal, 26 December 2026** · Base `4860348d` · Nothing built

## Decision and scope

A soldier has two walls to choose from. Both hide him from the man who fired. At the nearer wall he will be open to two other men his squad has seen. A metre farther on he can hide from all three. He should usually take the second wall.

Even when nobody has seen the other two men, a place which hides him over a wide angle should have some advantage over one which hides him only along the line of the incoming fire.

**I recommend a small penalty for exposure at the destination.** At most four points of the present cover score. Two and a half for other enemies the squad can place, one and a half for the ground left open towards the enemy.

The first version decides **which cover to run to**, in cases where running to cover already wins. It cannot start another run, take away a working shot, extend a hold or change an order.

The result worth having is fewer hits from other enemies, with the soldier arriving as soon and killing as many.

## Evidence before implementation

### What the checkout establishes

File names in the following tables are relative to `addons/main/lib/` unless otherwise stated.

| What happens today | Source |
|---|---|
| The reaction builds one snapshot with the perceived threat, its source, error, movement, stance, pressure, permissions and formation area. A bearing can supply the point for protection. | `utility.sqf:248–338` |
| A hit, a pass within 3 m, an unknown pass distance, suppression above 25 or a firing restriction makes the intent Evade. Fight needs a placed threat. | `cover.sqf:27–44`, `utility.sqf:304–306` |
| The search considers up to four houses and 16 hard outdoor objects. It keeps the best position on each outdoor object, and can keep a second, low position in a house. Terrain is a fallback below 30 points. | `cover.sqf:776–845,993–1041,1069–1123` |
| With an anchor, the initial protection tests are at 0.60 and 1.35 m outdoors, 0.85 and 1.35 m in buildings. Incoming moves require hard protection. A sheltered approach one metre before an outdoor point can earn eight points. | `cover.sqf:239–247,545–548,801–816,887–902` |
| The cheap score already has a term called `exposure`. It charges for the part of an incoming run beyond 14 m. | `cover.sqf:276–332` |
| The later comparison can measure four routes and four firing opportunities. These are independent budgets. Each route takes up to six hard-cover probes. A firing opportunity tests a muzzle and an eye, in up to two permitted stances. | `cover.sqf:7–12,343–370,1126–1285` |
| Stay and Continue receive 20 points for having the position or destination already. Press has its own commitment. Smoke enters after the destination comparison. Earlier options win ties. | `utility.sqf:15–27,103–115,340–392,476–519` |
| An unbeatable held option can prevent collection altogether. A protected answer can be reused for a second after rechecking the wall. A hit can reopen a search. | `utility.sqf:310–314,435–446,482–494`, `suppression.sqf:167–210` |
| The later voluntary move has its own comparison. It keeps alternative points before the outdoor reduction, estimates the time left of a 24 s opportunity, and tests the torso in the proposed firing pose. | `position.sqf:19–51,127–215,240–267` |

There are two differences between the brief and this checkout.

* **The switch is agreed but absent here.** The settings file says there are no dev features. The settings test expects none. The blind-hold record names `bcombat_dev_cover` as the maintainer's decision. Use that switch on the combined build. Do not introduce another. See `addons/main/config.sqf:963–970`, `tools/test_harness/bcombat_test.VR/tests/test_settings_init.sqf:115–138` and `docs/plans/blind_hold_return.md:103–110`.
* **The squad's clock is agreed in the draft.** The current `knowledge_from_raw` takes the newer of sight and danger. That is unsuitable for dating a reported position. The draft asks for the soldier's own estimate dated by the youngest sighting in his squad. See `geometry.sqf:10–34` and `docs/plans/blind_hold_return.md:48–50,103–107`.

`docs/plans/corner_routine.md` is absent. I have not assumed an interface to that branch. The work plan calls for the baseline with both lines together before this experiment (`docs/workpad/workplan.md:510–521`).

### What the earlier measurements say

These are reported results. I have not recounted the runs.

* In the corner comparison, **63 hits** came from other enemies on men hidden from the chosen enemy. For 21 of those hits the squad had certainly met the shooter before the run. For ten the shooter also had a line at the hold. The record explicitly calls these lower bounds because knowledge was not logged (`docs/workpad/workplan.md:298–299`).
* The reachable-cover study found that changing the score of one poor approach could send a soldier to a distant fallback. It also found exposed arrivals just 0.18–0.28 m short of the chosen point. In the favourable live wall scenes, exposure fell by about five to seven percentage points while progress fell by about four metres (`docs/research/reachable_cover.md:7–11,108–110,375–390`).
* The proposed conversion of the whole comparison to seconds of exposure failed its replay. No tested price of fire and interval explained both ranges in the decisive control (`docs/plans/position_comparison.md:304–308`).

**Where I disagree with the framing.** Forty-two of the 63 hits are unexplained by the recorded knowledge. We do not know that all 42 shooters were unknown. I would measure that split before setting the relative prices of known enemies and open ground.

I would also give no credit for the word *corner*. A long straight wall can cover most of the front. The outside corner of a building can leave a man open on both sides. The rays decide.

### Hypotheses

| Hypothesis | What would rule it out |
|---|---|
| Other enemies the squad can place distinguish useful alternatives. | The alternatives usually have the same protection against them, or the estimates seldom agree with the lines at arrival. |
| A wider local screen predicts fewer hits from unplaced enemies. | The measured width has no useful relation to the actual lines or hits, after separating pose, distance and scene. |
| There is enough choice among the existing finalists. | The useful alternative usually disappeared in the reduction to one point per object, or cannot be reached. |
| The soldier can use the safer place. | He arrives well enough hidden but must leave that protection to see or fire, and takes the hits then. |

The last result would direct the work towards the choice of the firing position within the hold.

## Proposed change

### 1. The situation

Use the existing synchronous reaction to incoming fire, a hit or a reconsideration. These enter through `bcombat_fnc_evasive_cover` (`suppression.sqf:124–165`, `event_handlers.sqf:134–135`, `task.sqf:2020–2024`).

For the first trial require a fresh, permitted search, a knowledge anchor, full detail and a local soldier in a local group.

Leave explicit requests, Halt, Contact Cover, voluntary moves and the later choice to rise or step out alone. Contact calls the same chooser and Halt calls the destination solver directly, so checking the trigger matters (`contact.sqf:67–77`, `halt.sqf:80–107`, `cover.sqf:931–957`).

A bearing without a placed shooter keeps today's answer in the first trial. It could orient the arc later. It must never identify a shooter for the new term.

### 2. Every other enemy the squad can place

Take one reading for the decision. Every finalist gets that reading.

1. Obtain `units group _unit`. Keep living local members of the same group, including the soldier.
2. Take the union of their `targets [true, 0]` lists. Deduplicate by object identity. A place on this list alone is insufficient.
3. For each identity read `targetKnowledge` once per member. Require the deciding soldier to have a group or personal knowledge flag, a hostile reported side, a valid position and error, and no ignore flag.
4. Find the youngest positive sight time, no later than `time`, from a living local member with a valid personal record for that enemy. Retain the member and the original time. An ignored record cannot contribute.
5. Pass the deciding soldier's position and error, with that age, through `bcombat_fnc_anchor_from_knowledge`. Keep its height correction. Reject a missing date or an age of 30 s or more.
6. Remove the enemy already used for the main protection score, by identity. Do not remove another man just because he is near the first.
7. Give the geometry code only the accepted ASL points, ages, errors and weights. Keep identities separately for diagnostics and ray exclusions.

The raw fields and existing anchor checks are in `geometry.sqf:20–34,85–101,129–140`. The 30 s memory is in `initiative.sqf:8–9`. This follows the squad rule in `docs/plans/blind_hold_return.md:50,65,105–107`.

The reading is private to this decision. No squad allocation, sharing between groups, new target, reveal, watch or change to a soldier's memory.

**Unverified.** The precise behaviour of `targets [true, 0]`, the flags, reported side, error, ASL height and sight time on server and HC. The earlier investigation reports that a place can precede its flags, that a heard shot can set a sight time, and that an old place can survive with a tiny error (`docs/research/holds_and_places.md:215–241`). Check the existing knowledge probe and the screened-peer test below. Keep the stricter admission until those readings agree on the combined build.

A heard shot may warn the soldier. It earns no view or firing opportunity. A danger time alone never dates a place.

#### The weight of a report

The following constants are proposed trial prices. They are not measured probabilities.

Let:

* \(a_i\) be the report's age in mission seconds.
* \(r_i\) be its error in metres.
* \(d_i\) be the horizontal distance in metres from the soldier to the reported place.
* \(r_i'\) be the larger of the soldier's and the dating member's reported errors, increased by the separation of their estimates. When the soldier dates his own report, use his error alone.

Use

\[
q_i =
(1-a_i/30)
\min\left(1,\frac{0.05d_i}{\max(0.5,r_i')}\right)
f_i
\]

where \(f_i=1\) up to 50 m and \(0.5\) beyond it.

The last factor is deliberately cautious. Beyond 50 m Arma can keep reporting a sight for 20 s without testing it again (`AGENTS.md:115`). I would trace a gradual fall between 40 and 60 m as a possible replacement for the step.

A report 6 s old at 40 m with one metre of error weighs 0.8. With eight metres of error it weighs 0.2. A fresh, precise report at 150 m weighs at most 0.5.

The error is a reason to trust the direction less. Its interpretation as a radius containing the enemy is **unverified**. I would not draw random positions from it.

#### The screen from a known enemy

For each accepted enemy and each finalist, cast **one FIRE ray** from the upper torso in the posture the soldier will use, towards that enemy's accepted ASL point.

Use `bcombat_fnc_hard_occlusion_hit`. Pass the deciding soldier and the reported actor as exclusions. The destination is the perceived point even if the actor has since moved.

For this first version:

* \(o_i=0\) if the ray meets hard cover.
* \(o_i=1\) if it is open.
* A malformed or indeterminate result is unmeasured.

Combine the readings as

\[
K=1-\prod_i(1-q_i o_i)
\]

An empty set gives zero. \(K\) is between zero and one. Each additional open direction can increase the charge. Several enemies cannot make the price grow without limit. A screened enemy cannot dilute the charge from an exposed one.

This is a bounded way to add warnings. It makes no claim that the enemies fire independently.

**Limitation.** One torso ray misses partial exposure. If fresh, precise reports prove useful, the next test is a second ray at the opposite shoulder, displaced towards the edge of the reported error. Keep the remainder of the decision identical.

### 3. The arc against enemies nobody has placed

Measure the shelter offered by **nearby ground and objects**. A hill or wall immediately beside the soldier is useful evidence against a whole direction. A house 100 m away is much less useful against a man whose whereabouts are unknown.

Start with the 180° facing the perceived threat. Use the horizontal bearing from the soldier's snapshot to the main anchor as the common centre for all the finalists.

Divide the front into six sectors of 30°.

| Sector centre relative to the threat | Two sample directions |
|---:|---:|
| −75° | −82.5°, −67.5° |
| −45° | −52.5°, −37.5° |
| −15° | −22.5°, −7.5° |
| +15° | +7.5°, +22.5° |
| +45° | +37.5°, +52.5° |
| +75° | +67.5°, +82.5° |

**Twelve rays per finalist.** Use the lower torso for the sample nearer the centre of the front, the upper torso for the other. Mirror the pattern left and right.

For each direction:

1. Take the candidate's feet in ASL. Add the torso height.
2. Project a point 24 m out along that direction. Its height is `getTerrainHeightASL` there plus 1.5 m.
3. Test the first eight horizontal metres of the line to that point with `hard_occlusion_hit`.
4. Count a sector as screened only when both rays meet hard cover. A gap in either sample loses that sector.

The estimated width is 30° times the number of screened sectors. It is a measure of supported directions. Two separate screened sectors do not establish that the gap between them is closed.

The charge uses the open share. Where the squad already has a placed enemy, reduce that sector's unknown weight so that a known line does not earn two full charges.

\[
A=\frac{1}{6}\sum_{j=1}^{6}(1-s_j)(1-w_j)
\]

Here \(s_j\) is one for a screened sector and zero otherwise. \(w_j\) is the greatest \(q_i\) of any additional enemy in that sector, or zero. Assign sectors once from the soldier's snapshot. Use a fixed boundary convention.

The main threat already earns the primary protection score. Its exact bearing lies between the central sectors and gets no separate arc ray.

**Why this front.** The incoming threat supplies evidence for it. The squad's direction of travel may be across that threat or away from it. A rear wall should not beat protection from the fight just because it hides more of the compass. A known enemy behind the soldier still counts fully in \(K\).

Test all-round sampling separately if hits from the rear are common. It costs another twelve rays at the same resolution.

#### What the rays can and cannot establish

`hard_occlusion_hit` calls `lineIntersectsSurfaces` with `"FIRE","NONE"`, takes up to four results, skips soldiers and recognised bush models, and falls back to `terrainIntersectASL` (`geometry.sqf:305–342`).

| Ground | Treatment |
|---|---|
| Wall with a gap | Use the intersections themselves. Never fill between two separated screens. |
| Fence | A wire or slat must actually intercept the sampled lines. The whole fence gets no credit merely for existing. |
| Bush or smoke | A blocked VIEW alone earns nothing. Keep the existing exclusion of bush models. |
| Window | A lower hit and an open upper line leave that sector exposed. |
| Slope | Use ASL and the ground at the projected point. Keep the candidate's own floor height. |
| Rock or irregular house | Use the intersections. Do not extrapolate a plane from one surface normal or a bounding box. |
| A body or an object touching the ray origin | A soldier is never shelter. Treat a zero-distance object hit as uncertain. Keep a confirmed terrain fallback distinct. |

**Unverified.** FIRE geometry on wire, foliage, glass and destructible pieces, the meaning of a hit at the origin, the four-result limit when people stand together, and the agreement of the short slope ray with actual opposing lines. Test these against a dense sweep and live rounds. In particular, a FIRE intersection is not proof that the ammunition will stop.

The earlier survey gives reason to avoid normals on fences and rocks (`docs/research/holds_and_places.md:282–301`). The proposed fan still misses narrow gaps. Its error must be measured.

### 4. The body at the place

A crouching soldier and a soldier standing to fire over the same wall give up different amounts of protection.

Use the existing nominal torso heights from `position.sqf:19–29`.

| Pose | Lower torso | Middle torso | Upper torso |
|---|---:|---:|---:|
| Down | 0.25 m | 0.32 m | 0.40 m |
| Middle | 0.55 m | 0.69 m | 0.80 m |
| Up | 0.92 m | 1.09 m | 1.23 m |

For the arc use the lower and upper columns. For a known enemy use the upper column.

**Which pose counts**

* A mission-fixed pose takes precedence.
* For Fight with a measured firing stance, use that stance for the upper sample. Use the supported shelter pose for the lower sample. A man who has to stand up to shoot pays for showing his upper body.
* For Evade, use the supported arrival pose. Do not invent a later rise.
* Give a kneeling arrival credit only where the existing movement and stance paths can supply it. Use the higher plausible pose where the result is uncertain. A proposed prone arrival gets no credit merely because a ray at 0.40 m would be blocked.

The firing test remains the existing one. Middle checks muzzle and eye at 0.82 and 1.05 m, Up at 1.30 and 1.53 m (`movement.sqf:5–13`, `cover.sqf:1255–1285`). These are opportunities, never a new sighting.

The current executor can choose an upright or crouched hop, marks some upright approaches for a kneel, and has separate handling for a walk and for arriving under suppression (`hop.sqf:622–654,763`, `task.sqf:2491–2496,2736–2745,3082–3118`). The stance resolver also has its own priorities (`suppression.sqf:1637–1679`).

**Unverified.** The pose actually delivered and how soon it is delivered for each start, weapon, movement method and mission stance. Record `stance`, `unitPos`, `animationState`, `velocity`, `eyePos` and the actual `selectionPosition` torso points transformed with `modelToWorldWorld`. Compare at arrival, at the first shot and three seconds later.

#### Allow for the stop

Before a different place may win, require protection from the main threat at the upper torso of the shelter pose:

* at the proposed feet,
* 0.4 m short along the approach,
* 0.4 m beyond.

Three rays per finalist. Use `bcombat_fnc_cover_beside_spot` for the ground correction (`hop.sqf:483–493`).

This is a test of whether the *new preference* is justified. Failure leaves the old choice available. Never reject the ordinary move on this evidence alone.

An upper-storey slot, a route through a wall or a route with a substantial turn makes that straight approach a poor prediction. Begin with outdoor landings on one level. A position beside the corner of a building can qualify. An interior `buildingPos` waits for the next stage.

#### Allow for the time taken

Use ten seconds from the choice as the first comparison interval.

Before enabling the preference, tabulate the actual time from choice to supported arrival on the baseline. Separate:

* stationary and moving starts;
* standing, kneeling and prone starts;
* ahead, beside and behind, measured against facing and motion;
* approaches of 1.5–4, 4–8 and 8–12 m;
* ordinary and impaired movement.

The action record already captures stance, speed, both bearings, distance, animation and damage at the request (`action.sqf:188–207`). The executor checks gait, weapon, animation, speed cap and route after selection (`predicates.sqf:556–585,589–649`, `hop.sqf:622–697`).

Use the 75th percentile time to a protected arrival in each supported class. Include refusals and unfinished trips as ten seconds for this estimate. Freeze the table before the comparison. Do not presume a successful hop from a dry appraisal.

A place can gain preference only if:

* its expected arrival is no more than 0.25 s later than the ordinary winner's;
* it is no more than 1 m farther;
* the existing path estimate has no more than 0.5 m of additional open travel;
* its approach and start belong to measured classes.

For a run below the path sampling minimum, use the whole length as open for this last guard. The existing path function returns `[0,0]` for a short, unpriced run (`cover.sqf:355–360`).

For the two or three alternatives use the same fraction of the interval left:

\[
D=\max(0,1-\max(t_{75})/10)
\]

Using the slowest of the compared arrivals prevents a longer journey reducing its own exposure charge.

Unknown delivery time leaves today's choice. The first trial can therefore start with the measured short approaches from rest. The moving start is an important separate test.

These are proposed restrictions on how much trust to put in the new term. There is no additional path request. Arma has no navmesh API, and `calculatePath` answers in later frames (`AGENTS.md:103–104,109`).

## How it enters the comparison

### The price

For a finalist whose current total is \(B\):

\[
\begin{aligned}
\text{otherEnemies}&=-2.5DK\\
\text{openArc}&=-1.5DA\\
\text{total}&=B+\text{otherEnemies}+\text{openArc}
\end{aligned}
\]

Both new contributions are in **cover points**. Both are non-positive. They have separate names in `terms`. The existing `exposure` entry keeps its present meaning.

The scale is deliberately small.

| Existing price | Points | Relation to the new charge |
|---|---:|---|
| One metre of travel | −1 | A credible extra threat can justify a modest change of distance. The delivery guards limit the actual detour. |
| Additional metre beyond 14 m under fire | −1.5 | Unchanged, on top of travel. |
| One sheltered metre on the route | +0.6 | Still earned from the existing path samples. |
| Full rather than low hard cover | +10 | More than the entire new charge. |
| Sheltered last metre outdoors | +8 | More than the entire new charge. |
| Firing opportunity | +15 low, +5 full | Either exceeds the maximum new charge. |
| Existing sheltered Stay or Continue | +20 | No change to commitment. |

Sources for the scale are `cover.sqf:7–12,261–268,292–325,343–370,1162–1165` and `utility.sqf:15–16,350–355`.

The prices do not excuse a failed main-threat test. They cannot outweigh an order, movement lock, firing restriction, unsafe lane, occupied place or reservation.

### Which finalists get the work

There is a trap in adding a negative term to an existing shortlist. A place never measured can win simply because everyone else paid the penalty.

I would use the following rule for the first experiment.

1. Run the ordinary collection, cheap scoring, route and engagement budgets unchanged.
2. Find the current best total \(B_{\max}\), before smoke.
3. For every option still present, calculate its upper bound. Include any possible unmeasured route refund and engagement bonus. Preserve equality.
4. A place needs the new measurements if its upper bound is at least \(B_{\max}-4\).
5. Proceed only when there are **two or three** such destinations, all have their needed route and engagement measurements, and the ordinary winner is a move.
6. If a held option, Press or an eligible smoke upper bound can reach \(B_{\max}-4\), keep the existing comparison unchanged.
7. Check the delivery guards. If the ordinary winner has a clear firing opportunity, do not let a blind alternative displace it in this trial.
8. Measure the contenders from the same situation. Apply the two terms together, or neither. Call `utility_best` on the ordinary options in their original order.

The highest score still decides. The original result is saved for diagnostics and for a measurement failure. There is no second selector at dispatch.

**Why the bounds hold.** An option below \(B_{\max}-4\) cannot overtake the leader even if the leader pays four points and the other option pays none. The ceiling on a new move cannot increase. A held answer that already ruled out a search remains sufficient.

The existing early exit and the two budgets can leave an option within four points unmeasured. In that case the new term abstains. Count these cases. If frequent, the next experiment changes the early exit to retain the four-point margin while preserving the same budgets.

The relevant sites are `cover.sqf:1141–1249`, `utility.sqf:435–455,476–519` and `suppression.sqf:167–187,234–252`.

### Worked example

These are invented readings for a calibration test. They are not observations from Arma.

A kneeling soldier is under loose fire. He has three hard positions. The first two are blind to the main threat from the permitted firing poses. He can stand and fire over the low wall. His mission permits that.

All three are on the same level. No slot or direction cost. The runs are open. All pass the shelter and arrival guards. The slowest measured arrival is 2 s, giving \(D=0.8\).

A squadmate has a six-second-old report of another enemy 40 m away, just outside the front arc. Its weight is 0.8.

| Contribution | Wall end | Building corner, outside | Low wall |
|---|---:|---:|---:|
| Main protection | 55 | 55 | 45 |
| Sheltered approach | +8 | +8 | 0 |
| Travel | −5 | −5.5 | −3 |
| Firing opportunity | 0 | 0 | +15 |
| **Present total** | **58** | **57.5** | **57** |
| Screen from the other enemy | Open | Hidden | Open |
| Screened arc | 60° | 150° | 0° at firing height |
| `otherEnemies` | −1.60 | 0 | −1.60 |
| `openArc` | −0.80 | −0.20 | −1.20 |
| **New total** | **55.60** | **57.30** | **54.20** |

The building corner wins. Half a metre more buys shelter from the other enemy and a wider screen.

Change one thing at a time.

* **Move the reported threat to the other side.** He can now see the corner and cannot see the wall end. Keep his bearing outside the front arc. The wall end scores 57.20, the corner 55.70. The wall end wins.
* **Remove the report.** The wall end scores 57.20 and the corner 57.30. The arc alone can just change this close choice.
* **Give the low wall its sheltered approach.** It now starts at 65. Neither rival is within four points. The soldier takes the low wall and keeps the firing opportunity. No new rays are needed.
* **Fix his stance at Middle where he must stand to fire.** The low wall loses the 15 through the existing engagement test. Its possible firing position earns nothing.
* **Put the building corner 3 m farther away.** The delivery guard refuses the extra journey regardless of the arc.

The zero on the low wall's sheltered approach means its point one metre short is open. Its nearer landing samples are protected. Those are separate tests.

## Cost and timing

The following counts are **additional work**. They exclude the present collection and finalist measurements.

Let \(M\) be the number of living local squad members, \(N\) the number of distinct listed identities and \(K_n\) the number of accepted other enemies. \(F\) is two or three finalists.

| Work | Calls |
|---|---:|
| Membership | One `units` read, locality and life checks per member |
| Enemy lists | \(M\) `targets` calls |
| Raw reports | At most \(M N\) `targetKnowledge` calls, including the deciding soldier's |
| Accepted anchor construction | At most \(N\) calls to `anchor_from_knowledge`, each with a position read and up to one terrain-height read at present |
| Known enemy rays | \(F K_n\) |
| Unknown arc | \(12F\) |
| Main-threat landing margin | \(3F\) |
| Arc ground heights | \(12F\) `getTerrainHeightASL` calls |
| Short and long landing ground heights | Up to \(4F\) `getTerrainHeightASL` calls through `cover_beside_spot` |
| Candidate feet | \(F\) `AGLToASL` conversions |

Each hard ray costs one `lineIntersectsSurfaces`, up to one `terrainIntersectASL`, and inspection of at most four results. The present filter can make up to eight `isKindOf` and four `getModelInfo` calls per ray (`geometry.sqf:318–336`).

**Trial limits**

* At most 12 local members, 32 distinct identities, 256 knowledge reads and **78 hard rays** per fresh decision.
* The ray count is \(F(15+K_n)\). With two finalists and three other enemies it is **36 rays**. With three finalists and the same enemies it is **54**.
* With two finalists and 24 other enemies it reaches 78. With three finalists and more than eleven it exceeds the allowance.
* On overflow omit the whole contribution. Record the reason separately. Do not quietly choose the first few enemies in engine enumeration order.

This is my qualification to *every enemy*. Either every placed enemy contributes or the decision uses the existing score. A hard limit and an unbounded number of enemies cannot both be guaranteed on an immediate reaction.

### Across frames

The ordinary cover decision is synchronous (`suppression.sqf:127–128`). Keep it so.

* No extra work in the per-bullet sensor.
* Charge the experiment at most once per soldier per mission second, using the previous search time already read by `cover_situation`. A hit can still reopen the ordinary decision immediately.
* Admit at most one additional exposure calculation per machine per `diag_frameNo` initially. Another soldier in that frame gets his ordinary answer immediately.
* Reserve the entire measurement budget before the first ray. Do not suspend half a decision or carry unused rays into the next one.
* Keep one machine-local frame number and cost counters. No per-soldier scheduled task, no cross-frame position cache.

The consequence is that simultaneous reactions can get different amounts of assessment. Record the proportion missed and the order of admission. If this is common, test a staggered, read-only squad report collection on the maintenance pass. Keep fresh geometry and the actual choice synchronous. The maintenance loop already yields between soldiers (`maintenance.sqf:185–191,333–355`).

The existing finalist budgets alone permit 24 path rays, eight muzzle rays and eight VIEW checks before terrain fallbacks (`cover.sqf:343–370,1226–1248,1255–1285`). The new maximum is substantial beside that. It is a ceiling to test, not evidence that the work is affordable.

I would retain the earlier research target of **one additional millisecond per ordinary fresh solve and four per four simultaneous reactions**, with no systematic extra frame or 0.1 s delay to the first response. Measure both median and tail. The older town measurements show why counting rays alone is insufficient (`docs/research/reachable_cover.md:59,137–153,306–344`).

If this misses the target, test the arc with eight rays and two finalists before adding a cache.

## Where it lives

All proposed function names below include the usual `bcombat_fnc_` prefix.

| File | Change |
|---|---|
| `geometry.sqf` | Add `cover_reports`. Return `[actor, pointASL, seen, error, source, weight]` for each qualified enemy, with separate counts and a completeness flag. Reuse the squad reader from the combined build if it has the same contract. |
| `geometry.sqf` | Add `cover_arc`. Take feet, the front bearing, the two torso heights and the sector weights. Return the sampled mask, width, open share and probe count. |
| `cover.sqf` | Add `cover_delivery` and `cover_exposure`. The former supplies the feasible pose, arrival estimate and landing checks. The latter returns the two exposure quantities and measurement status. Neither issues a command. |
| `cover.sqf` | Extend `cover_evaluate` to retain the outstanding upper bound of each option when the dev feature is active. Preserve the existing two returned budget counts. |
| `utility.sqf` | Add `cover_exposure_terms` for the pure arithmetic. In `cover_choose`, ask for the extra measurements after ordinary evaluation and before selecting the final winner and considering smoke. |
| `utility.sqf` | Extend `cover_decision_note` at the end of the diagnostic record. Keep the first five fields and the existing explanation intact. |
| `action.sqf` | Use the existing level-two option terms. Add a separate diagnostic record joining the exposure reading to the choice and action ID when requested by a benchmark. |
| `config.sqf` | Use the single global, default-off `bcombat_dev_cover` registration once present. No extra player setting. |

The current decision record and option logging are in `utility.sqf:521–561` and `action.sqf:9–25,150–170`. The current option records use zero as their ID. A diagnostic join will need an explicit decision identifier.

The new diagnostic fields should answer:

* What other places reached the comparison?
* Which were outside the four-point margin, unmeasured or refused a delivery estimate?
* What did the soldier and his squad know at that moment?
* Which heights and bearings were tested?
* What were the ordinary and final totals, including the two new contributions?
* Did the winner change? What was actually issued?

**Switch off.** No new reports, rays, timing table lookups, cost claims, diagnostic fields, changed bounds or changed ordering. No change to the original `cover_score` or its existing term names. The feature must leave destination-only callers and the voluntary comparison alone.

### Ownership and release

No new issuer. No reservation during comparison.

`cover_dispatch` still checks permission, ownership, vacancy and reservation before `task_set` and the reservation (`suppression.sqf:292–312`). `cover_launch` still checks locality, the actual order and permission at first issue (`task.sqf:2140–2178`). The existing movement claim and hold remain responsible for release (`owner.sqf:4–29,349–374`, `task.sqf:1433–1447`).

A lost permission, changed order or refused launch ends the choice by the present rules. A failed movement admission does not authorise a different move. Smoke retains its existing fallback.

The report snapshot dies with the call. The machine's frame counter holds no unit or enemy. No additional state requires transfer or restoration.

## Where it can choose worse

| Failure | Guard and evidence to keep |
|---|---|
| He crosses more open ground for a safer end. | One metre, half a metre of extra open travel and 0.25 s limits. Measure actual travel, first movement and hits before arrival. |
| He hides where he cannot fight. | Preserve an existing clear firing opportunity. Measure first useful shot, kills and long blind holds. |
| He arrives beside the protection he bought. | Check both sides of the stop. Observe actual feet and torso. Separate ordinary walk, hop, turn and ATTACK endings. |
| Every soldier wants the same inside corner. | Keep the floor-aware reservations and occupancy checks. Count approaches within 0.6 m, blocked moves and distance between held soldiers. A reservation does not reserve a route. |
| He changes his mind repeatedly. | Stable ties, unchanged commitment and cooldowns. Never reopen a move for this term. No per-frame rescore. |
| A stale report keeps him hiding. | Original sight time, declining weight and a hard expiry. No refresh from geometry or danger. |
| A very small gap is mistaken for a closed wall. | Require both samples. Check rotations and a dense reference. Keep the charge small. |
| A nearby soldier conceals a surface in the ray results. | Exclude people, test crowded lines and record ambiguous results. Abstain if the measurement is incomplete. |
| The best landing on the wall never reached the final comparison. | Trace discarded points in a separate, expensive reference. Do not expand the ordinary search at the same time. |
| The score buys a safe hold, then the corner routine exposes him elsewhere. | Measure the original landing, the routine's seat and the place of each shot separately. Do not credit an unoffered corner step. |
| The budget favours whichever soldier happened to react first. | Reverse admission order. Measure missed assessments and outcomes by squad position. |

The crowding risk has already appeared in the earlier selector experiment. Across two admission orders the close pairs increased from 11 to 29 of 72 (`docs/research/reachable_cover.md:233–237`).

## Implementation and verification

### VR tests

Existing test names below are registered in `tools/test_harness/bcombat_test.VR/initServer.sqf:14–133`. New names are proposals.

| Test | What must hold |
|---|---|
| Extend `test_evidence` | The deciding soldier can use an accepted squad report. A report alone cannot grant personal sight. Danger alone, another squad, a dead or remote witness, an ignored enemy, bad error, malformed position, future time and expiry cannot supply the date. Multiple witnesses do not multiply one enemy. |
| New `test_cover_exposure_knowledge` | Move an unseen enemy while keeping the supplied raw reports constant. Every score and ray endpoint remains identical. Change only the report, then its age and error. Check the expected reversals. |
| New `test_cover_exposure_arc` | Open ground, wall centre and end, a return wall, fence, bush, low wall, window and a gap. Mirror each layout and rotate it through half a sector. Compare with the dense reference. |
| Extend `test_cover_slope` | Uphill, downhill and a floor above the ground. The arc and landing offsets use the correct feet. No credit from a line beginning inside the object. |
| Extend `test_cover_intents`, `test_evade_posture` | The measured firing pose changes the price. Fixed UP, MIDDLE and DOWN remain fixed. Test suppression 25 and 26, pass 3 and 3.01 m, a hit, hold fire, a blocked lane and a mission fire lock. |
| Extend `test_cover_decide` | The worked examples. Equal totals retain enumeration order. Every named sum equals the published score. Reverse enumeration for non-ties. Compare the bounded answer with a small exhaustive reference. |
| Extend `test_cover_path` | Zero new probes outside the shortlist. Original route and stance budgets remain independent. A missing route price is not a sheltered run. An unmeasured rival within four points cancels the new comparison. |
| Extend `test_evasive_cover`, `test_smoke_decision` | Protected reuse, changed shooter, removed wall, reopened hit, explicit Move and a live smoke rival. No new search or action through the cache. |
| Extend `test_cover_slot`, `test_cover_launch`, `test_cover_launch_waypoints` | Several simultaneous choices, different floors, occupied and newly reserved places, replacement orders, the formation leash and an edited waypoint. |
| Extend `test_hc_locality`, `test_hc_action_records` | Transfer the soldier and separately the witness. No foreign report survives, no duplicated task or lingering reservation. |
| Extend `test_settings_init`, `test_action_records` | One dev switch, initially false, unchanged off-path totals and probe counts, and correct choice-to-action attribution. |

The current synthetic budget cases provide a useful pattern (`tests/test_cover_decide.sqf:82–188`). The existing live intent test checks a protected landing and a usable muzzle and eye independently (`tests/test_cover_intents.sqf:218–268`).

For any implementation, run the three normal tiers. Require ten clean independent repetitions of each new live fixture, then the complete HC suite with locality passed and no script errors or warnings. Register new tests and update the shard plan as described in `tools/AGENTS.md:7–23,28–46`.

### The benchmark that answers the question

The existing corner lanes have one enemy and damage disabled. They provide useful geometry and participation controls (`bench/bench_corner.sqf:1–39`, relative to `tools/test_harness/bcombat_test.VR/`). They cannot establish the intended survival improvement.

Add a benchmark with **two genuinely available covers and several live enemies**.

| Scene | Question |
|---|---|
| Wall end and building corner. One shooter ahead, another 35° to the side. | Does a personal report of the second shooter change the place and reduce his hits? |
| Same scene. A screened soldier receives the second man's place from a squadmate. | Does the squad report buy the same protection? |
| Same scene. Nobody has placed the second man when the run begins. He opens fire after the choice. | Does the arc help on its own? |
| Same scene with the second man on the other flank, then behind. | Does the choice reverse when it should? What does the front-only arc miss? |
| Low wall with a shot against a deeper blind corner. | Does the soldier keep participating? |
| Safer point 1, 3 and 6 m farther away, with open and sheltered approaches. | Does he pay for the journey? |
| One genuinely useful wall and several poor alternatives. | Does he refuse a speculative improvement? |
| Three soldiers reacting together, narrow opening and two arrival orders. | Does the change cause crowding or delayed responses? |
| Window, wire, break in a wall, stone, tall vegetation, slope and actual Altis buildings. | Does the prediction survive changes of model and ground? |

Use mirrored lanes. Include standing, crouched, prone and moving starts. Run YELLOW and RED at the same prices. Include mission-fixed stances. Retain damage-free lanes for diagnosis and damage-enabled fights for the decision.

Use the registered `bench_close_fight`, `bench_teamfight` and `bench_teamfight_altis` for ordinary opportunities. Include both close-fight orders, broken ground, village and route edits. The scene declarations are in `bench_close_fight.sqf:1–24`, `bench_teamfight.sqf:1–27` and `bench_teamfight_altis.sqf:1–22`.

Keep `bench_corner`, `bench_doorway`, `bench_first_contact`, `bench_advance`, `bench_attack`, `bench_smoke_cover` and `bench_steady_travel` as controls.

### Count the other shooter's hits properly

This is the most important addition to the observer.

At decision time save the following in a benchmark-only record:

* The victim's ID, decision ID and simulation time.
* The main anchor's ID and source.
* Every qualified report, witness, age and error. Mark incomplete enumeration.
* The chosen feet, pose, ordinary alternative and new quantities.

Join each subsequent opposing projectile hit to its shooter and victim. Take the first physical move arising from that decision. Keep hits before movement, during travel, in the hold and while coming out to shoot separate.

Report four categories for the shooter at the time of choice:

1. The main threat.
2. Another personally placed enemy.
3. Another enemy placed through the squad only.
4. An enemy for whom the complete reading had no qualified report.

Add **unknown attribution** for missing readings or failed projectile links. Never put those into the fourth category.

Also compare against the enemy the victim was actually firing at, with a separate category for no established firing target. A cover anchor, an assigned target and the man struck by a round need not coincide.

The present teamfight observer tags projectiles during `FiredMan`, links them during `HitPart`, and records only a selection of shot events (`bench/teamfight_observer.sqf:522–575`). Extend the diagnostic observer to retain the full necessary join. Keep its truth out of the mod.

Use observer version 4 or later. The earlier observed-effect count used the wrong side (`bench/teamfight_observer.sqf:14–20,122–129`, `docs/workpad/workplan.md:300`).

**Unverified.** Projectile-link completeness, the event ordering for a shot and an almost simultaneous decision, and the reliability of identifying whom the soldier fired at. Check against controlled lanes with one shooter at a time, known shot counts and overlapping fire. Retain the missing fraction.

### Measures

The primary outcome in the controlled fights is **hits taken from the other enemies per soldier assigned, over the first 30 s from the stimulus**. Use fixed shooter identities in those scenes. Count soldiers who never move and those who die.

For the live fights also report hits per deployed soldier over the complete fight. Use the decision-linked windows to explain them. Do not count one hit against several overlapping windows.

| Part | Record |
|---|---|
| Opportunity | Fresh searches, positions offered, close comparisons, complete measurements, budget refusals, changed winners |
| Choice | Winner and runner-up, each contribution, pose, predicted arrival and predicted open directions |
| Admission | Accepted, refused, method and reason |
| Start | Seconds to first order, 0.5 m and 2 m nearer |
| Arrival | Seconds, success, actual feet relative to the point, orders lost, abandoned moves and timeouts |
| Effect | Actual torso screen from the main and other enemies, at arrival, three seconds later and at each shot |
| Participation | Personal observations, useful shots, linked hits, kills, time to first shot and longest silent interval |
| Mission | Ground gained, formation gap, close pairs, edited orders obeyed and time to rejoin |
| Cost | Knowledge reads, rays, terrain fallbacks, complete decision time, worst frame and time to first response |

The existing action records already establish much of the movement sequence (`action.sqf:14–54,188–232`). The teamfight observer samples the real torso and adds an arrival and three-second reading (`bench/teamfight_observer.sqf:111–148,612–630`).

For this study add a one-second continuous screen near the selected point, beginning within ten seconds of the stimulus. Report it against all assignments. A controller's arrival is insufficient by itself. The current arrival conditions admit several different physical endings (`task.sqf:2355–2379`).

### What will decide it

Fix the following **before the run**. These are recommended engineering thresholds for the trial.

| Measure | Worth continuing | Harm or reason to stop |
|---|---|---|
| Other enemies' hits, controlled fights | At least 15% fewer and at least 0.05 fewer per assigned soldier over 30 s | No supported improvement after the planned repeats |
| Total deaths | No increase | An increase of 0.03 deaths per soldier |
| Kills | No reduction | A loss of 0.10 kills per soldier |
| Arrival | No slower and no less frequent | Median 0.25 s later, 90th percentile 0.50 s later, or three percentage points fewer arrivals |
| Sustained main-threat protection | No reduction | Three percentage points fewer |
| Participation | No reduction in useful firing | Five percentage points fewer living soldiers firing in the first 30 s |
| Ordered progress | No material loss | Three metres less per soldier over 60 s, or five points more failed reorders |
| Congestion | No material increase | Five points more pairs approaching within 0.6 m |
| Cost | Within the budget above | Repeated excess, extra missed frames or a 0.1 s delay to reaction |
| Permissions and cleanup | All preserved | Any reproducible new violation |

A small measured fall in kills or slower arrival is adverse evidence even below the stop thresholds. It leaves the improvement undecided until the comparison has enough precision. Do not describe an inconclusive result as harmless.

**Comparison design**

* First run the same combined baseline against itself. Same mission, settings, observer, host and frame cap.
* Run the baseline with `bcombat_dev_cover` on against the candidate with the same setting on. Keep the corner and blind-hold behaviour identical in both. Compare matched revisions, or use a benchmark-only script variable to isolate the exposure term.
* Compare the candidate with the switch off against the ordinary baseline separately.
* Use fresh missions, normal speed, randomised launch order and recorded seeds. Run 60 and 30 frames per second separately.
* Start with 12 matched missions per controlled condition as an excluded pilot. Use their variation to fix the final number before measuring. I would budget 48 pairs per decisive condition initially, with independent confirmation.
* Run the standard panel and the close-fight panel with at least ten mirrored pairs each, with matching same-build controls. Increase the count for casualties and progress when unresolved.

Use the mission as the independent observation. Pair differences by scene and orientation. Report the paired mean, uncertainty, signs and worst cases. For the large fights require the repository's three-standard-error rule with consistent signs or independent replication. Judge harm separately in each decisive scene.

The standard procedure, including the setting controls and current panel options, is in `tools/AGENTS.md:63–95`. The analyzers' repeat ranges alone are descriptive (`tools/benchmark_analysis.md:100–106`).

After implementation the ordinary comparison remains:

```sh
python3 tools/run_tests.py ab --base master --head .
```

For the incremental comparison, once the common baseline has the Cover switch:

```sh
python3 tools/run_tests.py ab --base <combined-base> --head . \
  --force-setting bcombat_dev_cover=true \
  --action-records both --randomize-order --order-seed 20261226 \
  -k bench_close_fight --repeat 10
```

For each resulting run:

```sh
python3 tools/analyze_benchmarks.py <run_dir>
python3 tools/teamfight_analysis.py <teamfight_run_dir>
python3 tools/action_records.py <run_dir> --split moving
python3 tools/action_records.py <run_dir> --split stance
python3 tools/action_records.py <run_dir> --split method
```

Keep the original rows, report, plan, manifest and worker logs. Check mounted digests, actual settings, exclusions, measured against emitted counts and the corresponding same-build comparison. Follow `tools/benchmark_analysis.md:7–22,51–73,83–98,127–131`.

**In play.** Watch a short wall, a street corner and a low garden wall. Watch the man who gets there second. Does he find another place? Does a soldier who hides come back into the fight? Does he obey the next order? Include SP, hosted and dedicated MP, a Headless Client handover, Zeus and a human joining late.

## Stages

| Step | Work | Proceed when |
|---|---|---|
| 1. Measure the opportunity | Add a diagnostic reading to the combined baseline. No change to winners. Recover the other shooters' knowledge at the actual decision and measure the fan against real lines. | There are recurring alternatives and the proposed measure distinguishes them. |
| 2. Known enemies | Two finalists, outdoor landings, eligible short approaches from rest. The known-enemy contribution alone. | Changed choices start, arrive and reduce hits from placed enemies without harm. |
| 3. Unknown arc | The same comparison with the arc alone, then both together. | The arc predicts exposure from unplaced enemies and improves the combined result. |
| 4. Delivery | Add measured moving starts, a third finalist and further approach classes independently. | Each extension recovers useful decisions at acceptable cost. |
| 5. The place he fires from | Evaluate the actual proposed seat and firing position of the corner routine, where that routine can supply them. | The earlier results show exposure at the shot is the remaining loss. |
| 6. Earlier alternatives | Revisit the second point on an object, then buildings, only against a reference that retains them. | The trace shows a recurring useful place lost before the comparison. |

The smallest behavioural experiment is step 2. The smallest experiment capable of addressing the unexplained majority is step 3. I would budget for both.

If the trace shows that most of the lost men chose a good hold and were hit after moving out of it, stop work on destination weights and carry the same measurement into the corner routine's comparison.

## Questions for the maintainer

1. **Should a safer place ever make him leave a position he would otherwise keep?**
   I recommend no in the first trial. Decide that separately once we know what the term buys between destinations.

2. **How much extra running is acceptable for a better screen?**
   I recommend one metre at most, with the time and open-travel limits above. Do not pay for an extra second under fire.

3. **May he sacrifice a measured firing opening for better shelter from another enemy?**
   I recommend preserving the opening initially. If measured crossfire regularly kills him there, test the trade directly.

4. **Should unseen directions behind him count?**
   I recommend the front half first. Known enemies count all round. Widen the unknown arc only if the recorded hit bearings justify it.

5. **Should a vehicle the squad can place contribute?**
   I recommend yes as a perceived source of exposure, with the same initial price. No special reading of its weapon, crew or intention. Trace it separately before considering a higher price.

6. **What should happen when there are more reports than the immediate budget can handle?**
   I recommend keeping the ordinary answer for that decision. If common, spread report collection across frames before considering a smaller selection of enemies.

The squad's right to supply its own sight time, the formation leash and the dev switch are already settled in `docs/plans/blind_hold_return.md:101–110`. I would not reopen them here.

## Results and handoff

Read-only assessment of `4860348d`. No files changed. No build, test, benchmark or human playtest performed. The weights, fan, time limits, costs and acceptance thresholds are proposals. The corner branch's implementation has not been inspected.

The first thing I would establish is whether the inexpensive fan can tell apart the places it is meant to distinguish.

## Runs I ask for

### 1. Does the existing squad report supply a usable place without personal sight?

Run `test_evidence` and `test_perception` five times each on fresh servers. Return their logs, including `screened peer` and the raw first-sight records.

The relevant cases are `tools/test_harness/bcombat_test.VR/tests/test_evidence.sqf:52–97` and `test_perception.sqf:1–62`.

A screened member with a group flag, a credible position and no personal sight time supports the proposed separation of place and date. A member acquiring his own sight invalidates that particular control. A missing or unusable place despite the group report calls for inspecting the knowledge reader before pricing anything.

The existing `knowledge.sqf` investigation under `docs/research/probes/holds_and_places/` is the longer follow-up if the readings disagree. Its instructions are in that directory's `README.md:65–85`.

### 2. Can twelve rays distinguish the useful screens?

Run the following new probe three times at 30 server frames per second and three times at 60, in fresh VR missions. Check the proposed ground against the current isolation map before registration. It needs no soldier or target.

Proposed file `tools/test_harness/bcombat_test.VR/tests/test_exposure_arc.sqf`.

```sqf
// Compare a twelve-ray front with a dense sweep of the same ground.
// The objects stand still. No soldier, knowledge or movement is involved.
// Each row gives the pose, rotation, coarse and dense screened degrees,
// the six coarse sectors and the number of hits at the ray origin.

private _cleanup = [];
private _origin = [3800, 3650, 0];

private _cases = [
    ["open", []],
    ["wall middle", [
        ["Land_Stone_8m_F", 0, 1.4, 0]
    ]],
    ["wall end", [
        ["Land_Stone_8m_F", -3.6, 1.4, 0]
    ]],
    ["return wall", [
        ["Land_Stone_8m_F", -3.6, 1.4, 0],
        ["Land_Stone_8m_F", 0.9, -2.4, 90]
    ]],
    ["gap", [
        ["Land_Stone_8m_F", -4.35, 1.4, 0],
        ["Land_Stone_8m_F", 4.35, 1.4, 0]
    ]],
    ["low", [
        ["Land_BagFence_Long_F", 0, 1.2, 0]
    ]],
    ["wire", [
        ["Land_Net_Fence_4m_F", 0, 1.4, 0]
    ]],
    ["block edge", [
        ["Land_VR_Block_05_F", -2.2, 6.3, 0]
    ]]
];

private _sites = [];
{
    _x params ["_name", "_objects"];
    private _base = _origin vectorAdd [40 * _forEachIndex, 0, 0];

    {
        _x params ["_class", "_east", "_north", "_dir"];
        private _p = _base vectorAdd [_east, _north, 0];
        private _obj = createVehicle [
            _class, _p, [], 0, "CAN_COLLIDE"
        ];
        [!isNull _obj, format ["fixture missing %1", _class]]
            call BCT_assertTrue;

        if (!isNull _obj) then {
            _obj setDir _dir;
            _obj setPosATL _p;
            _obj enableSimulationGlobal false;
            _cleanup pushBack _obj;
        };
    } forEach _objects;

    _sites pushBack [_name, _base];
} forEach _cases;

sleep 0.5;

{
    _x params ["_name", "_base"];
    private _feet = AGLToASL _base;
    private _inside = 0;

    private _ray = {
        params ["_bearing", "_height"];
        private _from = _feet vectorAdd [0, 0, _height];
        private _far = _feet vectorAdd [
            24 * sin _bearing, 24 * cos _bearing, 0
        ];
        _far set [2, (getTerrainHeightASL _far) + 1.5];

        private _to = _from vectorAdd (
            (_far vectorDiff _from) vectorMultiply (1 / 3)
        );

        ([_to, _from, objNull, objNull]
            call bcombat_fnc_hard_occlusion_hit)
            params ["_blocked", "_hit", "_obj"];

        if (_blocked && { !isNull _obj }
            && { _from vectorDistance _hit < 0.01 }) exitWith {
            _inside = _inside + 1;
            false
        };
        _blocked
    };

    {
        _x params ["_pose", "_lo", "_hi"];
        {
            private _turn = _x;
            _inside = 0;
            private _mask = [];

            {
                private _centre = _x;
                private _sign = [-1, 1] select (_centre > 0);
                private _inner = _turn + _centre - 7.5 * _sign;
                private _outer = _turn + _centre + 7.5 * _sign;

                private _low = [_inner, _lo] call _ray;
                private _high = [_outer, _hi] call _ray;
                _mask pushBack (parseNumber (_low && _high));
            } forEach [-75, -45, -15, 15, 45, 75];

            private _coarse = 30 * ({ _x == 1 } count _mask);
            private _dense = 0;
            for "_i" from 0 to 179 do {
                private _angle = _turn - 89.5 + _i;
                private _low = [_angle, _lo] call _ray;
                private _high = [_angle, _hi] call _ray;
                if (_low && _high) then {
                    _dense = _dense + 1;
                };
            };

            diag_log text format [
                "[BCOMBAT_TEST] INFO exposure arc %1",
                [_name, _pose, _turn, _coarse, _dense, _mask, _inside]
            ];

            if (_name == "open") then {
                [_dense, 0, "open-ground fixture"]
                    call BCT_assertEqual;
                [_coarse, 0, "open-ground coarse fixture"]
                    call BCT_assertEqual;
            };

            if (_name == "wall middle" && { _turn == 0 }) then {
                [_dense > 60, "wall must screen the test site"]
                    call BCT_assertTrue;
            };

            sleep 0.01;
        } forEach [-15, -7.5, 0, 7.5, 15];
    } forEach [
        ["Middle", 0.55, 0.80],
        ["Middle to Up", 0.55, 1.23],
        ["Up", 0.92, 1.23]
    ];
} forEach _sites;

[_cleanup] call BCT_cleanup;
```

Return the `INFO exposure arc` rows and any fixture failures. The dense sweep is a reference for angular sampling only. It uses the same intersection function, so cannot establish ballistic protection independently.

**How I would read it**

* Keep the twelve-ray proposal if its median absolute error is at most 15°, its 90th percentile error is at most 30°, and it preserves the ordering of places whose dense widths differ by 45° or more in at least 90% of comparisons.
* If turning the front by 7.5° repeatedly reverses that ordering, try more directions or a less valuable arc.
* If the wire looks as solid as the stone wall in the dense sweep, investigate FIRE geometry before spending more rays.
* If the block edge and wall end have similar widths, retain that result. It would directly challenge the proposed advantage of the building.
* If raising the upper sample removes most of the low wall's width, keep the posture distinction.

### 3. Does the current baseline still deliver the two different cover choices?

Run `test_cover_intents`, `test_cover_path` and `test_cover_slope` five times each, separately, with fresh servers. Return the wall choices, path timing lines and any failed arrival assertions.

The key cases are in `test_cover_intents.sqf:63–116,179–201,246–266`, `test_cover_path.sqf:88–147` and `test_cover_slope.sqf:80–119`.

The present intent should reverse the tall-wall and low-wall choice. The path term should still reverse the two-wall choice. The slope checks should preserve the difference between a point on the ground and a floor above it.

If those controls fail on the combined baseline, separate the change in selection or arrival before adding exposure. Otherwise they provide the first unchanged cases against which to judge the new term.
