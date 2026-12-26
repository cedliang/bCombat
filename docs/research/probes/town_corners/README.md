# Counting corners in Altis towns

[Findings](../../town_corners.md) · [Research guide](../../README.md) · [Benchmark](../../../../tools/test_harness/bcombat_test.VR/bench/bench_teamfight_altis.sqf)

## Reproduce the accepted sample

Run from the study checkout at `33f9f5e8` plus this probe. The runner mounts the git build of v1.30 and packs overrides into a temporary mission. It leaves the test registry, scene files and addon alone. Use an empty output directory. One slot is one fresh 150 s fight, in the shared queue through `run_tests.dispatch`. There is no retry or repeat loop. A survey and a replay each use separate servers without combat.

```sh
export BCOMBAT_ARMA_SESSION=codex_count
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
