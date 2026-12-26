# Counting corners in Altis towns

[Findings](../../town_corners.md) · [Research guide](../../README.md) · [Benchmark](../../../../tools/test_harness/bcombat_test.VR/bench/bench_teamfight_altis.sqf)

## Reproduce the accepted sample

Run from the study checkout at `33f9f5e8` plus this probe. The runner mounts the git build of v1.30 and packs overrides into a temporary mission. It leaves the test registry, scene files and addon alone. Use an empty output directory. One slot is one fresh 150 s fight, in the shared queue through `run_tests.dispatch`. There is no retry or repeat loop. A survey and a replay each use separate servers without combat.

```sh
export BCOMBAT_ARMA_SESSION=town_count
D=docs/research/probes/town_corners
O=.hemttout/town-recount
python3 "$D/test_read.py"
python3 "$D/run.py" survey --out "$O/ground"
python3 "$D/run.py" fight --town Sofia --slots 1 --out "$O/fights"
python3 "$D/run.py" fight --town Neochori --slots 1 --out "$O/fights"
python3 "$D/run.py" fight --town Sofia --town Neochori --slots 2 3 --out "$O/fights"
python3 "$D/run.py" fight --slots 4 5 --out "$O/fights"
python3 "$D/run.py" fight --slots 6 7 8 --out "$O/fights"
python3 "$D/run.py" replay --fights "$O/fights" --out "$O/replay"
python3 "$D/read.py" "$O/fights" --replay "$O/replay"
```

Slots 1, 4, 5 and 7 have west attacking. Slots 2, 3, 6 and 8 have east attacking. Slots 2 and 5 are controls, marked with a trailing minus by the reader. The rejected Kavala pilot block is described in the report. To collect a new complete panel at the final locations, include Kavala in slots 1 to 3 too. Never pool origins. Changing the build for a future comparison requires checking the embedded function copies, state layout and event scope again.

Each RPT starts with the run, slot, scenario variant, build revision, mod digest, packed mission digest, requested frame cap and harness verdict. Read only a single cohort at a time. The reader checks a complete action stretch, roster, scene and ordinary benchmark row. It also checks hold starts per soldier against holding actions and fresh stays against the WIN counts where those name the winner. The action stretch can close just after the 150 s window. Without `--replay` it prints Table 1 alone and the fight audit. With it, each reply must also match the fingerprint of its input event.

## The clock and the denominator

`TC_frame` samples the six original eight-man squads in turn at offsets 1/12, 3/12, …, 11/12 of each mission second after `BTF_t0`, on the first frame due. Native AI on foot and alive count, including a fleeing or incapacitated survivor. Each batch logs the roster separately. A key is fight, elapsed whole second and roster number. Miss a batch or a row, repeat a key or encounter a new reason and the reader fails. A brief state can fall between two samples.

A squad contacts an enemy on the mod's `squad_view_age` test, looking through group targets in the last 30 s. A living squad member needs a personal sight time plus VIEW to the perceived point or a mod sight stamp. This screens out some purely heard shots. The last qualifying date survives for 30 s even if the witness dies. A native enemy `Suppressed` event on the man also counts for 15 s. This measures perception and rounds passing near him. A bullet aimed at him that generated no event is invisible to the second test.

Outside a begun hold, horizontal speed at least 0.5 m/s counts as moving. For the rest, fire geometry at 0.60 m, as in `unit_in_cover`, must stop a ray towards his perceived place within 2 horizontal metres. The short ray includes terrain and ignores men and bushes. Prefer his assigned, attacked, held and nearest opponents, then other recent targets. Use a credible anchor with sampled sight preferred, then a known raw place or a perceived fire bearing. Open means no confirmed close screen. The reader separately reports stationary seconds with no point at all as `unplaced`.

## From arrival to a shot

Use the owner's nine-field hold with a nonnegative release time. Its three-field travel claim has no hold yet. Number the hold on a holding CLOSE, on first sight in `bcombat_corners` or at the sample, by reference identity. The action counts and the per-frame list catch short holds. No state is inferred from an order alone.

- In `ask`, watch changes in the routine's `said` counters each frame. Carry the most recent completed refusal through the retry delay. In particular the cheap `corner_hope` rejection increments a refusal even when `asks` is zero. A later barred attempt replaces a previous failed search. The first live gate applies before a verdict, otherwise the answer is pending. After the routine is gone, sample the current gate or count ended. These are time assignments, not a counterfactual estimate of seconds recoverable by removing a guard.
- At a busy or permission refusal, read the first failing clause in `corner_tick_ask` and `raise_in_cover_free` order. Double checks of distance collapse to one. The caller passes walking true, so the speed veto cannot apply. The negative detail distance bypasses the detail veto. A gate that cleared before the next observer frame is labelled changed. A held record can outlive a usable spot.
- For “no line past the edge”, use the previous frame's head of the actual queue if there was one. Otherwise rebuild the routine's perceived list for the cheap rejection. Ask `corner_find` with the same 0.3 m spacing. Screened requires a refined kneeling anchor within 2.2 m, hard lee and hiding room, which then fails the long line. If none reproduces that transition, count no usable end. This operational split can miss a physical end with no hiding room. A later view or a different sightline can also change the result. `done` reports missing points and reopened edges as checks.
- `watch`, `wait`, `seat` and `away` are offered but unseated, including interruptions. Only `hold` is seated and waiting. `out`, `fire`, `back` and `fix` make a turn. Join the action ID to its first-round LEG, crediting the entire sampled turn if it fired. Turns interrupted or still open at the end get credit for observed rounds only. Totals of actions include turns between ticks or outside contact.

## Geometry replay

The normal teamfight action tap runs at level 1 in the controls. The observed missions request level 2 through the benchmark variable. `action_offer` emits one OPT for press per reactive comparison. Its synchronous CBA event lets the observer read the winning `_best`, situation `_s` and actual `_options` in scope. The survey logs that calling convention. A missed scope fails a fight. On a stay, record the original ASL point and perceived target immediately. On a cover win, carry the offered destinations through the same man's same-frame OPEN to the landing. At a hold use the point he can place then, falling back to the recorded threat. A throttled, locked or dominated decision without finalists offered no spots. Count fresh choices only, excluding cache reuse. Halt and other moves without such a comparison have an unknown list, even though the selected destination is known.

On a fresh map, take vertices of the oriented FireGeometry box (fallback to model bounds) of terrain houses, buildings and walls centred within 45 m. Require a model at least 2 m long and 1 m tall. Exclude fences. Measure horizontal distance to the vertex. Look 1.3 m back along the threat line and 0.35 m inside, trying both sides. Exclude a spot if **any** offered finalist lies within 2.2 m of this hiding place, even across a wall or on another floor. Require the same object at knee, torso and head, a clear lateral passage and an eye line clear for 3 m just outside (0.30 to 0.90 m beyond). Then try the routine's eye and muzzle line to the perceived point. Skip points within 3 m of the vertex. Count the event once at each containing radius, using separate minima for an end and a line. The 99 m sentinel means none found through 20 m. A missing list gives only an upper bound and is kept separately. A missing target gives no direction.

Box vertices miss irregular faces and can sit out from the wall. Panel joints, balconies and terrain can fool the rays. The fixed depth tests fewer standoffs than the real routine. Damage and dynamic objects in the fight are absent. No route, permission, occupation, threat freshness at arrival or actual shot is implied.

## Side effects and audit

The probe owns only `TC_*` state and its mission, unit and CBA handlers. It removes its handlers at the end. The benchmark retains its own orders, settings and observation. No new order, reveal, random choice, mod event requesting an action or write to mod state is made by the observer.

The following direct `bcombat_fnc_*` calls were checked on v1.30 including their callees.

- `cover_hold`, `cover_field`, `cover_at_hold`, `cover_owns_stop`, `cover_extra_time`, `has_task`, `is_ai_unit`, `is_player_led`, `can_reposition`, `may_open_fire` and `corner_allowed` only inspect records, scripts, settings and engine state. The grenade record is read directly since its predicate updates it.
- `corner_enemies`, `is_enemy`, `squad_view_age`, `knowledge_from_raw`, `anchor_from_knowledge`, `position_evidence` and `get_fire_bearing` return lists, dates or computed points from existing knowledge. The generated private copies of `corner_asks`, `corner_threats` and `weapon_max_range` read the same inputs and write local arrays and two probe caches. Their remaining calls (`is_target_ignored` and `corner_age` included) are queries.
- `is_hard_occluded`, `hard_occlusion_hit`, `corner_find`, `corner_shut` and `corner_line_open` cast rays and fill local results. The step lane in `corner_at_edge` has both optional checks disabled. Calling `corner_offer` itself could purge reservations.

`[TC]` rows are JSON arrays. The saved [synthetic fixture](sample.txt) exercises every classification, including gates unreachable in these settings. The overlap check in `reconcile` applies to the early non-atomic observer. It requires two equivalent copies with only one matching landing and an unused first ID. See the [Sofia case](../../town_corners.md#checks-and-findings-beside-the-count). In a `second` row the fields after the tag are second, soldier, recent squad sight, recent incoming, moving, screen (−2 unused, −1 unknown, 0 clear, 1 blocked), hold event or zero, state, last refusal, edge split, turn ID, current gate. A `batch` has second, squad, actual elapsed time and member IDs. An `event` has serial, kind, soldier, mission time, position, point, search state, number of offered spots and whether a stay was already in a hold. `spots` rows carry up to eight positions per serial. The `done` fields are batch and event counts, lost decision scopes, unplaced rechecks, reopened edges, total and peak frame-handler milliseconds and the mission clock at fight start.

## Activity on open ground

[Results](../../town_corners.md#what-soldiers-in-the-open-were-doing). This follow-up leaves the earlier commands and saved records usable. The original `second` records can recover open stretches and their durations. They lack the perceived point, the exact command, the soldier's last comparison and the body state at the observation. The teamfight replay uses a separate cadence, groups several commands and throttles its shot messages. Use a separate directory for the following fights.

```sh
export BCOMBAT_ARMA_SESSION=town_count
D=docs/research/probes/town_corners
O=.hemttout/town-followup
python3 "$D/read.py" .hemttout/town/fights --activity
python3 "$D/run.py" fight --activity --town Sofia --slots 1 --out "$O/activity"
python3 "$D/run.py" fight --activity --town Neochori --town Kavala --slots 1 --out "$O/activity"
python3 "$D/run.py" fight --activity --slots 3 4 6 --out "$O/activity"
python3 "$D/run.py" nearby --fights "$O/activity" --out "$O/loaded"
python3 "$D/read.py" "$O/activity" --activity --nearby "$O/loaded"
python3 "$D/test_read.py"
```

Slots 1 and 4 attack with west, 3 and 6 with east. Keep the scene, settings, action trace and sample clock as before. `--activity` appends [activity.sqf](activity.sqf) in the temporary mission. The checks in [read.py](read.py) require exactly one joined activity record per moving or still-open second, using the original row definition. [activity.py](activity.py) computes the splits. With the old logs it reports durations alone.

### What the activity row says

After the tag, the fields are second, roster number, attacker, current leader, active waypoint kind, number moving and number alive on foot in the original squad, stance, shot within 5 s, bCombat suppression, running task name, current command, engine attack, formation movement, cover destination active, direct hop active, planning mode, last decision, and screen results.

- A squad on a waypoint is moving when at least a quarter of those alive on foot are moving at the tick. This counts actual movement, including steps in combat. The rest count as halted. The mod's own halt predicate updates a clock on every call and is deliberately left alone. Leadership is the engine's current designation. A dead leader awaiting replacement leaves followers only.
- Use the benchmark's unthrottled `FiredMan` timestamp in `BTF_uStats`, including other weapons. Suppression is the raw mod level, zero when unset. The first positive band ends at 25, a threshold in [Halt](../../../../addons/main/lib/halt.sqf). Tasks use `task_get_name`, dropping the common prefix in the reader.
- Give a live bCombat cover destination priority even if ATTACK is visible. Distinguish a direct hop from other cover travel. Then take native attack commands, the mod's formation test, then MOVE with leader planning and an active waypoint. The residual includes movement with no such evidence. The age and five-second hold tests use mission time throughout. These categories describe ownership evidence at that moment. A step may be coasting or evading. Separately, look forward to any start of a hold for that same soldier within five mission seconds. Without a start, a short remaining observation window is censored.
- The extra bCombat calls are read-only. `group_get_waypoint`, `in_engine_attack`, `in_formation`, `task_get_name`, `cover_moving` and `hop_active` inspect engine state or existing records. `cover_body_height` maps a stance to a number. The ray helper is the same as in the original observer. Native Hit and Killed handlers record only roster number, mission time and kind, then are removed after the fight.

### Last decision and duration

Read `bcombat_cover_decision` as written by [cover_exit](../../../../addons/main/lib/suppression.sqf) and [cover_decision_note](../../../../addons/main/lib/utility.sqf). Dedicated-server diagnostics are already on. Store age, trigger, winner, search status or early-exit reason, return, admission, applied choice, whether scored and whether a cover option survived. A `ready` search with no such option counts as no spot. A comparison can choose stay despite a throttled search. A cache hit or running move returns before comparison. A rejected dispatch can still have won the comparison. Distinguish the applied alternative on a smoke fallback where the record gives it.

The contact window starts just after the most recent sample out of contact, or at fight start. A note can therefore enter up to one sample early. A newer recorded voluntary cover OPEN (Halt, contact or position) takes precedence because the ordinary note does not cover every path. Use a 0.01 s tie allowance for the rounded action time. A request overwritten before the tick, reasons omitted by early exits and voluntary comparisons without an action or note cannot be recovered. “None” means no surviving evidence in this window.

A stretch is a maximal sequence of consecutive still-open samples of one soldier. Report median and inclusive upper quartile in ticks. A stretch of exactly ten or thirty contributes nothing to the corresponding *over* threshold. For the interval from the last sample to the next one, give precedence to death, Hit, then a hold start. Use log order to tell whether events in the same frame came before or after the sample. Ignore event times beyond the 150 s window. Otherwise use fight end, missing roster, a sampled hold, lost contact, newly screened or the next movement category. An injury followed by another still-open sample does not break the stretch. Endings describe the next transition. Its cause may differ. Count both stretches and the seconds in them.

### Screens and alternative places

Reuse the exact ASL point that gave the original result. Extend the 0.60 m ray successively to 4, 5, 10 and 20 m along that bearing, stopping at the perceived point. The first hit is a forward screen. For the fairness check also cast at the mod's body heights of 0.35 m prone, 1.00 m crouched and 1.45 m standing, first to 2 m and then to 4 m. Report terrain, map wall or fence and other solid objects separately. A prone-only hit at 2 m is evidence that a low surface escaped the earlier ray. At 4 m the extra distance can account for the hit too. Missing points stay unknown.

For a screened place in **any direction**, take a reproducible one-in-twelve sample of still-open seconds. Use the first eight SHA-256 bytes of the town, slot, second and roster key modulo twelve. This samples seconds, so long stretches carry proportionately more weight. [nearby.sqf](nearby.sqf) checks a one-metre square lattice in increasing horizontal distance up to 20 m on fresh Altis ground. Require a dry spot, a hard screen within 2 m on the same low ray to the stored point, room vertically from 0.10 to 1.35 m and clear 0.60 m crossbars at 0.80 m. Skip the origin. The reader checks the sampled inputs against a fingerprint in every reply. This is a geometric estimate with no route, order or ownership test. It may miss narrow places, steps and upper floors, count inaccessible interiors, or disagree with damage during the fight.

Before a grid search, query terrain objects within 50 m and read their FireGeometry boxes. Repeat the original forward ray at 2, 5, 10 and 20 m from the logged ASL feet. Compare its first hit band with the one observed in combat. Exclude disagreements from the distance bins but include them in the denominator. An empty map without that preparation missed many screens. The calibration is part of the measurement.

Each `near` reply gives slot, second, soldier, fingerprint, nearest distance passing the room check, nearest before checking room, nearest using the alternative `bcombat_fnc_cover_pos_clear` and the repeated forward band. The alternative is a read-only pair of GEOM rays across the spot, 0.45 m to each side at 0.60 m height. It checks a different shape. Both distances are horizontal, from his recorded feet to the alternative feet, and 99 means no such place through 20 m. The sampled fraction without a point can differ from that in the whole row.

The additional comparison after five ticks starts with the sixth consecutive open tick. Only the current tick must have no bCombat task, no shot in the last five seconds and suppression at most 25. It uses past and present observations only. The check is exploratory and does not ask whether a soldier may leave his orders, what he is aiming at or whether the trip is worth making.

## How the three voluntary ways to cover fare

The four arms use the twelve activity slots above. A is the saved activity panel. Each of B, C and D starts twelve new servers. Reuse A only for the same mod digest, sites and directions. Pairing matches the fixture, with no control of the engine's random choices.

```sh
export BCOMBAT_ARMA_SESSION=town_count
D=docs/research/probes/town_corners
O=.hemttout/town-followup
python3 "$D/run.py" fight --arm B --slots 1 3 4 6 --out "$O/arms/B"
python3 "$D/run.py" fight --arm C --slots 1 3 4 6 --out "$O/arms/C"
python3 "$D/run.py" fight --arm D --slots 1 3 4 6 --out "$O/arms/D"
python3 "$D/arms.py" "$O/activity" "$O/arms"
python3 "$D/test_read.py"
```

`--arm` includes the activity observer. The additional mission overrides run after CBA settings have settled. `arms.py` checks the readbacks on both sides of the fight.

| Setting | A | B | C | D |
| --- | --- | --- | --- | --- |
| `bcombat_allow_contact_cover` | false | true | false | true |
| `bcombat_halt_radius` in metres, follower and leader | 8, 6 | 8, 6 | 20, 20 | 20, 20 |
| `bcombat_halt_max_travel` in metres | 10 | 10 | 20 | 20 |

The two Halt values are script constants in `halt.sqf`, overridden only in the temporary mission. The Contact switch is a CBA setting. The unchanged `bcombat_cover_radius` is 40 m for objects and 25 m for buildings. Shortening it to 20 m would also affect the reactive and positioning searches. The fixture sets detail and danger distances to −1. Halt Cover, Initiative in Lulls and cover for all units remain on. B through D enable debug levels 4 and 30 alongside 0 for trace evidence.

- Halt requires a free soldier within the leash. The area is centred on the leader himself, a follower's slot or the follower himself under an engine attack. The centre search for objects and buildings extends to the smaller of travel cap and slot distance plus leash, then adds 5 m and respects the global limits. The chosen destination still has to fit the leash and travel limits.
- Contact uses the same leash and cap. Its centre search uses the travel cap plus 5 m. The soldier must be a formation follower with a moving leader. His own distance from the slot has no separate gate. His destination must protect his current pose and offer a firing lane. A stale or imprecise perceived fix fails earlier.
- Free positioning keeps its own area based on the global radii, here 40 m. It needs a settled halt without an active waypoint, an empty command, usable sight evidence and no working view. The free path runs before the ordinary lull delay. All three retain the 3 m minimum travel and 15 m minimum threat distance. A transfer from an existing hold belongs outside the still-open population.

### What was measured

`funnel.sqf` gives three independent first failures for every still-open second. Start at `maintenance.sqf` and the shared `initiative_try` in `voluntary.sqf`. Apply the setting first. Use the soldier's attack target or nearest known enemy, its own knowledge date and a valid defensive anchor. A squad sight that counts the second need not satisfy that test. Then follow `halt_try`, `contact_valid` and `contact_bounds`, or `initiative_busy` through `voluntary_free` and `position_free`. Independent halted and attack flags include men already stopped by an earlier guard. “Not halted” reads the mod's actual group clock, including the 3 s settle, leader readiness, movement claims, speed and waypoint changes. It can include a clock the mod has yet to start.

The first B fight in Sofia combined the undated, ignored, unknown and over-age failures into one row and grouped MOVE with other busy commands. Later logs split those. In D the private Contact pool also reports how far rejected spots got, checking the number of finalists before and after the pose and travel filters. Pool these finer reasons to compare against B.

The sample asks what would be eligible at this tick. Maintenance runs on its own cadence. The observer does not roll for a grenade, simulate a just-completed hand-back, refresh sight memory, start the halt clock or predict the utility winner. It uses existing sight evidence and a midpoint disposition if none exists yet. Search the live map only at the end of each surviving branch. A candidate means it could enter the comparison. A failed geometry check says nothing about all possible spots on the map.

The additional mod queries read state or build local values. In particular the knowledge, visibility and permission predicates, `cover_held`, slot evaluators, lane, path and stance probes consume snapshots or write caller-owned arrays. The negative detail distance avoids the cached distance query. The observer reads the grenade clock and task, scout, hop and movement claims directly. It never calls the committing routines. `run.py` extracts pinned copies of the group halt calculation, blacklist filter, collection, destination search, Contact situation, pool and choice, and positioning scan. It removes group writes, replaces the owner check already made by the observer, reads disposition without drawing it, isolates scan counters and suppresses duplicate search logging. Searches supply private reservations. No live function is wrapped or replaced.

### Real attempts and journeys

Count a try when `voluntary_commit` charges a new work deadline, including a search with no option. The observer reads all three deadlines once per living soldier per second and once more at the end. Subtract 12 s for Halt, 5 s for Contact or 4 s minus disposition for free positioning. Only a new value counts. Attribute it to the last tick before the decision if that tick was still open. The shortest retry exceeds the sampling interval. Death, a cleared clock, immediate reclassification or a same-frame timestamp can still lose or misassign an attempt. This cannot count a function entry that returned before charging work.

The shared comparison count includes all level 30 position decisions following a still-open sample, including those without a charged search. A comparison can run for a holder or a reaction between ticks. It gives context for the work clocks. Match the comparison and Halt diagnostic by soldier label and mission time within 3 ms. A failed Halt search reports whether the soldier already had cover. A returned spot that did not enter the comparison failed the travel or destination check. For Contact and free positioning the comparison only establishes whether an option survived. The sampled gate counts give the finer split. Missing or ambiguous comparisons remain unmatched. The saved A logs lack both clocks and traces. They support actual journeys and a subset of order and task checks.

For all arms join an action OPEN to its roster number. Use the matching issued decision date when available because OPEN rounds to hundredths. When a clock and sample have the same mission date, use the prior tick. A free positioning trip takes Halt's trigger in `voluntary_commit`. Recover it by the word `position` in the matching requested cover intent within 30 ms of OPEN, adding `BTF_t0` to the relative owner event time. When the owner event is missing, require a unique new work clock and issued comparison for the same soldier within 10 ms of OPEN. Reject disagreement. An explicit `position` trigger is a held transfer. Report an issued leg, physical progress of 0.5 m towards the destination and arrival separately. Join a holding CLOSE to the same soldier's observed hold start within 100 ms to count its sampled contact, corner and turn time. Require an unambiguous match. In the new arms the reader also checks the number of decisions issued by mechanism against action OPENs. A Halt closed as “no reason given” can still have led to a hold. Count that hold separately only when its recorded start matches the same soldier within 10 ms, a subsequent sample names that hold and no holding CLOSE explains it. Preserve the recorded result.

The four main shares partition contact seconds. Offered means unseated, seated means waiting, and turn includes the subset with fire. Action counts include unsampled turns. Attackers alive and total dead come from the 48 final unit summaries. Gain and sustained stops are the benchmark's attacker figures `aFwdM` and `aSustStp`. The latter counts samples from 4 s into a stop below 0.3 m/s. For each arm the reader compares slots 1 with 4 and 3 with 6 in each town. It also prints changes from A by exact slot. Pooled time shares weight by seconds, paired changes weight by fight.

## Both dev switches in the towns

Use the working build described in the [results](../../town_corners.md#both-dev-switches-in-the-towns),
an empty output directory and the shared queue. From the repository root, with the queue session and a
plain-language label already set, run

```sh
D=docs/research/probes/town_corners
O=.hemttout/town-both
python3 "$D/test_read.py"
python3 "$D/run.py" fight --body-panel --slots 1 3 4 6 --out "$O"
python3 "$D/body.py" "$O"
```

The three arms are interleaved by slot and town. Each arm has two fights each way at Sofia, Neochori
and Kavala. `none` has both dev switches off, `body` enables Body alone and `all` enables both.
The squad date and personal halt are both available with Cover. The switches, five seconds and ordinary
radii are read back at both ends. Use an unchanged source tree during a run. The private queries for
this panel are extracted from the same working sources. The reader requires twelve matched slots
and one addon digest. The older modes still use their original queries.

### Holds, turns and looks

Keep the contact clock and work deadlines above. On this panel use the charge itself instead of
repeating the three eligibility checks each second. End comparisons at the action END. A decision
while the benchmark writes final summaries can change a clock after END. A soldier who stays and
begins a hold where he stands has no travel action. For such an extra start require his `stay`
in a ready or dominated search within 101 ms before the observation and a matching owner
`holding` event within 10 ms of the decision. The latter uses the benchmark clock plus `BTF_t0`.
In the last second the owner log may already have been drained. Accept the explicit
“holding here” decision at the same time with a unique matching soldier name instead.
Do not count it as a Halt arrival.

Link the seat and turn OPENs to the live hold by identity. Count direct offers and lanes separately
from their won entries. Count an arrived seat once, and every turn opened, including attempts that
did not get out. A first-round leg credits that turn with fire. At the out leg a watching corner
enters `look`. Its `sees` leg marks a change to fire, which can happen on a sighting or a shot.
The kind has already changed to fight on a sighting. Count the union of a conversion and a round
on that turn only once. Thus a look is a subset of turns and a look with fire is a subset of both.

For active time use exactly `seat`, `hold`, `out`, `look`, `fire`, `back` and `fix`.
The wider earlier count of time with an offer also includes `watch`, `wait` and `away`.
Use the current kind for lane seconds, so a lane turned into a fight then counts as a direct
corner. The retained reason is logged independently of the permission check. Read the
level 30 comparison and personal dispatch as in the Halt study to attribute each move to
ordinary Halt, the squad date alone, personal halt alone or both. Follow only the resulting hold.
A later trip starts a separate record. For the delivery check join the
search to its actual landing using the same charge, then count each landed hold with
at least one active contact sample and each with at least one turn.

### What the search could have chosen

[The extra observer](panel.sqf) has three sources. They are kept separate in the log.

- `halt` reads the real decision's from, point and chosen cover inside the synchronous OPEN
  event, before the caller reserves it. This recovers the original spot, even if the approach
  is subsequently aimed at an edge. The other finalists are private reconstructions. Repeat
  collection and scoring with that snapshot and compare the first choice with the recorded one.
  A free positioning trip that borrows the Halt trigger has a different winner.
- `replay` is for a new charge with no such OPEN. A fruitless or losing search emits no event
  with its inputs. On the first frame with a changed deadline, read his own attack target or
  nearest known enemy, reconstruct his anchor and use his own sampled sight when the ordinary
  comparison would. A squad date supplies only an age. Match the charge to the live comparison
  within 3 ms and check whether it really offered Halt. This checks offer presence, not the
  identity of an unlogged point. Exclude disagreements and report their number. A missing focus stays a gap.
- `fire` takes the full scored pool, winner and anchor from the same synchronous comparison
  as the old stay observer. Match it to a scored movement OPEN. Report incoming fire and hits.
  An empty point gives no test. A choice includes moves that can still fail admission.

Take existing finalists, including their actual limits on scoring path and engagement. These already
pass the search area. Apply the Halt trip checks of 3 to 10 m, the type radius and permission at the
destination to each Halt finalist. The original search takes its best score before these last
checks. If it failed them, keep its eligible runners-up but record no pick. Under fire the search
has its own bounds. Sort descending, break ties by enumeration order, keep distinct positions
and test the first six. Record counts before the cap. Run at most one such set of recognition
tests per frame. Delay is in frames since capture. People, reservations and even geometry can
change while a job waits.

Use the 0.3 m holder sweep with 2.2 m reach, using the candidate as the held place. A direct
corner must pass the cheap line check and the offer. The reader also gives offers before the
cheap check. No edge can include a failed second search at the chosen distance from the wall.
No line past the edge means an end with room to hide but no trial position with open kneeling
eye and muzzle lines. A failed cheap check alone establishes neither. With Body, try lanes
only after direct failure. Count a raw lane if the lane finder returns a direction. To count
as usable it must itself pass the offer, its anchor must hide him from the original point
(the lane check called “not covered”) and a squadmate must not be watching the same lane.
The reader calls raw directions and usable lanes after a bare offer refusal `directions`
and `fallback`. With the cheap test applied as well, they are `raw` and `lane`.
The sensitivity row `line` also requires a failed cheap line or an explicit no-line refusal.
This is geometry against a single point. It neither requires a matching recent sight in memory
nor guarantees that the live routine would ask about it.

The copied reservation filter omits its group write. Private collection suppresses duplicate
debug messages. Scoring changes only private options and metadata. The private offer uses that
filter for occupancy and a hypothetical held place. The remaining knowledge, movement,
corner geometry and lane tests read state or write local results. No mod function is replaced,
no order or sighting is given, and the extra observer keeps its clocks and lists to itself.
The live frame handler times the extra work, including captures, separately from the original
census. These timings can include time lost to scheduling.

For each set describe the chosen place, another only, or none of the places tested. A search
with no pick can only contribute to the latter two. For alternatives to a real choice give
both the shortest horizontal distance between destinations and the shortest new trip minus
the chosen trip. These can use different alternatives. The latter can be negative. Use
inclusive quartiles. These distances say nothing about an actual route.

## Pricing a place beside an end

[Build and results](../../../plans/corner_places.md#results-and-handoff).
Run from the study build with a fresh output directory, the shared queue session
and a plain-language label set. Use the same addon and test mission for the
whole panel.

```sh
D=docs/research/probes/town_corners
O=.hemttout/places/towns
python3 "$D/run.py" fight --places --slots 1 3 4 6 --out "$O"
python3 "$D/places.py" "$O"
python3 -m unittest discover -s "$D" -p 'test_*.py'
```

The 48 fights interleave base, halt, fire and all within each town and
slot. Both dev switches stay on. Halt enables the extra end places and
the two looks at a halt. Fire enables one look under fire. All enables
both. Base disables all three parts. Aimed runs stay off. The reader
checks the switches before and after each fight, the two admissions to
Halt, the budgets, the fixture and a single addon digest. The logs digest
is over the files in the above arm order and file name order within each.

[The observer](places.sqf) runs only in this temporary mission. It times
the real calls and makes no extra solver or recognition calls. For the
duration of the fight it saves the original functions, forwards each
call once and returns the original result. The original bodies still
run on the original schedule. It logs no input to the mod. The timing
wrappers and log traffic themselves cost time.

- A Halt solve times the destination request including collection and
  the close-cover veto. A reactive search times the common comparison
  including competing responses when a pool was actually requested.
  The reactive intent `fight` can get a corner bonus. Hits, close passes,
  heavy suppression and unplaced fire normally give `evade`. Contact
  Cover is off. The column for a single look measures a complete
  `corner_place` call including guards and any lane work. Use the
  nearest-rank 95th percentile. A short call can measure zero at the
  resolution of the clock.
- A solver winner need not go forward. On movement OPEN read the
  actual voluntary winner while it is in scope, separating a free
  positioning trip from Halt. For reactive moves read the winning option
  from the action comparison. Count an end only for the additional
  finalist. The original best can already be beside an end. Count a
  start on 0.5 m of progress. Integrate horizontal movement once a
  frame from the first order through CLOSE, including detours and
  unsuccessful attempts. Report metres per ordered trip.
- The first call to consider a corner identifies a new hold by its
  actual array, including a hold begun where he stands. Link its
  current movement action before the owner closes it. A stay can
  have none. A new hold, release, death or end of recording stops
  exposure. Loss of the hold is observed on the next frame at latest.
  Measure all these seconds, including time out of contact. Read
  routine state changes directly. Count an offer on entering watch,
  a seat on an arrived seat action, a turn on its OPEN and a look
  on entering look. A look is a subset of turns. A first-round leg
  credits a turn with fire. Count a hold only once per stage.
  Active time includes seat, hold, out, look, fire, back and fix.
- A Hit over 0.01 is read on entry to the event handler, before
  retaliation can replace the current action. Include lethal events
  while the corresponding hold or ordered movement is still present.
  A hit can already have lost that link. Hits count events, including
  repeated injury, without attributing them to a particular enemy.
  Under-fire holds include incoming rounds, hits and reconsiderations.
  Split off stays in place to show the subset reached by travel.

For a pooled rate, leave the same town and slot out of both arms in
turn. The standard error of the change is the sample standard deviation
of the twelve estimates times 11 divided by the square root of 12.
Multiply by 2.201 for the interval half-width. For the hold-hit harm
test subtract 1.5 times the base rate instead of the base rate at
each step. An interval spanning zero leaves the specified harm unresolved.
The ordinary fight measures and counts per fight use the earlier
twelve-pair calculation.

## Refused ends and the outside of enterable houses

[Count and interpretation](../../town_corners.md#refused-ends-and-the-outside-of-enterable-houses).
Use the unmerged build at `7ae17654` with this probe and an empty output
directory. Keep the earlier four-arm logs separate. From the repository
root, with a queue session and a plain-language label already set, run

```sh
D=docs/research/probes/town_corners
O=.hemttout/end-study
python3 "$D/run.py" fight --houses all --slots 1 3 --out "$O"
python3 "$D/run.py" fight --houses base --slots 1 3 4 6 --out "$O"
python3 "$D/houses.py" .hemttout/places/towns "$O"
python3 -m unittest discover -s "$D" -p 'test*.py'
```

`houses.py` reads the saved 48 fights, six live refusal fights and
twelve house fights. It checks settings, layout, slots, addon identity,
look budgets, results per house and completed search identities. Each
arm's digest uses file-name order. The first Sofia slot of each new arm
was a pilot. It has the primary measurements. Subsequent slots also
have the `supplement` mark, the rechecked bracket at lean distance and
the answers for house samples dropped in cheap selection. A fresh run
includes these extra fields in every fight.

**Live observation.** As in the place panel, temporary mission wrappers
call each original once and pass its result back unchanged. Keep references
to the collector inputs, pool and selected tuple. During pricing capture
the actual first `corner_find` list, before any lane calls, and the
challenger and its gap to the leader. Identify a winner by tuple identity.
The observed reply wins over any reason. When blank, report the first
side in the returned order, resolving the silent reach, bounds and
occupancy checks in the order used by `corner_place`. A refusal before
any sweep is grouped as permission unless the place itself failed.
No extra call to the live pricing, detail cache, reservation maintenance
or frame charge. No order, reveal or write to the soldier or the group.

**Extra geometry.** At most one search a frame, in order. Run it as soon
as the solver returns if that frame is free. The base, anchor, area,
radii, movement context and any collected reservations come from that
search. Positions of other men, current permissions and buildings can
change while queued. The old six-place question uses the private offer
and cheap line check from the preceding panel. Rank the same options by
score less the actual corner term, retaining enumeration order for ties.
Deduplicate positions before taking six. This removes the credit, leaving
the live path and stance budgets intact.

For the house count, the runner extracts `corner_place` without the
shared frame guard and charge. Retain all other checks, including the
read-only occupancy snapshot. Check existing legal finalists to first
success. Within the outdoor object radius take every living House with
a first building position as defined by the collector. Ask
`cover_eval_outdoor` directly as a hard source, with ends enabled,
on private arguments. This only returns candidate data. Keep hard
results within the travel and order limits. A separate copy of the
point generator exposes the samples before the cheap score. Count the
first failure in order of ground, area, travel, orders, reservation,
occupancy, clearance and protection. Reuse each returned answer in the
supplementary count. Never send a man to any of the extra places.

## Outside house walls

[Plan and paired results](../../../plans/house_walls.md). This comparison
uses the ordinary single-result solver, independently of the earlier
work on ends. It needs this working build. Both sides of each pair
load the same addon. With a queue session and label set, start in the
repository root and use a fresh output directory.

```sh
D=docs/research/probes/town_corners
O=.hemttout/walls/towns
python3 "$D/run.py" fight --walls regular --slots 1 3 4 6 --out "$O"
python3 "$D/run.py" fight --walls dev --slots 1 3 4 6 --out "$O"
python3 "$D/walls.py" "$O"
python3 "$D/walls.py" "$O" --dev
python3 "$D/test_walls.py"
```

The first pair leaves both dev switches off. The second enables both.
Within each pair only `bcombat_cover_house_walls` varies. The off and on
folders hold one file per site and slot. For each comparison hash off
then on, sorted by file name within each. The reader checks the scene,
settings, build digest, contact batches, action links and hold records.

The mission samples the original contact clock at the same six squad
offsets each second, using the same perceived point and close screen.
It times the real Halt destination request and the reactive comparison
when its search ran. The aggregate Halt cost includes the close-cover
veto. The empty-search rate excludes it. A reactive search that found a
place and lost to staying or pressing counts as finding a place.

Read the selected tuple synchronously on the movement action. An outdoor
place on an enterable house is a wall. A room keeps its indoor type.
A voluntary position change using a Halt order counts as positioning.
Record movements once, including a refusal before order. Distance is the
horizontal distance to the selected goal. Use ordered trips as exposure
to hits, moves that made 0.5 m of progress toward the goal for arrival
rates. Native orders include both leader and follower orders. Distinguish
trips using both methods by the first method used. An arrived action may
lack a hold. Time each hold by its identity from first consideration to
replacement, death, release or the end. Observe Hit events over 0.01
before the reaction, including lethal ones.

For started failures, follow horizontal speed below 0.5 m/s every frame.
A stop can begin up to two seconds after closure. Stop following on death,
a new movement order to cover, a hold, resumption after the grace period
or end of observation. Report stops longer than ten seconds and the
number of distinct soldiers within each fight. A closure reason explains
the end of the task, not necessarily the soldier's subsequent behaviour.

For wall trips, check straight clearance at knee and chest at choice and
the roof over the soldier on arrival. In the dev sample also check the
roof at the original destination on closure, the same house overhead
every 0.2 s during travel and at closure, height above terrain and the
last chord to the destination. Roof is a geometry test including eaves.
Ordinary action records supply the check of protection on arrival.

### Following the way to cover

[Diagnosis, repair and comparison](../../../plans/wall_route.md).
Use the original four wall directories for the first count. The two
additional modes both use the working tree. Set the local queue session
and a label before the fights. Use an empty destination for new logs.

```sh
D=docs/research/probes/town_corners
O=.hemttout/route/towns
mkdir -p "$O"
python3 "$D/routes.py" .hemttout/walls/towns regular-on regular-off dev-on dev-off --failures .hemttout/route/saved.csv
python3 "$D/run.py" fight --routes observe --slots 1 3 --out "$O"
python3 "$D/routes.py" "$O" observe --failures .hemttout/route/observe.csv
python3 "$D/run.py" fight --routes compare --slots 1 3 4 6 --out "$O"
python3 "$D/routes.py" "$O" compare
python3 "$D/test_routes.py"
```

In old logs only exterior wall trips have a measured approach. The
other approaches are unknown. The extra observation uses ordinary
settings and measures the knee and chest rays for every trip.
`route_probe.py` instruments the current bend filters in memory, leaving
the evaluation order and full-check budget intact. On a brake, replay
only the collision part of the last sweep. No observer orders movement.
A request whose points never came can still go through the probe with
an empty answer. A bend search there means it probed a straight trip
again. A first geometric answer can be a clear immediate lane. Record
response time when the answer is first observed in mission time.

The optional failure export gives one row per unsuccessful started
trip, identified within each town, slot and arm by action id. Empty
fields mean no observation. Way length and delay describe the first
usable reply, the route label summarises all replies. The direction
sample comes from outdoor deadline expiry where available, otherwise
closure. Still, attack, pending and planning times are seconds, the
last three overlapping subsets of still time. Planning means within
a second of a native path event. A reflected path on the other side
of the straight line is a deliberately narrow test for a screened way.

The paired comparison turns both dev switches on. Only
`bcombat_route_bypass` differs. Both arms inspect up to six legs of the
original shortened way. Count a repair once for each nonempty return,
a hop only if it started with that exact request's points, and a trip
only once even if the controller tried again. From the first order,
sample horizontal speed and screening at 1.2 m against the original
perceived point at intervals of about 0.1 s. Count exposure for all
sampled starts, including those that fail. The separate arrival clock
runs from 0.5 m of progress to an arrival. The original wall observer
supplies hits per ordered trip and distinct men with long stops.

### A hop end inside a rectangle

[Evidence, decision and results](../../../plans/hop_ends.md). The
observation was made on the original route build with both dev
switches and the checked detour on. The paired fights keep those
settings and change only `bcombat_hop_house_ends`. Use an empty
output directory and set the queue session and label.

```sh
D=docs/research/probes/town_corners
O=.hemttout/ends/towns
python3 "$D/run.py" fight --ends inspect --slots 1 3 4 6 --out "$O"
python3 "$D/ends.py" "$O" --objects .hemttout/ends/objects.csv
python3 "$D/run.py" fight --ends compare --slots 1 3 4 6 --out "$O"
python3 "$D/ends.py" "$O" --compare
python3 "$D/run.py" crossings --fights "$O" --out .hemttout/ends/recast
python3 "$D/test_ends.py"
```

The inspection wraps the real probe and watch. Record the outermost
probe once even if it internally tries another gait. Each refusal or
live block has a sequence number within that mission. Recollect the
objects near the endpoints. The optional export has one row per
overlap, including refusals for reasons unrelated to the box. Classify
unclassed map objects by mesh. In the export, `size` is the Geometry
box in model axes and `depth` the nearest widened side in metres.
`fits` is crouched then upright against the ordinary GEOM capsule
without the box veto. `cross` counts short hits along and across at
four heights in both directions, in GEOM, FIRE and VIEW order.
`near` gives the closest radial return from the same object in each
layer, with 99 for no return within 3.5 m. A roof or raised floor
can rule out a place which has shoulder room.

For the pair, the earlier route clock supplies travel time and exposure.
Read the cover deadline in the native outdoor loop. The closing speed
after hand-back is not a substitute for a missing sample. Rooms get
their own arrival count. The long-stop clock is the one in the house
wall comparison. At each successful dry probe, replay that request
with the new exception returning false and the extra carried-stride
veto removed. This is a local call to the dry probe, without changing
the settings. Match the plan by
identity on actual launch. A refusal then means the same request,
with the same route points if any, could not launch on the rectangle
rule. Changing the rule can itself change planning, so this count
cannot cover every indirect effect.

Follow each running hop to its final release, including braking.
Test every observed displacement over 1 mm for centre crossings in
both directions in GEOM, FIRE and VIEW at 0.30, 0.8, 1.3 and 1.7 m.
Exclude soldier bodies. A separate weapon object can still return a
hit in FIRE. Also check traversal of the middle
plane of a thin footprint within its length at body height. Record
one hit per object, layer and hop with the sample index, mesh and
chord. A sight ray alone can touch non-solid leaves. Inspect every
flag before calling it a passage. Cost is wall time inside the live
helper, including quick refusals. Count calls spanning frames separately
because those durations include suspension.


`crossings` runs without combat. Use the same two arms in the source
directory. Preload both Geometry and FireGeometry for terrain objects
near each logged chord. The replay lists local coordinates against
nearby matching boxes and recasts the chord in both directions at
five heights. A single mesh can occur more than once nearby. The live
trace is primary. Its world coordinates are rounded, while the final
comparison also logs the less rounded model coordinates. Off-map
weapon objects cannot be replayed.

In the saved work the first comparison in `.hemttout/ends/towns`
failed on a fence. The safety correction has its own full pair in
`.hemttout/ends/final`. Analyse those directories separately. The
probe's local action reader leaves out only hold reviews and samples
in the half second after the end of the observation. The generic
reader rejects those lines. No cover movement or hit is removed.

One surface-arm arrival also closed again at the end of observation.
The local reader keeps a witnessed arrival only if the independent
hold exists, the duplicate has identical body fields, the two closes
and end are within the flush interval and the surplus in the end
count agrees. This does not edit any log. See the handoff in the
plan for the individual records. The final velocity guard is timed
separately and can include a nested house check.

### Driven strides with both dev switches off

[Count and individual cases](../../../plans/hop_ends.md#driven-strides-in-released-behaviour).
Set the queue session and a descriptive label. From the repository
root, use an empty directory for each run. Only the first command
starts fights. The last command can omit `--earlier` if the two
older pairs are unavailable, and `--recast` to read just the live
observations.

```sh
D=docs/research/probes/town_corners
O=.hemttout/stride
python3 "$D/run.py" fight --ends released --slots 1 3 4 6 --out "$O/towns"
python3 "$D/run.py" crossings --fights "$O/towns" --out "$O/local"
python3 "$D/strides.py" "$O/towns" --recast "$O/local/crossings-0.rpt" --earlier .hemttout/ends
```

`route_probe.py` builds mission copies of the current hop probe,
start and watch. Each calls the existing stride check at its disabled
gate and logs the answer privately. The original branch still decides.
Match the dry plan by identity at launch. Exclude probes that never
launched. A veto at more than one gate costs one hop at the first
gate. The first stop request gives the brake frame, even if the final
result later changes. A stop on the veto frame leaves no earlier
braking time. Unfinished hops contribute only their observed movement.

`released.sqf` uses the centre detector from `passages.sqf`. At a
contact save the current and previous movement sample. At a brake
save the velocity before the stop animation. Angles are unsigned in
the horizontal plane. The fixed leg runs from the preceding vertex
(or the launch position) to the active vertex. The direction to that
vertex from the moving soldier is also logged. An angle of −1 means
speed below 0.01 m/s.

On the empty map the released run matches a terrain object by mesh
and both local endpoints to 0.10 m. Recover the chord from those
local positions. The earlier pairs keep their original world-coordinate
replay. The five lists per layer give distances from the first point
to hits in either direction at 0.30, 0.50, 0.80, 1.30 and 1.70 m.
The static replay checks the surfaces. Only the live replay has the
soldier's velocity, actual timing and cached obstacles.

### Replay of a carried turn

[Question and result](../../../plans/hop_ends.md#replaying-a-carried-turn).
Use the existing released and final box directories. These commands
start one empty Altis map and one VR mission without combat. They
start no town fight.

```sh
D=docs/research/probes/town_corners
R=.hemttout/stride/towns
B=.hemttout/ends/final
O=.hemttout/turn
python3 "$D/run.py" turns --fights "$R" --box "$B" --out "$O/stops"
python3 "$D/run.py" turn-vr --out "$O/vr-fence"
python3 "$D/turns.py" --fights "$R" --box "$B" --recast "$O/stops/turns-0.rpt" --steps "$O/vr-fence/turn-vr-0.rpt"
python3 "$D/test_turns.py"
```

The map replay matches the actual object by mesh and both local
endpoints. Each fit gives horizontal error at observed length,
a GEOM return at that length and error at brake speed times 0.2 s.
Read in order of incoming velocity, halfway to facing and one capped
turn. The earlier check, where available, gives the assumed next
turn in degrees, second leg length, GEOM hit and 0.25 m box hit.
Its origin is reconstructed. The first-veto filters in the reader
use only the first old warning. They cannot count new warnings.

For a future authorised baseline, adding `--steps` to `fight --ends
released` or `fight --ends box` keeps the old decisions and logs
all positions, probe and launch poses, running checks, current aim
and path. The latter arm enables both dev features and keeps the
original boxes. Use a fresh directory. `turns.py --steps` accepts one
or more log files and checks completeness against the independent
passage totals. The five position fields are the two 100 m cell
indices, east and north within the cell and height ASL. Cached
objects are recorded at launch. The trial runs at every watch in
the mission, so the answer includes any later movement of an object.
Reconstructing a moving object's later pose from the launch snapshot
alone is unsafe. Extra logging also costs time. Keep it out of a
performance comparison.

### Checking a heading before it is given

[Replay gate and matched fights](../../../plans/hop_ends.md#the-requested-facing-with-complete-traces).
Run the recorder on the previous build with the probe changes, using
the same settings for the controls throughout. On the new build,
`--ends record` selects the previous guards explicitly. All runs
use the local queue. Use fresh output directories.

```sh
D=docs/research/probes/town_corners
O=.hemttout/bend
python3 "$D/run.py" fight --ends record --steps --slots 1 3 --out "$O/record"
python3 "$D/run.py" sweep --fights "$O/record" --out "$O/width"
python3 "$D/requested.py" "$O/record" --sweep "$O/width/sweep-0.rpt"
python3 "$D/run.py" turns --fights .hemttout/stride/towns --box .hemttout/ends/final --out "$O/recast"
```

`request` is emitted only when steering would issue a facing
command, just before it. It records the pose, requested travel
bearing, current aim, the two live clearance answers and times when
the animation and run began. The answers project a 0.2 s movement
followed by the current stop length, once straight ahead and once
with a further turn towards the aim. The empty-map `sweep` mode
repeats both for calibration and tests the two limiting turns.
Match on arm, town, slot, hop and request index. Use the live
answer for straight ahead. `step` means at least one change of
position after the warning and through the real brake frame.
`same step` buys less time, `same frame` none.

The additional `REACH` line in the historical recast gives signed
yaw, then the result from the estimated brake position and from
one reconstructed step earlier. Each contains a stride hit and
three answers including the stop, in left, straight, right order.
The historical recast uses an upright stop of 0.85 m and actual
terrain objects. It cannot restore the missing earlier request.

The conditional comparison uses the new build throughout. Both
arms have both dev switches and house ends on. Only the stride
variable changes. The performance runs omit the detailed recorder.

```sh
python3 "$D/run.py" fight --ends stride --slots 1 3 4 6 --out "$O/pair"
python3 "$D/ends.py" "$O/pair" --stride
python3 "$D/run.py" crossings --fights "$O/pair" --out "$O/crossings"
```

In this pair the `stride` timing is the common velocity check at
probe and launch. The `velocity` timing measures the old running
check and `turn` measures the replacement before steering. These
include calls that immediately pass, and may include the house
test. Count each blocked brake at the first request, separately
from the result on release. Use the trip records for eventual arrival.
