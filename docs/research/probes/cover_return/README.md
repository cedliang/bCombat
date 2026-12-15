# Replay the cover return study

[Decision and results](../../cover_return.md) · [Testing skill](../../../../.agents/skills/bcombat-testing/SKILL.md) · [Harness](../../../../tools/AGENTS.md) · [Analyzer](../../../../tools/benchmark_analysis.md)

Use a clean checkout of the delivered research branch. The primary fixture was committed at `0d96eaf42b16aeecee0e323e5ec0e86200dff613`. The reader and this guide follow it. Running from the final commit changes the checkout recorded in the manifest. The expected mission SHA-256 is unchanged. Use the existing seeded volume, Linux server and HEMTT 1.22.0. The test harness uses the seeded server. Leave gameplay and the stock test registry untouched.

## Check the pins

Work from the repository root. [run.py](run.py) refuses runtime or tools drift. Its three Git builds come from tracked exports. It reads the local mission once, copies it into a temporary directory, adds the two opt-in files there and passes that copy to the normal runner. The registered tests, scheduler, verdict parser and artifact writer are unchanged. Stock commands alone do not run the study.

```sh
P=docs/research/probes/cover_return
git status --short --branch
git diff --exit-code cfe2799 -- addons tools .hemtt
git diff --exit-code 0d96eaf -- "$P"/run.py "$P"/*.sqf
git diff --exit-code 02d5759 -- "$P"/confirm.py
git rev-parse 9ad144b 7bde7bf cfe2799
hemtt check && hemtt build --no-bin
python3 tools/run_tests.py self-test
python3 tools/test_analyze_benchmarks.py
python3 tools/run_tests.py --hc -j auto
```

The local experimental build uses a fresh `git archive` of cfe2799. The launcher inserts [anchor.sqf](anchor.sqf) at one exact marker in that export, checks and builds it there, then points the runner at the resulting directory with `--no-build`. The analyzer correctly labels the local binary as source unknown. Verify by rebuilding and comparing **both** the mounted digest and main PBO in the manifest. The baseline references and expected bytes are in [read.py](read.py). No test reads the scenario name or expected result in the treatment. It uses the actual local state of the actor and the live anchor in the existing owner record.

## Short challenges

Start with one worker. This creates two independent server missions for each command, one per build. More rounds are needed for variation. Record the printed IDs. Keep each whole directory including its worker logs and packed missions, as well as the original four analyzer inputs.

```sh
python3 -B "$P/run.py" release merged activity
python3 -B "$P/run.py" merged anchor activity
python3 -B "$P/run.py" parent merged overlap
python3 -B "$P/run.py" merged merged encounter
```

The first two runs test a first offer during another soldier's reaction, with further passes and both obligations. In the third, look for a refusal followed by a new decision. The scheduler may yield no such case. The fourth has no scripted cue. On a missing opportunity retain the row and count it as assigned. Check the RPT for `[RETURN]`, `trial isolation`, `PASS bench_return` and the suite verdict. Compare [the historical rows](#historical-evidence) separately.

## Full matrix

On a quiet host with the shared admission scheduler, run sequentially. Each scenario and replicate receives its own process pair for the jobs below. Each A/B comparison also runs in reverse order. Workers can overlap and start in either order. No claim about serial start order is needed. Do not run benchmarks in a warm pool.

```sh
full=paired,private,window,overlap,alternatives,activity,encounter
python3 -B "$P/run.py" merged anchor "$full" -j 14
python3 -B "$P/run.py" release merged "$full" -j 14
python3 -B "$P/run.py" merged release "$full" -j 14
python3 -B "$P/run.py" merged merged "$full" -j 14
python3 -B "$P/run.py" anchor merged "$full" -j 14

python3 -B "$P/run.py" parent merged overlap --repeat 6 -j 12
python3 -B "$P/run.py" merged parent overlap --repeat 6 -j 12
python3 -B "$P/run.py" parent parent overlap --repeat 6 -j 12

focused=activity,encounter,overlap
python3 -B "$P/run.py" release merged "$focused" --repeat 2 -j 12
python3 -B "$P/run.py" merged release "$focused" --repeat 2 -j 12
python3 -B "$P/run.py" merged merged "$focused" --repeat 2 -j 12
python3 -B "$P/run.py" merged anchor "$focused" --repeat 2 -j 12
python3 -B "$P/run.py" anchor merged "$focused" --repeat 2 -j 12
```

## Lane map

[Scenario source](bench_return.sqf) · [Observer](return_watch.sqf). Trial IDs are zero-based. Nine separate groups share simulation time per mission. All observations are server-local. Actors are invulnerable, unable to flee, and on foot. Both sides receive identical missions, without a synchronized random seed. Every trial starts on its own northbound MOVE. The point treatment issues an array `doMove` to that same destination after initial planning. An individual Move is a separate control. The later challenge edits the current waypoint west. Private obligations should continue north. Every other leader should turn.

| Scenario | Trials and timing in seconds after start |
| --- | --- |
| paired, private | Same order of roles. 0 first leader cue at 4.5, 1 partner then leader at zero plus leader at 4.5, 2 leader at 18, 3 both at zero only, 4 partner only, 5 untouched, 6 leader with an unprompted follower, 7 one reacting and one unprompted follower, 8 solo. Partner cued at zero in 0–4 and 7. The entire private panel uses the array Move. |
| overlap | Both cued at zero in one unscheduled block. Partner first in 0–5, leader first in 6–8. Leader again at 1.65. No delay inside task execution. |
| window | Like paired with the partner wall centre 15.5 m away. 0–2 first, 3–5 repeat, 6 both only at zero, 7 late, 8 one remaining. Use 1.65 instead of 4.5. Trials 2 and 5 have the private team point. A distant wall may produce no move. |
| alternatives | Smoke permitted and supplied to the leader. 0–2 first, 3–5 repeated cues starting at 4.5, 6 attached, 7 individual point at waypoint, 8 individual point 40 m east of waypoint. Neither individual control prompts the partner. |
| activity | Normal engagement permitted, scripted opposing contact. Partner once at zero. Leader nine passes starting at 4.5, spaced 0.65 s. 0–5 route, 6–8 private team point. |
| encounter | No scripted reaction, pressure, target knowledge or partner intervention. Two advancing against one stationary opponent, four static walls. The same waypoint edit follows opposition removal. |

For the scripted lanes a stationary unarmed contact is present to the north. Allow four seconds for the orders and revealed contact to settle. All partners offered an initial reaction have a stone wall 12 m to their right unless specified. A leader cued initially has one 12 m to the left. At the scheduled later opportunity add a wall 10 m left and 3 m ahead relative to the leader, even when already in a task. Do not substitute a spot, edit a cooldown, change membership, stop a follower, or force a result. The second wall and second cue are one combined opportunity. The no-cue arms lack both. These are matched rules for placement, not identical world coordinates once the actors have diverged.

The passive panels use BLUE, AWARE, AUTOCOMBAT disabled, upright posture and pressure 100 before each pass. Activity uses YELLOW, AWARE, normal posture and initial levels 55 on the partner and 20 on the leader. Further passes go through the real coalescer. Halt, initiative and smoke are off on scripted panels except the smoke arm. The live panel retains gameplay defaults apart from full detail, danger range and debugging, with an opposing mission PATH lock. No script chooses a target for a live soldier. Direct hops remain enabled. Withdraw the opponent at +30 and edit at +42, or +35 and +58 live. End 20 seconds after the edit. Record holds or other work still present at the edit.

## Reading the observations

The runner's `rows.csv` contains one row per group. Join to a log by the build **side** and the worker index in `plan.json`, using the scenario and repeat. A journal line is `[RETURN] [scenario, trial, member, sequence, [time, frame, event, fields]]`. The actor is 0. The reacting partner is 1. Both parent indices are relative to this original roster. Times are simulation seconds. In `issue` the actual time is field 1 of the payload. Those entries are copied from the stock launch observer at the end. A hop indicates the animation request. A travel call may already have detached the actor. Use `claim` for the relationship just before commitment.

| Event | Fields in order |
| --- | --- |
| start | Scenario, role, start time, original route, turn, private point, keep point, roster |
| sample, edit | Roster, freedom from movement resources for each member. Roster entries contain command, formLeader, formationLeader, formation size, first two plan fields, position. |
| react, exit | Reaction proximity, suppression flag and visibility, or trigger, early exit reason and outcome |
| choice | Trigger, source, age, perceived anchor, pressure, intent, speed, prior action, initial search state, aligned nominal leader, alone, anchored member index, final search state, winner, option scores, smoke status strings and roster |
| cue | Exposed, alone, route plan, new opener, remaining movement stamp, fresh decision, choice, search or exit reason, new admissions and collections, roster |
| admit | Task, success, changed handle, old task, active fire in preceding second on that handle |
| claim, issue | Anchor index, destination, prior point, shared flag, roster at claim. Issue contains method, issue time, origin, destination, prior point, shared flag, member count. |
| owner | Activity, phase, proposed command and reason when supplied. Includes early refusals before any claim. |
| shot, smoke | Primary shot with body ray blocked and owned cover stop flags, or observed smoke release |
| end | Member's final roster entry, gain in metres toward intended objective, free flag, counters, stance tag, suppression active |

Sampling sleeps 0.1 s, with a roster snapshot about once a second and at key transitions. A screen needs one continuous second of blocked FIRE to the sampled body point. VIEW denial needs one second at or below 0.5 on eye and aim rays while FIRE stays open. Neither is a damage estimate. The focus window is 12 s from the scheduled leader pass (first for rapid, second for repeat, zero for once), or the analogous time for no cue. Each partner has its own window from zero. Live windows cover the 35 seconds before withdrawal. `screen` integrates sample intervals including the interval ending at the first blocked sample. `visibleTime` requires the unit knowledge flag, sight time in the last second and current VIEW during an owned stop. It is a proxy for observation. `approach` is the largest reduction in distance to an issued destination in the window. A recorded start or an incidental screen alone cannot show that a new move delivered protection.

Use the event-derived `shots12`, `holdShots` and `mateShots12` for activity in the common leader window (35 s live). Raw `shots` also counts setup. `afterShots` counts shots after first sustained screening, including later exposed shots. A displaced task means a different running handle when the new cover task was accepted. `cut` additionally requires that handle to have fired in the last second. `clear` tests all members at the edit and `clean` at the end. These are conservative checks on movement claims, cover task, hop, travel overrides, features, speed and reservations. Other tasks may occupy some of those resources. Stance and suppression are separate.

The reader exports one row per assignment, one per original soldier, and one per leader comparison. `apart` needs an earlier partner issue, both parents now on that partner and the leader alone at the focus cue. `qualified` additionally requires an actual ready comparison on an aligned nominal leader with the partner's current anchor pointing to the leader. `attachedAgain` needs observed separation and reattachment after a partner issue, with both parents now pointing at the leader. `vetoBefore` is the specific changed-return reason before the focus cue. `linkedEver` counts groups with at least one such ready, anchored and isolated comparison at any time. It can include later events. `saved` records an unshared claim of the original route point with one formation member. It does not assert a later replay. `groupOK` combines the correct leader plan, over 10 m gain by every member and both parents on the original leader. Do not apply the last condition to an individual Move where splitting can be correct.

## Confirmation on a single offer

The follow-up at `02d5759694a70b357576ac619c712dc134dda0f3` adds only [confirm.py](confirm.py). It generates a second mission from the same pristine copy, uses the same observer and active setup, and changes the schedule and obligations to isolate the first response. In both panels 0–5 are pairs. Odd trials among those six keep the team point. Trial 6 has a third soldier. Trials 7 and 8 are unprompted solo route and point controls. In `single` give just one leader cue at +4.5. In `smoky` supply and permit smoke, and repeat the cue only for 4 and 5. Do not pool these fixtures. Both are diagnostic settings.

```sh
python3 -B "$P/confirm.py" merged anchor single,smoky --repeat 3 -j 12
python3 -B "$P/confirm.py" anchor merged single,smoky --repeat 3 -j 12
python3 -B "$P/confirm.py" merged merged single,smoky --repeat 3 -j 12
```

## Read a replay

Use the actual new IDs. Direct output to a fresh location, for example with `out=$(mktemp -d)`. The stock analyzer works on one bundle at a time. The combined reader expects the full saved run directories, including the worker logs and PBOs. The first argument to each reader is a **new** output directory. The reader is pinned to the observed engine, CBA, mission, configuration and mounted bytes. A different toolchain or binary needs a separately identified comparison. An analyzer exit code alone cannot establish eligibility. Check exclusions, measured coverage and A/A references.

```sh
AB=.hemttout/test/ab
python3 -B tools/analyze_benchmarks.py "$AB/$id"
# For the full ledger copy the intact directories to an otherwise empty runs/ directory.
python3 -B "$P/review.py" "$out/comparisons" "$out"/runs/ab1-*
python3 -B "$P/read.py" "$out/tables" "$out"/runs/ab1-*
```

[review.py](review.py) uses the merged side as baseline for release and overlay comparisons. Read direction from the label. The parent is baseline for the deadline comparison. It checks health and noise coverage separately for each mission digest. Analyzer estimates weight runs equally. The report counts equally sized missions, so a two-repeat run contributes twice as many assigned groups as a single-repeat run. Never count the same-build reference in a paired treatment estimate.

[read.py](read.py) checks the manifest, worker artifacts and contiguous journal indices, joins events to assignments and recomputes outcomes before export. `counts.csv` gives sums by role with mean metres and seconds for gain, least, screen, heldTime and visibleTime. In `groups.csv` use `pair`, `scenario`, `role` and `point` before aggregating. For A/A also split `side`. Every group has a row even if nobody acted. The one-second screen can be unrelated to a particular move in a multi-issue history. `protectedMove` only joins issue, approach and screening in the same window. Read the traces for causation.

- `opportunity` requires separation at the focus pass, exposure, an actual opener and the matching self-led MOVE. This includes a throttled actor. `qualified` tests ready and anchored at focus. `anchored` tests an earlier partner issue and both partner parents self at any such comparison, including live play.
- For the timing comparison select `pair=merged-parent`. `eligibleRetry` adds an earlier admission refused for the changed return without claim or issue. `matchedVeto` requires this on **both** sides at the same repeat and trial. For cost comparisons select `pair=anchor-merged`. `matchedOffer` requires both opportunity and qualified on both sides. Keep the overall outcomes alongside these conditional counts.
- The release record can precede the scheduled probe. `claim` means the point where that build saved its evidence. Whole-episode `held`, `replay` and `returned` can reflect an earlier request. `issued`, `focusSearch` and `saved` refer to the focus or later. A second pass with an active task is not necessarily another decision.
- In unscripted encounters use the actual reaction and comparison journals. No scripted `cue` exists. Read `react`, `pStarts`, `separated`, `anchored`, `selectedMove`, `veto`, `claim` events and the post-release challenge. Count groups with at least one event separately from event totals.
- [index.py](index.py) builds the archived path browser from a complete original archive with its original run IDs. Use `python3 -B "$P/index.py" "$out"` to regenerate it from the archive with a fresh paths directory, after creating `tables/` and the per-run reviews. Its selected example links refer to this study. Plots connect actual post-edit samples including the last observed position. Start and end are independently recorded for each member.

## Historical evidence

[prior.py](prior.py) validates the indexed archive files and original full-run manifests, calls the stock analyzer three times and exports selected per-side rows with the known fixture and binary checks. It needs the original ignored full-run directory in the primary checkout. A clone without it can run all new tests. Use [the older replay instructions](../movement_authority/README.md) only on their pinned checkout at `ab65841`. This investigation never substitutes the current harness for that launcher.

```sh
python3 -B "$P/prior.py" /home/ced/Projects/bCombat/tmp/benchmark_review/launch_full "$out/prior"
```

For the local package start in the main checkout's ignored `tmp/cover_return_research/`. Open `index.html` or `README.md`. Run `sha256sum -c SHA256SUMS` there. The historical inputs stay in place. Only the new runs belong in `runs/`. Calibration and the failed pilot are in separate directories.

## Measured run ledger

Each ID names an intact directory under `runs/` in the local package. Use the full ID including the prefix. Full and focused rows use the same mission bytes. The confirmation panel uses its own mission and controls. Analyzer comparisons use one merged A/A for each size of the main matrix.

| Comparison | First order | Reversed | A/A |
| --- | --- | --- | --- |
| Full release and merged | `ab1-7dc3250c58a1` | `ab1-12cec3377c6e` | `ab1-0e6a97ea1ed8` |
| Full merged and anchor | `ab1-ecb8e24d8985` | `ab1-24c4b7498b5e` | `ab1-0e6a97ea1ed8` |
| Parent and merged | `ab1-1d11ec4f79d9` | `ab1-b8ad9690a41f` | `ab1-07e787c99549` |
| Focused release and merged | `ab1-bccb98f82330` | `ab1-d81f803f261a` | `ab1-37eafef4a8fa` |
| Focused merged and anchor | `ab1-7e32e7685d25` | `ab1-7724847b1f51` | `ab1-37eafef4a8fa` |
| Confirmation merged and anchor | `ab1-a9df40e38c91` | `ab1-a08eb95cbb94` | `ab1-9706256ef188` |

The historical comparison against `2c6a12f` differs from the release export outside the main PBO. Never relabel its mount as `9ad144b`. Check these full SHA-256 digests for the new missions and builds.

| Input | SHA-256 |
| --- | --- |
| main mission | `47dc5ca0d531519e2a53c45742d8b145a5151d2b80a8ebd4d11e62873bab3f55` |
| confirmation mission | `10f814b58242a2595b57ea23ae66b19427a14220b864c72ffac353dbd1a0c705` |
| release mounted mod | `445da94faaaf3f3ae8f332da91d2e590fa25884e37068887073ed508775e4f5d` |
| parent mounted mod | `49d6095a3b7f884ca18ae7a61e6735dd0260a6f27027844f8ff965475b76b8b9` |
| merged mounted mod | `d972e467661e5f4331b19670a27a56d27e02600132bd1fa35852e0f7896e0c71` |
| anchor mounted mod | `5f7bc7a7076aeb452edea9138c666f04aff7f8017d10dcade9342f3827708253` |
