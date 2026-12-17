# Replay the position observations

[Report](../../position_value.md) · [Original observer](../cover_participation/observer.sqf) · [Testing skill](../../../../.agents/skills/bcombat-testing/SKILL.md)

## Read first

On the research checkout the ignored archive is `tmp/position_value/`. Open `results/index.html` locally. The slider shows the latest poll, with an independent simulation on each side except for the within-mission contrast. Try these views.

- Working edge, rotation 1, first Halt result and then 8 s. Rotation 8 shows the free actor losing protection.
- View closes and reopens, rotations 1 and 2, at 12.5 and 34.5 s. Compare actual eye to estimate, original fix age, local wall, current lines and error.
- Low barrier, at 14 s. Opposed AUTO, rotation 7, at 30–36 s.

From this checkout run the current readers against the preserved files. The recorded replay used Python 3.14.10. Set `a` to the extracted archive if it lives elsewhere. The archive integrity check runs from its root.

```sh
p=docs/research/probes/position_value
a=tmp/position_value
out=$(mktemp -d)
(cd "$a" && sha256sum --quiet --check SHA256SUMS)
PV_ARCHIVE="$a" python3 -B "$p/test_value.py" -v
python3 -B "$p/compare_value.py" "$a/runs" "$out/results" --html
python3 -B "$p/compare_value.py" "$a/sides" "$out/results/sides" --sides
diff -qr "$a/results" "$out/results"
```

[The reader](compare_value.py) checks the saved input bytes against the generated overlay, rotations, plan, digests, RPT verdicts, Linux build, isolation, sampled locality, timing, scores and event links. It rejects a missing partner or duplicate rotation. Exclude `pilots/`. An optional, separate recount of the [earlier study](../../cover_participation.md) uses checksummed tables from the original archive. Pass that archive root to `python3 -B "$p/prior.py" /path/to/cover_participation_research`. The ordinary task rows use the compare window for timeWall/timeDuel and the away window for ownerHidden/ownerTurn. Do not combine their clocks with this study.

## Generate new observations

Use a clean research checkout containing this probe on `3eaebab` gameplay and harness sources, the existing Docker image and the seeded server volume. The [launcher](launch_value.py) builds that Git ref and packs a separate mission via overrides. It uses the shared scheduler and a fresh network-disabled server with the game volume mounted read-only per mission. No HC, new addon controls, warm pool or test registry edits.

```sh
p=docs/research/probes/position_value
out=$(mktemp -d)
python3 -B "$p/launch_value.py" "$out/pilot" --arms off -j 1
python3 -B "$p/launch_value.py" "$out/main" --repeat 8 -j 4
python3 -B "$p/launch_value.py" "$out/mirror" --sides --arms off --repeat 4 -j 4
python3 -B "$p/compare_value.py" "$out/main" "$out/results" --html
python3 -B "$p/compare_value.py" "$out/mirror" "$out/results/sides" --sides
```

The original main batch `pv3c1e23fe59` used clean probe `10aade0`. The independent mirrored batch `pv2fa0aaa820` used `fbe4b2b` with untracked offline readers and viewer files. The latter launcher regenerates both overlays exactly. Both mounted gameplay PBO SHA-256 `25a651b3628ff93a8e9a84340a308f9836286425d7a158ffc052ea0b18edd42c`. Each batch has its own `plan.json`, overlay inputs, RPTs with metadata, and `index.json`. Later runs can vary in acquisition, timing, activity, and landing.

## Scene and interpretation

The usual [participation setup](../cover_participation/scene.sqf) supplies VR lanes 3.05 km apart. Separate groups, one rifleman and one stationary upright opponent per lane. [Passive preparation](../../../../tools/test_harness/bcombat_test.VR/bench/helpers.sqf) keeps weapons, disables damage, fleeing and AUTOCOMBAT, and sets COMBAT with BLUE. Full detail, ordinary hearing, reveal and initiative enabled. No scripted knowledge or forced target. At zero the test actors receive YELLOW and PATH except where stated. The [scenario overlay](scene.sqf) modifies the original pressure clock. The outer panel names still say pressure and pressureOff.

- The near wall is `Land_CncWall4_F`. Initial positions in metres east and north relative to it are (2.83, −6.35) for the edge and (1.80, −6.35) for the inner mark and group report. The inner wall appears at zero. The group member is screened from spawn with a witness at (9, −6.35). Both remain PATH locked and BLUE. The witness cannot fire. The exposed BLUE soldier starts at (6, −2.65) beside stone. The low AUTO case starts at (0, −6.80) with an H-barrier lowered 0.23 m introduced at zero.
- Opponents start at (0, 75). Only opposed and auto switch their opponents to YELLOW at 12 s and stop their fire at 34 s. Turn jumps to (−18, 70) then (8, 70) at the same two changes. Shutter has PATH locked, adds a second concrete wall at (0, 71) between changes, and moves its opponent to (−18, 70) at 28 s only in rotations 2, 3, 6, 7. Opponents are deleted at 44 s. A Move at 49 s to local y = −20 tests the next 19 s. The locked report member also receives this Move, so exclude that lane from progress. The shutter lane receives none.
- The four mirrored missions use only stationary PATH-locked actors at the concrete wall. All walls appear at zero after acquisition. All actors have MIDDLE except the AUTO duplicate at +2.83. No return fire, shutter, bearing change or Move. Each mission reverses or rotates the lane layout. Count missions as independent repetitions, with dependent lanes and multiple readings per soldier.
- [Perception](read.sqf) reads the current nearest enemy at polls and local primary events, the caller’s target at searches. Missing anchors remain unknown. Distances of −1 mean no hard obstruction. Ages of −1 mean no positive clock. The extra low and high rays, five body rays, VIEW and nominal stance tests are instrumentation. Production need not pay for all of them. [Local observer](observer.sqf) restricts the true line to its last 8 m only to diagnose the remote shutter. Never feed that measurement into a choice.

Join tables by run and actor ID. `searches.csv` follows the actual Halt caller through return. Search and observer readings were simultaneous in 51/55 cases and 0.033 s apart in four. `term_*` columns retain the nine returned score components. No candidate means blank score. The ordinary proximity check and other guards stay intact. `checks.csv` uses the first poll from 4, 11.5, 12.5, 20, 30, 34.5 and 37.5 s. The three-second history excludes that timestamp. `recentView` counts any qualifying earlier poll. `recentApertureShots` counts earlier primary issues with both fix and clear eye. Both use the current target ID and 0.30 m position radius. The six-second follow-up stops at removal or first observed departure beyond 0.30 m. `newJoint` additionally requires a newer personal stamp. `nextScreenHits` counts linked events issued strictly inside that interval within 0.30 m. These are diagnostic intervals, without any proposed timer. `nextJoint` credits joint observations within the interval up to departure. `here` is follow-up time before that departure. `observer*` fields, true-mask data and linked outcomes are for evaluation.

In `windows.csv` use one phase at a time. The `all` phase ends at removal. `before`, `middle` and `later` split at the actual 12 and 34 s changes. See the [inherited measurements](../cover_participation/README.md#reading-the-measurements). `comparisons.csv` pairs by rotation, with differences off minus on. `actors.csv` includes the first request, first hold of any origin, movement and order follow-up. Match the trigger in `owners.csv` before attributing a hold to an earlier request. `activity.csv` separates engine target matches from ATTACK commands, dates the first standing peek and subsequent crouch, and follows the first suppression maximum for up to six seconds. Skip zero peaks. `shots.csv` records local primary issues with concurrent evidence, counting duplicate registrations once. `owners.csv` gives cover transitions. `missions.csv` records sampling cost and identity.

Polls targeted 10 Hz. Maximum gap was 0.134 s. Mean polling time per nine-lane sweep was 1.93 ms main and 1.71 ms mirrored, excluding event and search probes. This measures the instrumented observer on a shared host. It cannot estimate the cost of a production decision. No skipped or failed measured missions and no harness-detected script errors or warnings. All logs had the [allowlisted Linux startup warning](../../../../tools/run_tests.py) for `a3_characters_f`. The two calibration missions predate final wiring and remain separately archived. The older 24-test reader suite had one source guard failure against v1.27.1 and one incomplete-export failure. All 24 passed on the complete `30a7379` inputs. No historical hook ran in the new missions.
