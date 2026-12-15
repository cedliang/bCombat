# Replaying movement authority

[Report](../../movement_authority.md) · [Human squad and Zeus check](manual.md) · [Harness prerequisites](../../../../.agents/skills/bcombat-testing/SKILL.md)

The entry point is [launch.py](launch.py). Use a **clean checkout of the completed study** at `ab65841`. It contains the tested launcher and probes from `396acbc` and the final replay instructions. The launcher checks the runtime and tools against v1.26. Later changes to the harness on `master` will fail that check.

Use Bash or Zsh with the existing Linux test image and seeded `bcombat_arma3_test` Docker volume. The study used the Python standard library (3.14.10), Git and HEMTT 1.22.0. Keep both gameplay objects available locally. If needed run `git fetch origin master codex/cover_launch_integrity` first. The launcher reads the candidate from Git. To start from an integrated checkout, create a separate worktree.

```sh
scratch=$(mktemp -d)
git worktree add --detach "$scratch/authority" ab658410374e36293c4a790f5740cd4bfe1baaab
cd "$scratch/authority"
```

Run the checks and replay commands from that worktree. Save any logs you need before removing it.

```sh
git status --short
git rev-parse HEAD
git cat-file -e '9ad144b48a22e056dc0c54e07a79a71dbecd2601^{commit}'
git cat-file -e '23b407c0533b89c8ca6e15c3facfe11c5a8486ce^{commit}'
git diff --exit-code 9ad144b -- addons tools
hemtt check && hemtt build --no-bin
python3 tools/run_tests.py self-test
export BCOMBAT_RESEARCH_ENGINE=2.22.154089
P=docs/research/probes/movement_authority
D=.hemttout/test/authority-replay
```

By default the observer leaves the obsolete `formationTask` field at `unread`. Arma 2.22 otherwise prints an engine message on every call. `--formation-task` reproduces the original 124 missions including that overhead. The first-series commands below opt in. Use **separate directories and reader invocations** for the two modes. The human recorder always omits the read when copied to a mission.

The output directory can be changed. Use a new name for repeats. The launcher refuses to overwrite logs. Do not edit the fixture or run the stock suite concurrently with a batch. Use one worker on a quiet host. The comparisons alternate build order on even cycles. A fresh server normally takes about 17–80 s per mission on this host. The 124 retained missions across 24 scenes used about 88 minutes of server runs. Allow roughly 90–110 minutes for the full set on this host. Do not enable the iteration pool.

## Shortest replay of the waypoint failure

This subset gets to the consequential return failure first. Use a **different directory** from the full run. Read `edit`, `replace`, `advance`, `settled` and `team`. Compare the group's current objective at launch with the stored return, then the point **and travel** after a further turn. Try the independent check on actual walks and forward hops separately.

```sh
S=.hemttout/test/authority-spot
python3 -B "$P/launch.py" "$S" objectives --arms base guard --repeat 2
python3 -B "$P/launch.py" "$S" recheck --arms guard
python3 -B "$P/launch.py" "$S" forward --arms guard --start 2
python3 -B "$P/audit.py" --challenge "$S"/*.rpt
python3 -B "$P/summarize.py" "$S"/*.rpt
python3 -B "$P/summarize.py" --csv "$S"/objectives-*.rpt
```

[Recorded result](../../movement_authority.md#a-waypoint-can-change-before-the-plan). A scheduler crossing frames can make the original guard catch the new plan. Keep the trial and read `offset`, the number of frames from edit to the travel observation or final comparison. For a row with no native issue, `objectives` prints a dash. Do not infer the issue frame from a later movement log.

## Small independent checks

Each command makes fresh missions. Start with the paired tests of matching points, delayed orders and concealed orders.

```sh
python3 -B "$P/launch.py" "$D" orders twins --arms native base --repeat 2 --formation-task
python3 -B "$P/launch.py" "$D" boundary --arms base guard --repeat 4 --formation-task
python3 -B "$P/launch.py" "$D" prior unwind hidden --arms native --repeat 2 --formation-task
python3 -B "$P/launch.py" "$D" prior unwind hidden --arms base --repeat 2 --formation-task
python3 -B "$P/summarize.py" "$D"/*.rpt
python3 -B "$P/summarize.py" --csv "$D"/twins-*.rpt
```

## Other panels

Run only those required. Combining with the first block reproduces the main series. A `--start` selects the first numbered cycle. It affects geometry and order. The engine can still vary across repeats.

```sh
python3 -B "$P/launch.py" "$D" inventory calibrate --formation-task
python3 -B "$P/launch.py" "$D" restore --arms native base guard --repeat 2 --formation-task
python3 -B "$P/launch.py" "$D" masked --arms base guard --repeat 2 --formation-task
python3 -B "$P/launch.py" "$D" lend --repeat 2 --formation-task
python3 -B "$P/launch.py" "$D" peers --arms native base --repeat 2 --formation-task
python3 -B "$P/launch.py" "$D" remote --arms native base --repeat 2 --formation-task
python3 -B "$P/launch.py" "$D" cost --arms base --repeat 2 --formation-task
python3 -B "$P/launch.py" "$D" veiled --arms base guard --repeat 3 --formation-task
python3 -B "$P/launch.py" "$D" objectives grace --arms guard base --repeat 2 --formation-task
python3 -B "$P/launch.py" "$D" recheck --arms guard --repeat 4 --formation-task
python3 -B "$P/launch.py" "$D" forward --arms guard --start 2 --repeat 2 --formation-task
python3 -B "$P/launch.py" "$D" unwrapped --arms base guard --repeat 2 --formation-task
python3 -B "$P/launch.py" "$D" dispatch alignment --arms guard --repeat 2 --formation-task
```

For a fresh owner-side comparison use a real HC. These are separate from the simultaneous server and HC journals in `peers` and `remote`. The [HC driver](hc.sqf) executes the same packed scene on the HC, including local group creation, setup and assertions. The server verifies the reply from the chosen owner. The log combines both streams. Never deploy this remote execution helper in a live mission.

```sh
python3 -B "$P/launch.py" "$D" prior --arms base --owner-hc --repeat 2 --formation-task
python3 -B "$P/launch.py" "$D" objectives --arms base guard --owner-hc --repeat 2 --formation-task
python3 -B "$P/launch.py" "$D" grace recheck alignment --arms guard --owner-hc --repeat 2 --formation-task
```

Travel is a separate comparison with no injected replacement. Do not conflate the no-replacement arm with the earlier investigation or with an order buried before a contact.

```sh
python3 -B "$P/launch.py" "$D" march still --arms base guard --repeat 2 --formation-task
python3 -B "$P/launch.py" "$D" march --arms base guard --start 3 --repeat 6 --formation-task
python3 -B "$P/launch.py" "$D" march still --arms base guard --light --repeat 2 --formation-task
python3 -B "$P/launch.py" "$D" march --arms base guard --light --start 3 --repeat 2 --formation-task
python3 -B "$P/compare.py" "$D"/{march,still}-*.rpt
```

## Original observer spot check

The separate nine-mission verification used a clean `77d3fa4` with its original reader and launcher. From the current checkout the following reproduces its **injected scripts**. These are repeats. Keep them out of the 124 and out of the default-observer control below.

```sh
V=.hemttout/test/authority-original-spot
python3 -B "$P/launch.py" "$V" inventory prior --arms native --formation-task
python3 -B "$P/launch.py" "$V" objectives --arms base guard --repeat 2 --formation-task
python3 -B "$P/launch.py" "$V" recheck --arms guard --formation-task
python3 -B "$P/launch.py" "$V" forward --arms guard --start 2 --formation-task
python3 -B "$P/launch.py" "$V" alignment --arms guard --owner-hc --formation-task
python3 -B "$P/audit.py" --challenge "$V"/*.rpt
python3 -B "$P/summarize.py" "$V"/*.rpt
```

## Observation control

Run this [20-mission sensitivity check](../../movement_authority.md#observer-sensitivity) in its own directory. It omits the unsupported read and otherwise uses the same injected scripts as the corresponding first-series cases. It also exercises the current human recorder on two peers. The quick replay at the top uses this quieter setting too.

```sh
Q=.hemttout/test/authority-quiet
python3 -B "$P/launch.py" "$Q" cost --arms base --repeat 2
python3 -B "$P/launch.py" "$Q" orders twins --arms native
python3 -B "$P/launch.py" "$Q" objectives boundary --arms base guard
python3 -B "$P/launch.py" "$Q" objectives --arms base guard --owner-hc
python3 -B "$P/launch.py" "$Q" recheck forward --arms guard --start 2
python3 -B "$P/launch.py" "$Q" prior peers --arms base
python3 -B "$P/launch.py" "$Q" grace alignment --arms guard --repeat 2
python3 -B "$P/launch.py" "$Q" prior --arms base --owner-hc
python3 -B "$P/launch.py" "$Q" alignment --arms guard --owner-hc
python3 -B "$P/audit.py" --challenge "$Q"/*.rpt
python3 -B "$P/summarize.py" "$Q"/*.rpt
python3 -B "$P/manual.py" "$Q/peers-base-01.rpt"
```

## Reading and checking

```sh
python3 -B "$P/audit.py" --challenge "$D"/*.rpt
python3 -B docs/research/probes/records.py "$D"/*.rpt
python3 -B "$P/summarize.py" "$D"/*.rpt
python3 -B "$P/summarize.py" --csv "$D"/restore-*.rpt > "$D/restore.csv"
python3 -B "$P/manual.py" "$D/peers-base-01.rpt"
```

* [audit.py](audit.py) verifies each complete mission against this checkout, recomputes the injected-file hash including parameters and checks for duplicate runs, inconsistent addon digests, invalid setup and incomplete panels. `--challenge` exercises rejection on temporary altered copies of the first file. For the entire series add `--series` to require exactly the recorded set of 124 scene, build, cycle, observer and owner combinations. Leave it off for subsets and fresh reruns. The hash is for the injected bytes. The fixed harness supplies the rest of the packed mission. The hash allows comparison across runs. It provides no authentication.
* [evidence.py](evidence.py) uses the stock RPT parser and engine banner check with a local 1.26 bootstrap check. It checks server and HC build headers where applicable. Use the shared `records.py` **without** `--check-engine` only for diagnostics. Its loaded header validator intentionally requires 1.25. No historical helper or test assertion changes here.
* [summarize.py](summarize.py) groups by scene, arm and observer. The suffix `@hc` and the CSV field `ownerHC` mark the single-owner HC repeats. `--csv` accepts one scene at a time. It preserves per-trial results including keys for finding source rows. Keep unqualified ATTACK sites in the attempted denominator. The command prints their IDs outside CSV. [attack.py](attack.py) validates stimuli. [compare.py](compare.py) retains zero-qualified missions and matches site and cycle only if both arms qualified. Same-build comparisons use disjoint cycle pairs of the same parity, for example 1 with 3 and 2 with 4. A matched site can still select another actor. Compare `same_role` too.
* [peers.py](peers.py) checks both journals, identities and sequence numbers. For each transfer compare retained directions, stamp, subsequent turn and response to owner-local requests. `dx` and `east` in that CSV use positive for the **edited** direction, which flips on even cycles. In `remote`, `dx` is positive toward the original point. [manual.py](manual.py) checks a stable subject ID, consistent product and addon version and local sequence. It reads a single bounded capture per peer from the automated logs or the maintainer's RPTs.

### What each scene varies

| Scene | Source and check |
| --- | --- |
| `inventory` | [Callable signatures and observed callback types](inventory.sqf). For a secondary search follow the [read-only installation check](../../engine_builds/replay.md#identify-the-installation). See the command below for the search inside that shell. Treat binary strings as leads only. |
| `orders` | [46 groups](orders.sqf). Origin labels stay with the driver. `pre`, `post`, two further destination reads and consecutive engine frames. `planned` is first positive frame, −1 if absent. Identical goals may match before the new order was processed. |
| `twins` | [33 groups](twins.sqf). Compare the whole-roster projection in `rosterState`. `score` excludes five special lanes. Compare the command events strictly before the score frame. `review` marks a repeat without a visible clearing between the last two MOVEs. Score future directions with both plan and more than 10 m of physical change. |
| `restore` | [Paired controls](restore.sqf). Native point, self, nominal leader or no intervention. Loaded real 9 m cover with controlled hold expiry. `observed` and `control` include an attached outcome for a nonleader following the group leader. `spread` is maximum horizontal distance from group leader. `unknown` stays separate. Inspect `cmd`, especially for acting leaders. |
| `lend` | [Native side trips](lend.sqf). No Stop. Eight contexts times five methods. The CSV action `personal` means a side trip by doMove. `direct` and `planned` request the corresponding LEADER mode. |
| `boundary` | [Timing injection](boundary.sqf). Imports the launch branch's [helper](https://github.com/cedliang/bCombat/blob/23b407c/tools/test_harness/bcombat_test.VR/tests/cover_launch_helpers.sqf) into both disposable missions. Gate on an observed scheduled pre-issue opportunity. `began` is authoritative for the start log. An abandonment reason can also occur **after** launch. `peak` is eastward displacement from request. |
| `objectives` | [Waypoint changes](objectives.sqf), same scheduled helper, 19 m east. Ten histories each with untouched and cover groups. The launch observation reads the original stored point and route bit. `flag` compares active index, type, XY and radius between request and first travel, irrespective of objective dependence. An omitted issue has no such comparison. |
| `recheck`, `forward` | [Fourteen three-way comparisons](recheck.sqf), guard only. Each history has no offer, a shadow check and a veto arm. Only the last can convert a pass into a veto. The order predicate wrapper sees the final claim argument and handles only that call. The diagnostic restores both functions. `passed` is the original order comparison before remaining permissions. `flag` compares the active objective when the same self-led LP is aligned on either read. `flipped` compares the existing shared-route test. `equal` requires a known post-turn direction matching the control. `withRoster` also requires the same final commands and both parents for every member. `joint` restricts a comparison to histories where both treatment arms passed the original final check and the two flags agreed. Cycle 1 or 4 uses 19 m, 2 or 3 uses 8 m, with actors facing north. In `forward` only the test helper's point changes to 8 m north. Read the first logged method to distinguish a hop from fallback. A snap hop can also occur later. `peak` is always eastward displacement. |
| `unwrapped` | [No addon hooks](unwrapped.sqf). The [same 19 m offer](offer.sqf) as in the manual challenge. Compare script edits during submission, on the next frame, in a separately scheduled script or a second later. `priorIssued`, `claimed` and `last` are read just before the first edit. `delay` is milliseconds from that edit to the first movement log, negative if already logged. |
| `dispatch` | [Real dispatch and veto cost](dispatch.sqf). Imports the same setup and judge from `recheck` before adding eight three-way cases. Check radius, type, deletion, advancing or reusing the same point separately. CSV `stamp` is relative to submission, `clean` requires no reservation, task, stance record, hop or movement claim. Search pairs are request then hit. No synthetic damage. `alignedChanged` compares matching an active MOVE at a fixed point. |
| `alignment` | [Independent timing validation](alignment.sqf). Uses the `recheck` judge with the smaller rule on the guard, server or HC. No scheduled-probe helper. `offset` is frames between submission and edit. `check` is frames from edit to final order comparison, negative for earlier decisions and a dash for none. `aligned` records the initial match. `flag` identifies a change in that match for the same eligible plan. Read the `joint` subset as well as totals. |
| `grace` | [Arrival Stop](grace.sqf). A real 9 m cover hold. Issue directly from the completed hold log for offset 0, otherwise at frame +1 through +5. `clear` is the first NO CMD with a blank actor after the intervention marker, relative to the cover Stop frame. Keep the target and observed offsets separate. |
| `calibrate`, `prior`, `hidden`, `unwind` | [Shared engagement setup](fight.sqf), [calibration](calibrate.sqf) and [hidden-order challenge](hidden.sqf). Screen and distance sweep in calibration. `prior` and `unwind` set Stop before contact. `hidden` sets Stop after ATTACK except for bare cases. Odd cycles at 90 m and even at 430 m in `hidden` only. `revealed` means the particular west LP was sampled after withdrawal. Check `gained` and `layered` separately. `callback` and `emergence` time the first matching command callback and periodic read in seconds from insertion. |
| `masked` | [Actual launch under prior Stop and ATTACK](masked.sqf). Require confirmed assignment on entry, report assignment inside the gap independently, compare untreated inputs and 19 m cover. |
| `veiled` | [Moving with a pre-contact Stop](veiled.sqf). Explicit 27 `screen` rows for the 430 m sight screens, created outside the shared setup. Rotate treatment among sites using cycle. `farthest` is maximum separation from submission by 21 s. `firstStop` is the first post-withdrawal STOP sampled, relative to submission. `final` is from the fixed window through +38 s. `settled` measures displacement over the last 20 polls. |
| `march`, `still` | [No replacement](travel.sqf). The two site-selection endpoints must meet the speed and plan criteria with at least 0.5 s separation. Full or light observation. `arrival` counts holding or arrived by 21 s. `visit` is sampled within 2.2 m before the terminal log, `visit21` within the full window. `lost5` is an increase of at least 5 m from the running minimum before the log. `afterApproach` additionally requires a prior gain of 3 m. `matched5` resets the minimum when the reported point differs by over 0.25 m. `retryLogged` denotes at least one logged repeat. Further reassertions can go unlogged. `sameLeg` checks the two endpoint reads, `closing` is net gain toward the final point and `issuePlan` is distance at the first travel call. |
| `peers`, `remote` | [Round trip](peers.sqf) or [stable paired groups](remote.sqf), [transport](transport.sqf), [peer](peer.sqf), [remote cases](repnode.sqf) and the unchanged [event journal](../events/node.sqf). The launcher prepends the transport in memory. Only the disposable offline mission uses the existing spawn and acknowledgement transport. Never install probe RPC in a public mission. |
| `cost` | [Unscheduled loop timing](cost.sqf). Eight rotations in each of two missions. Compare raw elapsed time per call with the empty loop and retain timing quantisation. |

Inside the read-only shell, from `/arma3/server`, the candidate string search is

```sh
LC_ALL=C grep -aioE 'pathId|userStopped|lastPlan|planningModeWanted|commandCompleted|commandFailed|curatorWaypoint(Placed|Edited|Deleted)|CommandChanged|LeaderChanged|FormationChanged|PathCalculated|WaypointComplete' arma3server_x64 | sort -fu
```

[Common samples](common.sqf) are `[sample,key,phase,time,frame,state,waypoint,roster]`. The 27 state entries in order are command, plan mode, point, replan flag, ready, stopped, unit state, group leader index, formLeader index, formationLeader index, sorted formation indices, self leader flag, formation task, slot, assigned and attack target net IDs, forced speed, feature bits, position, velocity, move completion and failure, unit and group locality, behaviour, canMove and original group membership. Feature bits are MOVE, PATH, COVER, AUTOCOMBAT, TARGET, AUTOTARGET. Positions use VR horizontal metres. Times use mission seconds unless noted. The timing loop uses wall time. Rosters and actor indices are local to one group. Event rows include the immediate group view of every member. Sampled equality refers only to the listed projection at the observed instants.

## Validation and exceptions

* `native` loads neither CBA nor bCombat. `base` and `guard` load the named revision with CBA and the danger FSM. Harness and helpers stay on the release. The disposable server bootstrap omits the retired CQB-radar setting. Each arm removes the normal test settings file contents and the test-only init snapshot. Set degradation distance to −1 for loaded full detail. Scenario settings are in the files above, including no voluntary initiative or halt cover for the actual task challenges. The simulation ends with the mission. There is no global settings change on the host.
* An early inventory run exposed a launcher timeout-field error. A scheduled order pilot could skip the first frame. Both were superseded. Short engagement pilots and the screen sweep informed the stimulus. Early hidden-order passes without a distinct prior-Stop control do not contribute to the scored panels. A native HC repeat packed during extraction of the transport helper failed with missing setup functions. Its failed RPT was rejected. The replacement matched the committed overlay. The launcher now checks for in-batch edits before packing each mission. The 512-call timing pilot was too coarse for cheap reads.
* Use `grep -hc 'Formation Task No longer supported' "$D"/*.rpt` to see counts for the initial observer. Its wording escapes the shared reader’s “not supported” expression. In the 12 steady HC-owner runs there were also bursts of `Server: Object 4:… not found` within a second of the owner header. See the [scope of those measurements](../../movement_authority.md#observer-sensitivity). The shared diagnostics reader also shows stock startup messages on this installation, including offline Steam, missing ifconfig, animation loop differences, pre-mission `a3_characters_f`, empty settings, and occasional invalid pitch or local-update messages during HC transfers. Inspect context and the actual script verdict. Do not ignore new SQF errors, warnings, invalid stimuli, gaps or a failed mission. Separate ambient messages from script failures.
* The local executable, game image and CBA bundle matched the [build record](../../engine_builds/2.22.154089.md#installation-fingerprint). Release and guard addon PBO SHA-256 on this host were `19c6369cca3799f9d80d20159858eece0cf5f834ca2550e5d0d02a9355339c18` and `264bf29b3c634d491ef93eee121639b202a9a6ed1c8b65497b909855d03d3230`. Keep the commits and dependency versions fixed and check consistency within your own builds. Do not substitute one loaded build for another on the strength of `versionStr`.
* Keep generated RPTs, PBOs and CSVs out of Git. The report quotes representative records with run IDs. Replays have fresh IDs and stochastic outcomes. The task panels bypass cover selection. Only `dispatch` and `alignment` submit via the actual dispatcher in the waypoint tests. `restore` extends holds. It cannot estimate normal player exposure or general game performance.
