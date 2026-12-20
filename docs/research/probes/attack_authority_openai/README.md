# Replaying the ATTACK investigation

[Decision and limits](../../attack_authority_openai.md) · [Harness](../../../../tools/AGENTS.md) · [Observer ancestry](../cover_departures/README.md)

## Read the archive

Extract the ZIP. Open `index.html` locally in a modern browser with DecompressionStream support. It contains all 84 field missions. The four shortcuts select moments called out in the report. Time in the log is event time. The map shows the last poll. A 3 m circle uses the first contiguous sampled STOP, which can differ slightly from the holding event used for the tables. Actor numbers are zero-based. The two command destinations can coincide. Both can be off screen. Use Whole fight to see the opponents. The auxiliary file links expect the original archive layout.

The archive root is also the source directory for offline analysis. Run from that directory with Python 3.10 or newer, without optimisation. The readers use assertions. No server, game, browser or network needed. Python 3.14 produced the originals. Compression and floating-point text can differ on other platforms.

```sh
sha256sum --check --quiet SHA256SUMS
P=docs/research/probes/attack_authority_openai
D=$(mktemp -d)
python3 -B "$P/replay.py" . "$D"
diff -ru tables "$D/tables"
cmp ledger.json "$D/ledger.json"
cmp noise.json "$D/noise.json"
cmp index.html "$D/index.html"
```

[replay.py](replay.py) uses the original set names. [check.py](check.py) verifies the plan, injected input and parameter hashes, product version, mounted identity in loaded arms, stock roster record, test verdict and completion. [controls.py](controls.py) reads the controlled experiments. [measure.py](measure.py) and [view.py](view.py) read the field. Each set has the exact injected files, a plan with source, mount, machine image, fixture and packed per-worker digests and one RPT per start. The first RPT line is the worker record. The ledger gives the original argument vector and input digest. No installed game, browser or production binary is distributed.

## Fresh missions

Use a separate checkout at the research delivery. The launcher rejects differences from `ceb886e9e97ce8be49ad704b229d7687ddd8e11e` in the addon, .hemtt, tools and shared bootstrap. Do not run an old study on this checkout. This work derives a new observer from its tracked dependencies. It does not run historical launchers or need historical logs.

Use the [testing skill](../../../../.agents/skills/bcombat-testing/SKILL.md), Linux, HEMTT 1.22.0, Docker and the seeded 2.22.154089 test volume. The harness runs with the game volume read-only and networking disabled for these probes. Each start gets its own VR mission and server. Begin with one worker. Increase concurrency only within host capacity. Changing parallelism changes scheduling. The same mission will not reproduce individual trajectories.

```sh
P=docs/research/probes/attack_authority_openai
T=tmp/attack_authority_openai
mkdir -p "$T"
hemtt check && hemtt build --no-bin
python3 tools/run_tests.py self-test
python3 -B "$P/launch.py" "$T" native 30 locks_RED_early
python3 -B "$P/launch.py" "$T" native 58 screen_RED_cross screen_YELLOW_cause --repeat 4
python3 -B "$P/launch.py" "$T" native 39 screen_RED_return --repeat 4
python3 -B "$P/launch.py" "$T" native 45 team_route team_free --repeat 4
python3 -B "$P/launch.py" "$T" detail 53 trip_base_hop trip_base_native trip_brake_hop trip_local_hop --repeat 4
python3 -B "$P/launch.py" "$T" detail 130 field_RED_route_sustain_base field_RED_route_sustain_strip
python3 tools/run_tests.py ab --base ceb886e --head ceb886e -k bench_attack --repeat 2 -j 6
python3 tools/run_tests.py --hc -j auto
```

For the full matrix use the case lists in `ledger.json`, including both repetitions of the baseline as separate arms. Replace the output path. Use `--frozen /absolute/path/to/extracted/set` on the launch command for exact historical mission overrides from this study. Only use trusted inputs. The final fixture also includes later experiments. This changes bytes even when the extra source does not execute. Preserve the original build pin. Reanalyse the new stock benchmark using `python3 tools/analyze_benchmarks.py .hemttout/test/ab/RUN` with the printed run ID.

For fresh data pass the resulting set directories, never the parent, to `check.py SET...`, then `controls.py OUT/tables CONTROL_SET...` or `measure.py OUT/tables FIELD_SET...`. Keep 130 s field runs separate from development pilots. The viewer's four shortcuts and replay script refer to archived IDs. Use the CSVs for new runs or update those links before regenerating the viewer.

## What the probes do

- [probe.sqf](probe.sqf) runs eight two-man lanes with a pinned leader and passive target. In the first series, the eight conditions are fixed across sites, so timing and site can confound small differences. Reveal at 1 s except natural. Early intervention runs at setup, late at 6 s. Unlock the selected follower's disabled features and re-enable the tested group switch at 16 s except in hidden-order cases. Kill at 22 s. `micro.csv` counts fire between the last samples before 6 and 16 s. `any` includes the preparation period. `attack` is during 6–16 s. The exploratory doSuppressiveFire lane can report a different focus under Suppress. Do not treat its focus as the original enemy. bCombat normally calls suppressFor.
- [team.sqf](team.sqf) rotates eight conditions across open sites 3 km apart. No scripted recognition or targeting. The 12 west riflemen are YELLOW except the RED control. Three opposing riflemen at 120 m, immobilised, damage and fleeing off. Small uses four west. One uses one east. Lead or members disables TARGET on that role. Stop orders W1 only. Record every ~0.35 s. `team.csv` reports first ATTACK per actor.
- [screen.sqf](screen.sqf) rotates four-man groups across eight sites. COMBAT, invulnerable actors, single harmless revealed target. The leader is pinned except in cause. At 12 s add a 20 m wide obstruction 23 m north of the origin, remove it at 36 s, kill at 46 s. `screen.csv` identifies an initially blocked eye line and a renewed line over 0.5 with positive sight time at most one second old from 14 to 36 s. Shots are counts, including blind fire. Cross applies lock or individual YELLOW to all before contact, off to the group, other interventions to W1 or the switch at 12 s. Cause includes separated, ordered and assigned variants. HOLD is the type of an approach waypoint, not a settled post. Buried has a previous STOP and no wall. Return uses the same geometry with W1 doFire at setup, new orders at 12 s, hand-back at 17 s in Back lanes and death at 23 s. Check `return_order.csv` and the actual alive flag.
- [trip.sqf](trip.sqf) rotates eight explicit bCombat task offers at 10 s against known opposition. Two-person west groups with a pinned, non-firing leader. Halts, initiative, script pursuit and smoke off. Slots 0/1 start RED, goals 18/8 m. Slots 2/3 switch from YELLOW to RED with doFire at 10.65 s, goals 20/8 m. Slots 4–7 switch at 19 s after a 7 m offer. Slots 5/7 have a low barrier and a return-fire request at 21 s. Slots 6/7 get a private Move at 27 s. Remove walls at 32 s, kill at 37 s, end at 53 s. `trip.csv` uses 0.2 s polls. Sight and screening are fractions of polls during 21–27 s. Shots count primary fire since the offer. `native` here means direct hops off on the pinned mod. `local` forces individual RED down to YELLOW while movement is claimed, restoring RED on release if the group is RED. It can conflict with the scripted stimulus itself.
- [field.sqf](field.sqf), [control.sqf](control.sqf) and [observe.py](observe.py) run one field fight per mission. West only, full detail, usual settings except the specified interventions. Excluded restricts allowed sides to civilian. Strip disables TARGET before contact and skips positive doTarget and doFire. Bare only skips those calls. Brake sets stop true under ATTACK on an owned STOP below 1 m/s. Release on lost conditions or after 6 s. A brief interruption can allow another start before the deadline and reset it. Losing the owned STOP clears that deadline. It can block bCombat's own movement permissions. Off sets group enableAttack false once. No simulated mission ever needs to restore a shared setting after its group is deleted. None of these shortcuts is a production ownership protocol.

## Reading the field tables

`missions.csv` has one row per independent mission. `means.csv` gives equal-weight averages of those rows. The report uses totals unless stated. For 0–80 s use left-hand 0.25 s poll intervals with actual time deltas, truncated at 80 s. Include all assigned soldiers until death. Joint requires a fresh precise sight fix, actual estimate within 2 m, visibility over 0.5 to eye or aim and first obstruction by a fixture wall to at least two animated torso points from that same living opponent. FullJoint requires three. Safe requires three against all surviving opponents. Open requires zero wall rays blocked against at least one. Still also requires speed below 0.5 m/s. A screen can be penetrated. A pass is a Suppressed callback with a west shooter. Suppressed time uses getSuppression over 0.1. Neither measures covering intent. Unique FiredMan primary projectile IDs linked to opposing HitPart within 3 s identify hits, counted once per round. A contributor has at least one link. Opposed time ends when opposition dies. North sums displacement including final positions of dead actors. Spread is time-weighted distance to the leader. Leadership changes, deaths and missing recipients affect subsequent order denominators.

`starts.csv` uses per-frame transitions. Negative elapsed values mean no recorded earlier issue. Activity witnesses are inserted into mission copies of selected functions. The existing task registry holds some original code handles. In particular, direct reissues inside the registered travel task are not all intercepted. Use owner moving logs for method and the first reissue. Never infer a complete issue count from markers. `trips.csv` follows actual claims until the first holding, arrived, abandoned or released event, replacement claim, death or cutoff. Lost includes recorded interruptions and deaths. A visit is within 2 m at a recorded state. MatchedLoss uses the closest approach so far. ContinuousLoss resets the minimum when ATTACK or the plan match within 0.2 m disappears at a poll. `holds.csv` tracks each holding event while STOP is continuously owned. UnderAttack is peak distance from that event at a simultaneous ATTACK observation. Fire and peek record overlap, not cause. Later field orders are evaluated separately at 130 s.

The 22 calibration runs include a wrong withdrawal schedule (`3cab64a76a` ended before target death), an ineffective denial recipe and an uncapped stop. Inspect their exact inputs separately. They do not enter the comparison tables.
