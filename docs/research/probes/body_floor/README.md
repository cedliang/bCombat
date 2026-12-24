# Body timings on VR

[Question and method](../../body_floor.md) · [Test guide](../../../../tools/AGENTS.md) · [Testing skill](../../../../.agents/skills/bcombat-testing/SKILL.md)

Load the skill and test guide first. Use a separate worktree at the probe revision. From its root, for example

```sh
p=docs/research/probes/body_floor
python3 "$p/launch.py" "$p/a/probe.sqf" .hemttout/test/body-a.rpt --fps 60
```

[launch.py](launch.py) enters the main checkout's `tmp/overnight/arma_run.sh small` queue automatically when present. Do not wrap it twice. Each invocation starts one fresh server. Add `--hc` to run the same scheduled script on the connected headless client. Both processes get the requested cap. Run plain first (no mods), then add `--mod` for CBA and bCombat at `58724f7` with shipped settings. Override `--timeout 180` in seconds if needed. Keep the logs ignored.

## Wiring and removal

The harness packs its VR test mission with overrides in a temporary directory. [mission.sqf](mission.sqf) replaces the packed initServer, loads the test helpers, [clock.sqf](clock.sqf) and the selected file as probe.sqf, then returns its assertions to the harness. The settings file is empty and the suite's extra init hook is omitted. No test registry edit. Leaving the temporary directory removes the wiring. Check `git status --short -- tools addons`. This is a focused probe. It makes no suite or HC transfer claim.

`BF_mod`, `BF_hc` and `BF_fps` give the requested arm, role and cap. Log every measurement as an SQF array with `call BF_log` (prefix `BODY_FLOOR`, under 900 bytes each). Check local ownership throughout. There is no human observer. Record the lanes, actual stance, direction, state, endpoint and exclusions, and verify the intended stimulus independently of displacement. Use fresh ground after contact. For movement, in one unscheduled block take the mark immediately before issuing the command. Sample every frame on the actor's machine.

```sqf
// Issue
private _mark = [_u] call BF_clock;
_u doMove _goal;
// Each frame through the deadline
[_u,_mark] call BF_clock;
// Report once
["walk",_mark select 2,_mark select 3,local _u] call BF_log;
```

The mark holds mission time, ASL origin and first observed seconds to 0.5 and 2 m net horizontal displacement in any direction. A missing crossing stays −1. Never pool it as a time. Check travel toward the goal separately. For other actions use the same clock origin and name the endpoint. The boot row records the engine and role. The elapsed row gives frames, real seconds and mission seconds over the probe.

Each lower-case part directory includes a one-command README and measured cells in `cells.tsv`, tab separated with this header. Keep counts for failed cells and leave unavailable seconds empty. Report other units separately.

```text
part	action	arm	stance	method	server fps	machine	valid	attempted	median s	min s	max s	build	replay command
```

Use `floor`, `arma` or `bcombat`, `server` or `headless client`, and separate actions for different endpoints. Include the angle and any other condition in the method. Run 16 or more trials per cell at 30 and 60, with both roles for B through D. Keep author and independent replay results separate.

For HC, the server row gives frames and real seconds from dispatch through return. Check for the normal pre-mission Linux content notice separately from script warnings. The probe verdict covers harness diagnostics and BCT failures. Check the expected measurements too.

## Historical frequencies

[frequencies.tsv](frequencies.tsv) contains aggregate counts for the two shipped squads in each of the 320 single-wave, 80 m close-contact missions. The source is `195a6c2:docs/research/close_contact.md`, “The still second of a run”, panels P1, P2 and P4, observed gameplay `883316b`. Only the original archive supports an exact recount. With its directory in `ARCHIVE`, run

```sh
python3 docs/research/probes/body_floor/frequencies.py "$ARCHIVE"
diff -u docs/research/probes/body_floor/frequencies.tsv .hemttout/test/body-floor/frequencies.tsv
```

The reader joins each cover request to its first moving record before release, hold, abandonment or another request. A later snap cannot become the first order. Opening is the first living sample within 0.35 s of ambusher placement. For request rows take the last living sample strictly before the request, at most 0.35 s old. The original records round to hundredths. A sample tied to the request is ambiguous. Sampling slows after 20 s, so later starts more often lack a recent sample.

S, C and P are standing, crouched and prone. Still means speed below 0.5 m/s. Ready requires the exact raised rifle stop state for one of those poses. Idle requires a state beginning with `aidl`. Missing recent samples stay unknown. Speed alone cannot distinguish a settled stance from a transition. These are opportunities in one archive. The goal direction, passable clearance and facing at the exact issue frame cannot be recovered from these counts.

The hop column separates explicit launches, routes (including routes with corners), other corners and straight hops. The straight distances are the owner's rounded metres. A launch is the first leg of a longer move. Only three first orders were launches. Using all 1,558 first hops as the frequency for a long launch would greatly overstate its importance here.

## Index and recount

Read the [report](../../body_floor.md) for the endpoints and the separate verdicts. Run a part from the worktree root with `python3 docs/research/probes/body_floor/a/run.py`, substituting its lower-case letter. The eight commands are also in [results.tsv](results.tsv). They launch the respective experiments, so use only one command at a time in a checkout. Use `--read` to reprocess an existing set of that part's logs. The committed part tables hold the original measurements. Independent replays live under `review/`. Each reviewer started from the submitted revision, without the author's working logs.

Two offline commands rebuild the joined table and [timing exceptions](timing_exceptions.tsv) from the committed summaries and print the weighting scenarios.

```sh
python3 docs/research/probes/body_floor/collect.py
python3 docs/research/probes/body_floor/weight.py
```

The index holds 2,128 primary cells and the 12 loaded cover request delays in [E's details](e/details.tsv), separate from the common command clock. All 12 delays reproduced under [E's criterion](review/e/review.md). A valid metadata read is counted even when the duration is useless for timing an action. With no qualifying event, the success count is zero and the time fields are empty. The build, requested cap and actor machine identify each timing. For observed frame rates, other units, comparison criteria and disagreements about extrema, see each part's README and independent review.
