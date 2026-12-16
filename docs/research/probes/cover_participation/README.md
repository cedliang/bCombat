# Participation from cover · replay

[Findings](../../cover_participation.md) · [Research workflow](../../README.md#run-one-investigation) · [Testing skill](../../../../.agents/skills/bcombat-testing/SKILL.md) · [Harness](../../../../tools/AGENTS.md)

Opt-in VR missions on fresh dedicated servers. No permanent registry edits or addon patch. The final task experiment temporarily wraps the existing fire task cleanup in the disposable mission. Use a full history containing the research branch. The research was run with Python 3.14.10 (standard library), Linux x64 Arma 3 2.22.154089 Stable, CBA 3.20.0.261124, HEMTT 1.22.0, Docker and the existing `bcombat_arma3_test` volume. The movement, initiative and cover code under test comes from **`e98f9f6af9529748967afd24addce7d7419d985a`**. Its version string and the earlier `9ad144b` string both read 1.26.

## Read the archive

Use the **main checkout's** ignored `tmp/cover_participation_research/`. Raw data are local. Start at `INDEX.md`, `results/catalog.csv` and `results/timelines.html`. Open the latter locally, choose an example and click a strip or move the shared time marker. The HTML is self-contained and the figures still work without scripting. Each strip is one actor. In the earlier examples the dark event marks mean bracketed by screens only.

Run from the research branch root. The offline replay needs the archived data and Git history. It needs neither Docker nor a copy of the old branch checked out. It never executes code from a saved input directory.

```sh
p=docs/research/probes/cover_participation
main=$(git worktree list --porcelain | sed -n '1s/^worktree //p')
a="$main/tmp/cover_participation_research"
scratch=$(mktemp -d)
(cd "$a" && sha256sum -c --quiet SHA256SUMS)
(cd "$a/v126" && sha256sum --check --ignore-missing SHA256SUMS > "$scratch/earlier-checks")
CP_ARCHIVE="$a" python3 -B "$p/test_readers.py" -v
python3 -B "$p/archive.py" "$a" "$scratch/results"
python3 -B - "$a/results" "$scratch/results" <<'PYTHON'
from pathlib import Path
from hashlib import sha256
import sys

def files(path):
    root = Path(path)
    return {p.relative_to(root):sha256(p.read_bytes()).digest()
            for p in root.rglob("*") if p.is_file()}

if files(sys.argv[1]) != files(sys.argv[2]):
    raise SystemExit("different replay")
PYTHON
```

[archive.py](archive.py) checks rotation membership, clean research pins, original gameplay and mission hashes, identical PBO and image, and reconstructs each overlay and assignment using trusted Git source at its pin. Mission PBO headers contain file times. Compare the source and overlay hashes on a new run. A repack can have a different whole-mission digest. [checks.py](checks.py) verifies plan, index, input bytes, engine and addon headers, setup, isolation, clock, roster, scheduled changes, actor locality, shot serials, impact links and test verdict. Each current research RPT starts with a JSON header. `[BCR]` lines carry the observations. The mission wrote these from a memory buffer after the window. Use their simulation timestamps, never the console prefix.

Only the stock A/G comparisons use the normal benchmark format. To rerun the original review including both run orders and the A/A, use the following block. The IDs and byte-identical reference report are from the earlier archive. The JSON can contain local paths.

```sh
ab="$a/v126/abArchive/docs/benchmarks/reachable_g"
python3 -B tools/analyze_benchmarks.py "$ab/ab1-0c1db4b9d619" "$ab/ab1-d83a969a7b22" \
  --baseline 9ad144b --noise "$ab/ab1-b96e7c5f0a6e" \
  --report "$scratch/combined.md" --json "$scratch/combined.json"
git diff --no-index --exit-code "$a/v126/abArchive/combined.md" "$scratch/combined.md"
```

[historical.py](historical.py) instead uses the original [reachable-cover reader](../reachable_cover/measure.py) and [request boundaries](../reachable_cover/read_street.py) for the 32 corrected `openVerified` missions at `7415479`. It checks the archival digests, mod bytes, assignments, 240 polls per soldier, and reproduced progress and firing differences against the original pairs table. `shadow=1` adds a second solve. Within `lotsAA`, `contrast=J` is an A control assigned the J sites. The remote original stays untouched. The local historical directory is a subset, hence `--ignore-missing` only on that **inner** original manifest. Use the complete outer manifest first.

## Make a new observation

Use a clean checkout of a listed fixture pin or the delivery branch. [study.py](study.py) refuses gameplay or harness drift. Keep the installed game version fixed and use the seeded image and volume. The launcher uses the repository scheduler with the game mounted read-only and no container network. It removes the obsolete radar setting only from the research bootstrap in the disposable mission. Each repetition has a new process, fresh plan, random file ID and scheduled site rotation. Start with one. A run keeps failed logs and stops the batch after a failing wave. Never mix reruns into the measured archive.

```sh
p=docs/research/probes/cover_participation
out=$(mktemp -d)
git rev-parse HEAD
git status --short
hemtt check && hemtt build --no-bin
python3 -B tools/run_tests.py self-test
python3 -B "$p/study.py" "$out/pilot" station
python3 -B "$p/readout.py" "$out/check" "$out/pilot"
python3 -B "$p/study.py" "$out/wall" station --repeat 12 -j 4
python3 -B "$p/study.py" "$out/wall" cold --repeat 8 -j 4
python3 -B "$p/study.py" "$out/wall" station --repeat 8 -j 4 --light
python3 -B "$p/readout.py" "$out/wall-read" "$out/wall"
python3 -B "$p/study.py" "$out/neutral" reverse --repeat 8 -j 4
python3 -B "$p/pose_read.py" "$out/neutral-read" "$out/neutral"
```

Repeat a particular case with `--start N --repeat 1`. For example, to reproduce the active edge in the first pair of timelines use `existing --start 2` and `retained --start 2`. For exact fixture bytes use a disposable clean clone of this repository, detached at the corresponding pin. Use the **delivery** readers on the resulting logs. The older launchers have only their contemporary panels. `archive.py` is the strict audit of the recorded study, including the selected run IDs used for timelines. Use the individual readers on new observations. They write to new directories only. Inputs must be disjoint in panel, observer and rotation. Pass neutral and encounter runs to their respective readers.

| Series | Fixture pin | Full observer, mission counts | Lighter |
| --- | --- | --- | --- |
| wall | `89aa8c7` | station 12, cold 8 | station 8 |
| approach | `ecc205d` | arrival 12, precision 12 | — |
| challenge | `6f6d8bc` | walk, duel, loose, redirect 8 each | arrival 8 |
| selection | `6f6d8bc` | select, natural, posture 12 each, negative and cost 8 each | select, natural, posture 8 each |
| pose | `3ef1c6e` | reverse and after 8 each, action, cycles, restricted and move 4 each | — |
| participation | `3ef1c6e` | lateral 12, interrupt, vertical and quiet 8 each | lateral 4 |
| settling | `2829c65` | settle, stay, existing and retained 8 each | — |
| groups | `2829c65` | formation, depart and alignment 8 each | settle, stay 4 each |
| exchanges | `49c0280` | pressure and pressureOff 12 each | both 4 each |
| adjustment | `49c0280` | step and still 12 each | both 4 each |

The original `plan.json` records each batch command and all lane assignments. Order the batches by the first load timestamp. For the split 12-versus-12 comparison the order was first 1–4, second 1–8, first 5–12, second 9–12. For 8-versus-8 it was first 1–4, second 1–8, first 5–8. These are independently booted missions. In each mission [panels.py](panels.py) reverses the sites on even rotations and advances the starting site every pair. No fixed RNG seed or promise of identical outcomes. Separate batches can overlap on the shared scheduler. No timing conclusion depends on running them in parallel.

## Reading the measurements

[scene.sqf](scene.sqf) owns the mission and clock. [observer.sqf](observer.sqf) reads actual and perceived states independently. [opportunities.sqf](opportunities.sqf) supplies fixed interventions, [shortlist.py](shortlist.py) and [compare.sqf](compare.sqf) expose normally discarded points. No observation is fed to the selection. [pose.sqf](pose.sqf) handles neutral trials and [lateral.sqf](lateral.sqf) the single scheduled live adjustment and conditional return.

- The lane tuple holds role, model, assigned mark, posture, mode, object offset, direction, tilt, opponent offset, start and treatment. Use the owner request for the actual goal in search panels. Positions are relative to each lane origin. In `select`, suffixes 0 and 1 are duplicates. In `posture` they are AUTO and MIDDLE. In `negative` they index heights. `high` and `low` denote sides of the same sloping object. `natural` and `cost` use level objects at different bearings.
- Each non-neutral poll carries [State and View](readout.py). The two obstruction masks separately record the named wall and anything else first. Bits 1, 2, 4, 8, 16, 32, 64 and 128 mean pelvis, spine2, spine3, eye, old chest ray, 0.6 m and the two shoulders. The person being observed and the opponent are ignored in the obstruction query. `seen` is relative to the fixture clock. The raw danger field is engine time. A `seen` of −999 means no positive personal timestamp.
- Read `current/subjects.csv` at **one phase at a time**. `encounter` spans time zero to actual deletion or observation end. `opening` is the first 22 s clipped to contact, `late` is 12–22 s and `later` is 22–62 s in the extended panel. Other windows follow actual changes in `changes.csv`. Endpoints are excluded. Windows overlap. `screen` requires three torso points, `partial` exactly two, `two` at least two. `fix`, `fresh`, `corroborated`, `joint` successively require the personal fix, ≤2 m real horizontal error, a current VIEW value >0.5 and simultaneous three-point screening. `jointHalf` tightens age to 0.5 s. `firstSecond` marks the start of a run spanning one second of polls. Missing time is reported separately.
- `shots.csv` is keyed by run and serial. `matched` requires the assigned opposing actor's first HitPart entry, matching source, linked serial and correct direction. Duplicate callbacks do not multiply impacts. Count by issue time, `hitAt` gives impact time. `shelteredHits` uses the issue-time screen, `strictHits` also requires corroboration. `heldHits` requires screening, actual holding entry, claim and STOP at issue. `incoming.csv` retains opposing registrations and, on the later full pressure panels, the issue and impact masks. `received` in the phase table counts by impact time. A registration can straddle a boundary. Post-deletion events are retained without participation credit.
- `gaps.csv` measures time without observed corroboration or verified outgoing response. Corroboration in an owner event or shot also breaks a gap. `losses.csv` independently follows sampled loss after prior sight, including responses inside it. `cutoff` and `gap` are incomplete. A last sample cannot prove continued inactivity. The windows under `travel.csv` time responses to a change only until the next change. Its `preSight` field records corroboration just **before** the time-zero change. A loss beginning as the wall appears is marked `fromStart`. A soldier with no prior observed sight has a gap but no such loss.
- `travel.csv` follows the first request through its own outcome or supersession. The `assigned` field is a design mark. The `goal` field uses the logged request where present. `along` is projected stop error, negative when short. `earlyDisplacement` is peak horizontal displacement before 2.5 s. `owner.csv` keeps subsequent requests and releases. `hold` is sampled STOP with a claim and no active cover travel. `confirmedHold` additionally requires the owner event observed in stream order. `heldIdle` requires speed below 0.3 and no sampled task. `formation.csv` compares actual waypoint receipt, leader, slot and follower trajectories. `search.csv` is the ordinary present-position check, with `requested` restricted to a Halt request in the same simulation timestamp. `walk.csv` logs actual initiative searches only.
- `points.csv`, `prices.csv` and `switches.csv` follow the same-input exercise. Stock and priced use retained points, wide and full restore positive siblings, path and view separately turn off the other term. `bonus` is engagement, `approach` the pre-existing approach term. `extra` compares wide to full, `ablate` wide to view. The [reader](pricing.py) checks score contributions and agreement with actual decisions. A light stock lane has no price logger. Missing entries there do not mean zero work.
- `average.csv` gives per-role means with an empty mean if any actor lacks that measurement. [contrasts.py](contrasts.py) produces `comparisons.csv` by rotation. Within each rotation average duplicated assignments **before** differencing. A positive delta favours the second numerically. Use `lower`, `higher`, odd/even and ranges to inspect consistency. With `within=0` the same rotation spans two separate missions. The sign has no built-in qualitative value.
- In `neutral/poses.csv`, differences use the median pre-pulse reference from 0.5 s until 1.5 s. The settled on interval excludes the first second and final 0.1 s of the command. Off starts 1.2 s after the reverse. Use `after` as residual drift only in no-order trials. `firstMove` and `visit` use the order clock. For `after` and `restricted` no second pulse occurs. [pose_read.py](pose_read.py) retains every actor and observed interruption.

Keep the original observations and pins intact when extending the study. Exclude `pilots/` from all measured comparisons.

## Follow-up on displacement

Use the separate `displacement/` index and manifest below the original archive. The original manifest covers the original files. Reuse `p`, `a` and `scratch` from [Read the archive](#read-the-archive).

```sh
d="$a/displacement"
(cd "$d" && sha256sum --check --quiet SHA256SUMS)
CP_ARCHIVE="$a" python3 -B "$p/test_offsets.py" -v
python3 -B "$p/offset_read.py" "$scratch/displacement" --archive "$d"
(cd "$scratch/displacement" && sha256sum --check "$d/verification/result-hashes.log")
```

The [reader](offset_read.py) validates the complete measured schedule against the two Git pins and generates [three illustrated sequences](offset_view.py) in `positions.html`. For a **new** run at a clean fixture pin, keep the output separate. Select the panel and repeats from this table. Each arm appears once per site type per mission. Repetitions are the independent units.

| Folder | Fixture | Full observation | Lighter observation |
| --- | --- | --- | --- |
| holds | `a5bbdc7` | offset 12, offsetLong and offsetSide 8 each | offset and offsetLong 4 each |
| challenge | `a5bbdc7` | offsetDuel 12, offsetAuto, offsetOrder and offsetStock 8 each | offsetDuel 4 |
| timing | `8790256` | offsetBrief and offsetBriefDuel 8 each | None |

```sh
out=$(mktemp -d)
python3 -B "$p/study.py" "$out/vr" offset --repeat 12 -j 4
python3 -B "$p/study.py" "$out/vr" offset --repeat 4 --light -j 4
python3 -B "$p/offset_read.py" "$out/read" --runs "$out/vr"
```

Use the delivery branch for offline analysis. `--runs` accepts new mission folders, checks each record and rejects duplicate rotations within a panel and observation mode. Only `--archive` requires the original membership, pins and hashes. Never include the two calibration missions in a run set.

- [Assignments](offset_design.py) append a list of scheduled entry and return times to the lane tuple. A return of −1 means none was planned. The [mission action](offset.sqf) runs once per scheduled instant. The state before each pulse includes the pose, active task, STOP owner, Halt epoch, permission, waypoint completion, command and local position. Unassigned instants only sample. No callback retries a skipped action.
- Use `catalog.csv` to locate a raw mission. Join `orders.csv`, `pulses.csv`, `windows.csv`, `shots.csv` and `incoming.csv` by run and actor ID. Each pulse row is one assigned cycle. `issued` and `reversed` describe commands. `adjusted` and `restored` are first matching polls before the next boundary. Blank means unobserved. A return can be vetoed even after an observed entry. `orders.csv` keeps the actual starting position at 12 s, time to gain 3 m, visit within 1.5 m, adjusted travel and final state. Times to progress are relative to the new order.
- In `windows.csv`, select one phase at a time. `trial` ends at the earlier of order and removal. `last` covers its last ten seconds. `first`, `second` and `third` follow the common four-second clock. The intervals after these continue to the next prompt or removal. `short` isolates the first second in the timing panels. `opposed` includes the two seconds before the first prompt. The recorded change times set phase boundaries. `weakStill` counts stationary time with under two points screened by this obstacle. `stillOpen` requires none screened by anything.
- `means.csv` averages assignments including vetoes. For counts of individuals use sums of the binary columns in `windows.csv`. For example, `fullUse` means any linked response with three torso points screened. `shelteredHits` counts those events and `strictHits` also requires a corroborated view. `differences.csv` subtracts the same mission and mark's stay control. `similar` flags two observed Halt stops with matching starting animation within 0.10 m. Outcomes remain in the main comparison regardless of this flag. `missions.csv` gives sampling gaps and time spent polling. Lighter runs omit instantaneous geometry and owner events. Empty cells are unknown.

## Posture and recognition during a hold

This follow-up has its own `fine/INDEX.md`, `fine/SHA256SUMS` and results. Reuse the variables from [Read the archive](#read-the-archive). Use the delivery branch for replay and its history to regenerate the mission overlays.

```sh
f="$a/fine"
(cd "$f" && sha256sum --check --quiet SHA256SUMS)
CP_ARCHIVE="$a" python3 -B "$p/test_fine.py" -v
python3 -B "$p/fine_read.py" "$scratch/fine" --archive "$f"
(cd "$scratch/fine" && sha256sum --check "$f/verification/result-hashes.log")
```

| Folder | Fixture | Missions |
| --- | --- | --- |
| neutral | `4f3a96f` | finePose, fineAfter 8 each. leanPose, fineRepeat, fineMove, fineLock 4 each |
| wall | `28d8247` | fineWall, fineDuel, fineStand, fineAuto 8 each. fineDuck 4 and fineWall light 4 |
| recognition | `b0f58f0` | readSide, readEarly, readChanged, readDuel, readCross, readHeight, readAuto and readStock 8 each |
| challenge | `48c23e6` | readLost and fineReturn 8 each |

For an independent observation use the [same launcher](study.py) at the relevant clean fixture revision with the existing seeded server. Return to the delivery branch to read it. Keep it outside the recorded archive.

```sh
out=$(mktemp -d)
python3 -B "$p/study.py" "$out/runs" readHeight --repeat 8 -j 4
python3 -B "$p/fine_read.py" "$out/read" --runs "$out/runs"
```

The [stationary mission](pose.sqf) samples every simulation frame. In `neutral.csv` use the pose and returned offsets relative to the same actor before the first request. The lean input tests have no configured target animation. Judge the lean factor and eye displacement during the stationary offer. The movement test starts after a second entry except in fineAfter. Use the terminal `after` distance for accumulated stationary displacement only in fineRepeat.

[Fixed mission treatments](fine_design.py) compare one real hold at a time. `up` raises the present posture by one fine increment, `down` lowers it. `rise` requests standing from kneeling and `lower` requests prone. `edge` holds a lateral adjustment until 22 s. `nudge` offers the opposite action after one second. `late` offers a single fine return at 27 s. `stay` and `repeat` get no command. Normal reactions, including existing initiative, continue in every arm. A control can move, stand or respond on its own. A scripted treatment supplies no permission for production use.

[The reader](fine_read.py) produces `holds.html`, five [illustrated comparisons](fine_view.py) with an aligned time marker. Join tables by run and actor ID. Use `catalog.csv` for raw paths and pins, `missions.csv` for the observation load and maximum gap and `pilots.csv` for the eight excluded calibrations. Pilot `22c672a0ff42-1` failed strict decimal agreement. Its recorded error is expected only on that pilot file. The corrected integer-centimetre sweep is `76121cac87f9-2`. Two perception pilots used a draft overlay. Their saved inputs document what ran. The archive validator checks measured membership, digests, assignments, script errors and engine. It does not execute archived SQF.

- In `subjects.csv` distinguish being assigned the action, actual entry, the opposite command, actual return and later movement. `idleLater` gives the first subsequent half-second observed at rest with the held pose and STOP claim but no task, relative to a busy return. It does not check every permission or retry that return.
- Select a single phase in `windows.csv` or `means.csv`. The common active interval begins at 8 or 12 s and ends at 22 s. `settled` skips its first two seconds. `after` is 22–32 s including the late return if assigned. `last` is 27–32 s. The treatment spans both intervals in some cases. The trial starts at the first offer and ends at contact removal. Means are seconds or distances. Responses and events are totals. `pairs.csv` subtracts the matching mission and site's active stay result. The similar flag requires observed holds, identical animation and starting distance within 10 cm. This is descriptive. `shots.csv` and `incoming.csv` preserve event detail.
- [Opening estimates](opening.sqf) run before commands in the read panels. Each actor has five rows in `forecasts.csv`. Filter to `observed=1` for the assigned action, including vetoes. `sent` distinguishes actual issuance. Unassigned outcomes are blank. `clear` requires VIEW over 0.5. `forecast` adds three local torso obstructions. `extra` also requires VIEW over 0.5 from 10 cm lower. `here` describes the current pose. `ordinary` is the existing perceived stance estimate. `observerError` is reconstructed offline at the first subsequent poll, never fed into a prediction. `precise` uses the existing precision predicate on personal sight age and error. `fresh` uses the one-second personal sight check.
- In `confusion.csv`, choose one panel, site (or all), arm, population, criterion and outcome. Positive outcomes are at least two seconds of joint observation, any three-point linked response, both within the same window, or a response with at least two screened points. `both` does not require sight at the event. For that use `strictHits` in the windows. Unknowns and successes among unknowns remain separate. These estimates cannot establish outcomes of choices the soldier was never assigned.


## Steps, real peeks and timing

Read the [coordinator handoff](HANDOFF.md) for the interpretation. Reuse `a`, `p` and `scratch` from [Read the archive](#read-the-archive). The new material is under `handoff/` in the same ignored root. Leave the original three manifests in place.

```sh
h="$a/handoff"
(cd "$h" && sha256sum --check --quiet SHA256SUMS)
CP_ARCHIVE="$a" python3 -B "$p/test_decision.py" -v
python3 -B "$p/decision_read.py" "$scratch/decisions" --archive "$h"
python3 -B "$p/second_read.py" "$a" "$scratch/recount"
(cd "$scratch/decisions" && sha256sum --check "$h/verification/result-hashes.log")
(cd "$scratch/recount" && sha256sum --check "$h/verification/recount-hashes.log")
```

| Folder | Clean fixture | Fresh missions |
| --- | --- | --- |
| steps | `fbf6354` | stepStops, stepBand and stepRisk 8 each. stepOrder, stepLocks, ownerLocks, ownerBrake and light stepStops 4 each |
| tasks | `fbf6354` | ownerWall, ownerStock, ownerDuel, ownerOrder, ownerBase, ownerTurn and ownerHidden 8 each. Light ownerWall 4 |
| duration | `2123c10` | timeWall and timeDuel 8 each. timeOrder and light timeWall 4 each |

Use a listed clean fixture and the same seeded server to rerun a single comparison. Use the delivery reader to inspect new results in a separate directory. Full archive replay regenerates the overlay and role assignment from the listed pins. `--runs` checks individual logs and rejects duplicate rotations without requiring the original census. Neither executes saved mission inputs.

```sh
out=$(mktemp -d)
python3 -B "$p/study.py" "$out/runs" timeWall --repeat 8 -j 4
python3 -B "$p/decision_read.py" "$out/read" --runs "$out/runs"
```

[Design](decision_design.py) · [Ownership checks](held.sqf) · [Step](timed.sqf) · [Task hook](peek.sqf) · [Timing controls](duration.sqf) · [Reader](decision_read.py) · [Examples](decision_view.py) · [Second study](second_read.py)

- Use `catalog.csv` for each log and `pilots.csv` for excluded calibrations. Open `decisions.html` locally. Join tables within a run by actor ID. Means include every assignment in that phase. Count repetitions by mission. Separate light runs, where event geometry and confirmed owner history are unavailable.
- `subjects.csv` separates assignment, opportunity, issue, actual high pose, task exit, permission for a return and observed neutral pose. `command` denotes an issued brake or reverse. `reason` refers to the first check. When deferred, `lateWhy` describes the single later check. `restored` requires the exact initial animation after an issued reverse. `viewDelay`, `sightDelay`, `highSightDelay` and `hitDelay` run from the offer until removal or a new order, without imputing a time to misses. `observerError` estimates disagreement with the next sampled position and is never passed into an offer. `gain` and `visit` run from the new order to 3 m of progress and a visit within 1.5 m respectively.
- Step `x` and `y` come from the request. For height they describe the first poll from 8 s. `dx` is the change along the wall after three seconds and can include later actions. `peak` is the largest sampled X change within 2.5 s of the step check, clipped at the first replacement, release or trial end. It may miss a transient. Pair differences at a site use the stock or stay actor even if either action was vetoed. Similar starts require a claimed stop, same animation and ≤10 cm separation.
- Filter `windows.csv` or `means.csv` to a single phase. `encounter` starts at wall placement and ends at contact removal. `trial` begins at 8 s for height or the 12 s check for steps and ends at removal or replacement order. `first` takes up to three seconds from each actual offer, including vetoes and excluding absent offers. `compare` ends at the 22 s return check or earlier order. `redirect` covers the live remainder after the order. Other periods follow the logged changes. `highClear` requires actual high kneel and view above 0.5. `highSight` adds a fresh personal fix corroborated within 2 m. `highUse` counts actors with a three-point screened linked event in the exact high pose. `highScreened` counts those events. `strictHits` requires a linked event with three points screened and sight at issue in any pose. For those conditions together in the high pose use `shots.csv`. The opposing total includes all recorded FiredMan events. Use `opposingPrimary` and `opposingOther` to separate them. Blank cells are unknown or inapplicable.
- `comparison/` is the independent archive. The recount checks its original 384-file manifest and known source digests from `2ac6e9b`, with the documented exceptions. It also needs the existing `v126/` subset for the startup check. The independent branch need not be checked out or installed. The two readers have different measurement definitions.
