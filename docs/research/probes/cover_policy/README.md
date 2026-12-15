# Replaying the reactive cover comparison

[Findings](../../cover_policy.md) · [Investigation plan](../../../plans/cover_policy.md) · [Harness guide](../../../../tools/AGENTS.md) · [Analyzer](../../../../tools/benchmark_analysis.md)

These are disposable opt-in game missions. The research branch contains no addon, test registry or benchmark harness changes. The root must have the same tracked `addons/`, `.hemtt/` and `tools/` as `cfe279992dcd8304f523191efba15fa5abc588da`. Use the tested research revision recorded in the evidence archive. Keep [the historical return study](https://github.com/cedliang/bCombat/tree/071b799f2e088afce23f58eb31532bb439a78ee7/docs/research/probes/cover_return) available to Git. Its observer and both original files for the `return` panel are read as Git objects. The launcher verifies that the entire historical mission still has digest `47dc5ca0…`. It never changes historical replay guards.

## Offline first

The coordinator host holds the original results under `/home/ced/Projects/bCombat/tmp/cover_policy_research`. Open `index.html` locally. Each paired page links the two actual worker logs. Use the checkbox above each comparison for the early approach or the second opportunity in a two-cue trial. Crosses are requested destinations. Start at the event seconds on that page and inspect the complete entries in `tables/events.csv`. The worker ID and trial both matter. A trial number alone repeats in every mission.

From a clean research checkout with Python 3.14, HEMTT 1.22.0 and the Git objects listed in [run.py](run.py), use an empty destination for each derived directory. These commands do not require a server. The archival digest check also covers the large worker logs.

```sh
D=/home/ced/Projects/bCombat/tmp/cover_policy_research
P=docs/research/probes/cover_policy
T=$(mktemp -d)
(cd "$D" && sha256sum -c --quiet SHA256SUMS)
python3 -B "$P/check.py" "$D"
python3 -B "$P/seal.py" "$D"
python3 -B "$P/rebuild.py" --all-builds "$D"/prior/runs/ab1-* "$D"/runs/ab1-*
python3 -B "$P/read.py" "$T/tables" "$D"/prior/runs/ab1-* "$D"/runs/ab1-*
python3 -B "$P/compare.py" "$T/tables"
python3 -B "$P/stock.py" "$D/launch" "$T/tables"
python3 -B "$P/ledger.py" "$D" "$T/tables"
python3 -B "$P/qualification.py" "$D" "$T/tables" --require F play_fast --require FG track_early
python3 -B "$P/review.py" "$T/comparisons" "$D"/prior/runs/ab1-* "$D"/runs/ab1-*
python3 -B "$P/traces.py" "$T/tables/members.csv" "$T/paths" "$D"/prior/runs/ab1-* "$D"/runs/ab1-*
```

[ledger.py](ledger.py) checks every new command against its launcher's source commit, then joins the worker budget, wall time and sampled load. [index.py](index.py) uses the hand-selected examples in `guide.json`, the ledger, analysis and logs to generate the local navigation page. Rebuild it with `python3 -B "$P/index.py" "$D" "$T/index.html"`. Compare its bytes with the original. Open the original in place so its links work. [seal.py](seal.py) checks the complete file inventory, links, analysis coverage and several independent totals. Omit `--create` on delivered archives. The shipment deliberately keeps the original run directories alongside the smaller benchmark exports.

[prior.py](prior.py) is needed only to recreate the reference subset. It checks all 501 paths in the older archive, then retains four A/Bs and two B/Bs in a new destination. Run `python3 -B "$P/prior.py" /home/ced/Projects/bCombat/tmp/cover_return_research "$T/prior"`. Count these original processes once. They supply the release reference for repeated overlapping cues, the first opportunity during separation and a live opponent.

[rebuild.py](rebuild.py) exports tracked sources, builds without the A/B cache and compares the mounted mod and PBO hashes separately with [the pins](pins.json). It reconstructs each full mission tree and server configuration. It then parses the harness's uncompressed PBO layout and verifies the bytes and injected manifests for every assigned shard. [audit.py](audit.py) verifies the harness manifest, exact Arma/CBA versions, run health, expected scenarios, repetitions, worker results, trials, raw CSV against worker emissions and contiguous actor journals. [check.py](check.py) re-derives the release totals and checks for rejection of damaged or missing data using copies.

[play.py](play.py) builds the unsigned local playtest copies from Git and verifies the entire extracted mod against the measured bytes. Recreate them with `python3 -B "$P/play.py" "$T/builds" B F FG A`. Load one at a time with the same CBA build. These are private evaluation copies.

## New measurements

Load [the testing skill](../../../../.agents/skills/bcombat-testing/SKILL.md). Use the seeded Linux server volume and the same CBA build. The lab used Arma 3 2.22.154089 and CBA 3.20.0.261124. Verify the branch and avoid running alongside another investigation. The launcher accepts only the listed builds. Each `-j` is a total limit across both sides. For the instrumented panels, assign one worker pair to each scenario and repeat. Narrow the scenario filter first on a smaller host.

```sh
P=docs/research/probes/cover_policy
python3 -B "$P/run.py" return B D overlap --prepare
python3 -B "$P/run.py" return B D overlap -j 2
python3 -B "$P/run.py" policy B DEH synchronous,walking,delayed --repeat 2 -j 12
python3 -B "$P/run.py" separation B D4 all -j 8
python3 -B "$P/run.py" closing B G3 all -j 4
python3 -B "$P/run.py" stock B A route_shelter,return_shelter -j 4
```

Use [record.py](record.py) for a complete new archive. It starts the launcher, records process time and Linux host samples, copies the entire original run directory and invokes the stock analyzer. The archive path and label precede the arguments above, in place of `run.py`. Do not append new measurements to the delivered evidence. For example, run `python3 -B "$P/record.py" "$T/new" pilot return B D overlap -j 2`. A `PAUSE` file in the destination stops a sequence before the next comparison. The `--standard` option runs the stock A/B command from a candidate worktree. The command ledger preserves the exact revisions, filters, job counts, repetitions, run order and filenames. Commands for experiments from intermediate probe revisions can be replayed on those revisions. The final reader pins accepted fixture bytes. Pilot and calibration directories are intentionally outside the measured population.

[stock.py](stock.py) keeps the original four-file launch comparison and control under `launch/` distinct from fresh measurements. The older package revisions are identified by the actual addon PBO. The script checks the historical counts and reports actual `walk` or `hop` calls beside the owner-log starts. A logged movement can disappear before a stride. The shelter test scores the original actor against its assigned point or route. Its partner gain fields do not establish whole-group success.

## Regression evidence

[qualification.py](qualification.py) splits the original RPTs by repeat and worker, checks the assigned tests, run totals and script diagnostics, and compares each requested final suite to the registrations at that exact commit. Its rows retain the unsuccessful runs. An empty checkout field means that early console did not print the revision. The older `baseline/hops` console shows a documentation checkout, the clean runtime comparison and the actual addon digest. `checks/hop_diagnostic.patch` is an additional, temporary test observer on the two diagnostic revisions. It records the first scheduled return from hop startup, including the age and displacement of the original plan when the caller resumed. These are return-time observations. The refusal reason itself comes from the actual engine-side addon. The original movement and stride assertions remain in force.

The supplementary [transfer](transfer.sqf) mission deliberately extends a real hold and stalls a second probe. Run `python3 -B "$P/transfer.py" FG --log "$T/renewed.rpt"` from this research checkout or use F for the paired-only case. The [launcher](transfer.py) builds the pinned tracked files, checks the mounted digests and adds just this test to an isolated copy of the baseline harness, on the same HC as the original locality suite. `--prepare` prints the identifiers without launching servers. Compare the last observed local phase, state on the new owner, progress on an edited route at 20 seconds, actual travel after fresh individual Moves and the state on return. Transfer delay and the artificial pauses are excluded from the gameplay timing estimates.

## Panels

| Panel | What changes | What stays measurable |
| --- | --- | --- |
| `return` | Unmodified prior mission. `overlap` has successive cues, `activity` starts during a partner detour, `encounter` allows ordinary engagement. `paired`, `private`, `window` and `alternatives` preserve the prior role controls. | The original focus time, screen, reservations, calls to actual travel or hop animation, hold, shooting and the subsequent route or point. |
| `pressure` | [Additional observer](pressure.py) on the historical overlap, separated activity and live encounter code. The team generation, cover opportunities and timed cues are retained. | Use the full-cadence approached screen from the start through withdrawal. A new actual issue resets the qualifying interval. Unlike the original, every member has a complete sampled path. |
| `policy` | [Scenario list](bench_policy.sqf), [field interventions](policy_field.sqf), [observer](policy_watch.sqf). | A fixed original roster. At most the first two members in a scripted group get the incoming cue. All members can act independently in live groups. |
| `edges` | Adds a passive [local command observer](edges.sqf). | Group callback label, roster and claims, without assuming an issuer. Compare frame number as well as simulation time. |
| `separation` | Two walks with hops disabled. Three dedicated away lanes and two matching personal replacements in each direction. | Every later sample from +26 s. The leader's second arrival is scored separately. |
| `closing` | [A second intervention](closing.sqf) occurs inside the scheduled probe of the new choice. Without a new probe the same orders arrive at +1.6 s. Inventory controls remove every smoke type in the designated lanes. | Whether the late probe actually ran, current inventory, winner, actual issue, later progress and remaining token. |
| `settled` | [A replacement](settle.sqf) arrives alongside the first objective edit or 0.08 s after it. A further 0.2 s elapses in the original probe. | Whether an apparently settled route can conceal a new private or team point before reconsideration begins. |
| `handoff` | [After the original veto](handoff.sqf) give the mission a new command immediately or on the next frame, with unchanged controls. | The actual boundary, input frame, whether the new plan is already confirmed, command events and subsequent paths for every member. |
| `borrow` | [Existing standalone hop](bench_borrow.sqf) vs an untouched walk. | Nearest distance, maximum sampled frame step, contiguous screen near the goal, contiguous stationary screen after release, later travel and interruption. No cover task or mission STOP from the addon. |
| `field`, `streets` | Live VR pairs and columns, or four six-person groups in each of two Altis layouts. | 35 s with the opponent, 23 s without, an edited objective and another 20 s of travel. The only terrain override is the template and mounted mission suffix. |
| `march`, `town` | As above with a longer observation window. | Independent position, plan and parents at both 20 s and 62 s after the edit. |
| `stock` | No new mission code. Use the normal launch, reaction, waypoint, pressure and field benchmarks. | Lighter instrumentation and historical scoring. Use the full suite from the actual candidate checkout for qualification. |

The scripted VR actors are passive and invulnerable. Each scripted leader receives a reveal of its own opponent. The pressure fixture sets high suppression and passes a real incoming observation to the mod. The reaction uses the actual choice, claim and selected destination. Ordinary encounters use natural reactions to a fixed live opponent. The observer uses ground truth for scoring only. Enemy withdrawal is an actual removal. Tests force the time of selected interventions and do not estimate mission prevalence. There is no human player input. A remote-control marker checks only the code path that reads it.

In `synchronous` and `walking` lanes 0–5 alternate leader and partner first. Lanes 6, 7 and 8 are a trio, a six-person group and a solo actor. The latter panel disables direct hops. `delayed` pauses the partner in its real scheduled probe for 0.10 s or 0.58 s. Four additional lanes inject a task cancellation, Move, Stop or PATH lock. Measure whether the callback actually occurred. A delayed follower can already have lost permission to reach that probe.

In `second` the first leader cue is at zero. At +26 s some partners receive a cue. At +28 s the mission can intervene. The second leader cue is at +30 s, or +44 s in the later case. `control` has no second cue. `inherit` starts the partner after the leader departs, normally at +4.5 s or +23 s in the later case. `untouched` omits the partner cue. In both designs a recorded departure can precede a change of formation parent. Condition on the actual observed relationship for mechanism claims. Use all assigned rows for the outcome.

`revision`, `restriction`, `rivals` and `recheck` cover fresh and settled edits, advance, deletion and replacement, distinct and matching points, genuine later commands, locks, stale evidence, changed occupancy, a group reservation, changing walls, the alternative actions and another edit. Role names describe an intervention. For instance, the original `vanish` removed one magazine type and still permitted other smoke. The closing panel measures availability explicitly.

## Reading the results

- `departures.csv` groups movement events between consecutive requests on the same member. A choice must occur in the same simulation tick to be attributed to the request. The issue timestamp comes from the actual native leg or animation, even though its journal entry is appended later. A gap between claim and issue can include a pre-animation cancellation. The screen is attributed only to the interval containing the first strict screen in the mission. Later ones need the focused check. `shotsAfterScreen` requires a shot after the full qualifying second and before the next request. It does not prove the soldier was still behind cover.
- In `members.csv` member zero is the original leader. Member one is its original partner even after promotion or a change of group. A claim, a travel command or first animation call, a logged hold and actual protection are different observations. A whole hop can have a claim without a played stride. An opening hop and later native leg count as a single task start.
- `safe` preserves the earlier continuous one-second chest screen. `strict` requires both chest and aim-position lines blocked for at least one second, at least 2 m of approach to the latest actually issued destination and a current distance of at most 3 m. The observer samples about every 0.10 s and breaks continuity for a gap over 0.30 s. A positive result need not mean that the task reported arrival or that the soldier could see or engage. `tStrict` is the absolute simulation time of the start of the first qualifying interval. `firstGoal` is relative to observation start.
- `reached` is a separate journal check after the focused issue. Outside the later walking window it uses compressed samples on state change or about every 0.5 s, with a gap limit of 0.8 s. It can differ from full-cadence `strict`. In `separation` use the full later sample stream and the 0.30 s gap rule for the second detour. Do not credit a second reaction from a first screen.
- `still` measures exposed time below 0.5 m/s. `blindStill` measures that low speed during an owned hold without fresh personal sight and current visibility of the scored opponent. Both are duration proxies. Neither diagnoses intent. Shots come from the engine event. `cut` requires displacing the actual fire task that fired in the previous second. `displaced` alone does not prove interruption of useful action.
- `traveled` requires the two current formation parents to agree, the actual carrier to have MOVE with its native leader plan at the assigned destination, and over 10 m of approach by this member after the edit. `allTraveled` requires this for every member. `groupOK` requires every original member plus both parents on the original leader except where a personal order permits separation. The personal subject must keep its point. The others are measured against their route. Compare no-second-cue controls because a follower returning to the leader can still change the split. `free` checks movement state, reservations, AI switches and speed. It can coexist with STOP or wrong-way travel.
- `bothOrder` joins the original screen with the group test. `bothOK` joins the stricter approached screen for the first two members with travel for the entire group. The larger-group measures also report each additional soldier. `sameXY` requires consecutive claims with equal saved XY, an initially shared return and an intervening self-follow. `flip` additionally requires the second claim to be personal and a later replay. It is a failure only where the mission still required a turn.
- `contrasts.csv` matches original lane, worker, scenario and repeat within each run. See [compare.py](compare.py) for the slices. Binary totals include gains and losses in either direction. Durations use matched measured pairs only. The before and after columns orient by build, with `baseDelta` and `headDelta` separated by which side carried the reference. Lower, equal and higher count worker-pair differences. Same-build rows keep their original order. Count assigned missions separately from lanes. The stock analyzer weights runs equally. These descriptive lane counts pool assignments and are shown separately.
- `same-opening` is a matched two-person assignment where all four actors across the two builds were admitted for their own placed, ready incoming cover choice at time zero. `leadIssued` and `mateIssued` refer to those first requests. `openingResult` requires the first qualifying approached screen for both within those requests and a successful group turn. `openingWithArrival` additionally requires an arrival or hold record after both actual issues. `extraRequests` counts requests beyond the first for each original actor. `unissued` counts requests with no first call. `activeAfter` counts actors with a shot after the qualifying second. `atLeastThree` counts actors with at least one continuous three-second interval at an approached destination. These are separate observations.
- Group claims and event logs record what was observed locally. Timing and scheduling differ across server launches. Lanes in the same process are correlated. A/A variation describes these measurements. The study cannot infer a confidence bound on player encounters, individual perception by a human, or multiplayer input routing from these workers.
