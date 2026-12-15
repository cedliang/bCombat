# Reachable outdoor cover

[Findings](../../reachable_cover.md) · [Research queue](../../README.md)

These opt-in missions run on fresh Linux dedicated servers. The selector runs in a disposable mission or, for the standard benchmarks, an additional local PBO. Movement runs through the v1.26 task, including its own checks and releases. No default suite registration or public setting changes. Use the seeded server with CBA as described below.

## Pins

Use full history with the delivery branch checked out and the [test prerequisites](../../../../.agents/skills/bcombat-testing/SKILL.md). This study used Python 3.14.10 (standard library), HEMTT 1.22.0, the existing Docker image and seeded volume, Arma 3 2.22.154089 Stable Linux x64 and CBA 3.20.0.261124. The launcher mounts the game seed read-only and disables container networking. It refuses changed harness, addon and shared probe inputs.

- **Environment** on the study host used Docker image `ghcr.io/brettmayson/arma3server/arma3server:latest`, local image ID `sha256:9eaf989c200df82dc316cae3ac416f01ef0ad721ac44e13d23dd341cd5076d41`, and stock volume `bcombat_arma3_test`. The tag can move. Check the actual engine, CBA and image on replay and separate different environments. The harness mission tree SHA-256 was `683172bd9a89e73eabc25700d91af44c47b1fa42b6190f40fb2e72de6b720b04`.
- **Gameplay** comes from the harness Git builder at `9ad144b48a22e056dc0c54e07a79a71dbecd2601`, even when the checkout is newer. Verify the version banner, mod tree and PBO hashes in every run. The observed build was `445da94faaaf3f3ae8f332da91d2e590fa25884e37068887073ed508775e4f5d` with main PBO `19c6369cca3799f9d80d20159858eece0cf5f834ca2550e5d0d02a9355339c18`.
- **Harness** and benchmark source come from `80981489783ef70dcf991b51c2dc90b2c79fa459`. Use this harness, including the current A/B builder signature, in each fixture checkout. The historical [cover movement replay](../cover_freeze/README.md) requires its own pins and validation. This launcher borrows its fixed sites, sweep and stream from the unchanged files on 8098148. Its generated bootstrap omits the retired CQB setting. The reader explicitly verifies v1.26.
- **Fixture** revisions below are commits on the research branch. Each is sufficient to launch its indicated comparisons. For the original source and matching digests use a separate checkout for each. Read the saved logs with the delivery tip. A fresh run has new process IDs, times and packed mission hashes. Keep different fixture versions separate.

```sh
p=docs/research/probes/reachable_cover
root=$(git worktree list --porcelain | sed -n '1s/^worktree //p')
mkdir -p "$root/tmp/reachable_cover_research"
out=$(mktemp -d "$root/tmp/reachable_cover_research/replay.XXXXXXXX")
repo=$(pwd)
hemtt check && hemtt build --no-bin
python3 tools/run_tests.py self-test
python3 -B tools/test_analyze_benchmarks.py
python3 -B "$p/test_readout.py"
python3 tools/run_tests.py --hc -j auto --save-log "$out/control.rpt"
```

Use an idle host for timing work. Use a fresh output path for each series. To keep the research worktrees and raw evidence separate, the examples below use the following shell function from the delivery checkout.

```sh
fixture_checkout() {
    git worktree add --detach "$out/checkout-$1" "$1"
}
```

Run each command below from the delivery checkout, in a single shell with the variables above. Use one calibration server first. The `-j` option here groups fresh servers, never successive missions in one game process. With less RAM or CPU, reduce concurrency, record the change and keep timings serial. Each call uses a new batch UUID. Keep outputs from any retry separate.

## Geometry and separation

```sh
for id in 33a24bb c5e8d9e f7fda78 a43b3fc 36b9b13
do
    fixture_checkout "$id" || exit 1
done

run_reachable() {
    fixture=$1
    series=$2
    shift 2
    (cd "$out/checkout-$fixture" && python3 -B "$p/launch.py" "$out/$series" "$@")
}

run_reachable 33a24bb pilot course
run_reachable 33a24bb primary course --repeat 18 -j 6
run_reachable 33a24bb primary course --repeat 18 -j 6 --world Altis
for world in Altis VR
do
    run_reachable 33a24bb light course --world "$world" --light --repeat 18 --arms D C B A -j 9
done

run_reachable c5e8d9e separation course --arms D E F H --repeat 18 -j 6
for panel in concrete stone
do
    run_reachable c5e8d9e separation "$panel" --arms D E F H --repeat 6 -j 6
done
for panel in stone concrete
do
    run_reachable c5e8d9e separation "$panel" --world Altis --arms D E F H --repeat 6 -j 6
done
run_reachable c5e8d9e separation course --world Altis --arms D E F H --repeat 18 -j 6

run_reachable f7fda78 bounded course --world Altis --repeat 18 -j 6 --arms I G K S
for panel in stone concrete
do
    run_reachable f7fda78 bounded "$panel" --world Altis --repeat 6 -j 6 --arms I G K S
done
for panel in concrete stone
do
    run_reachable f7fda78 bounded "$panel" --repeat 6 -j 6 --arms I G K S
done
run_reachable f7fda78 bounded course --repeat 18 -j 6 --arms I G K S
```

`design.py` defines each assignment, the arm order, site rotation and sign. `course` covers the 18 combinations of three crossing distances, three wall offsets and two faces from the older shifted course, each in two directions per map. `concrete` and `stone` fix 6 m and use three bearings, two faces and two directions. A server has two sets of four alternatives, each set sharing one shape, plus a repeat of the first arm at another site. In this panel negative indices are original candidates relative to the end of the original list, additions start at zero and −100 means no index recorded. `--light` keeps the outer observers and suppresses the inner diagnostics. It also uses the original outdoor function for A.

| Arm | Difference |
| --- | --- |
| A, B | Release, then remove the approach bonus on qualifying obstruction only |
| C, D | Checked historical additions and landing credit, without and with B |
| E, F, H | D separately without extra credit, without the 0.50 m test, or with the two credits sharing the existing maximum |
| I | B using the last metre box query alone |
| G, K | Three additions on one object, estimated margin and capped credit, without and with one final verification |
| S | D with the second deep proposal changed to the complementary 0.90 m depth |

`overlay.py` checks the exact stock function, inserts `rank.sqf`, then `reduce.sqf` before discarding same-object rivals. `install.sqf` limits treatment to incoming pools and adjusts the bound only for arms that can exceed it. Only the decision overlay changes scoring. `observe.sqf` records the overall options, the application result, dispatch probes and owner events. A cached response or an early exit may have no new comparison. Never identify an assignment by its last observed choice.

## Serial cost

Check unrelated host work before the run, for example with `docker stats --no-stream`, `ps -eo comm,pcpu --sort=-pcpu`, `cat /proc/loadavg` and `vmstat 1 4`. Use one worker for these measurements with no concurrent comparisons. The survey is optional and does not change the checked-in sites.

```sh
run_reachable f7fda78 survey survey --world Altis
for panel in costWall costTown costDense costStay costOpen
do
    world=VR
    if [ "$panel" = costTown ]; then world=Altis; fi
    run_reachable a43b3fc timing "$panel" --world "$world" --light --repeat 4 --arms A B C D I G K
done
for panel in costOpen costStay costDense costTown costWall
do
    world=VR
    if [ "$panel" = costTown ]; then world=Altis; fi
    run_reachable a43b3fc timing "$panel" --world "$world" --repeat 4 --arms A B C D I G K
done
```

On this 12-thread host accept one harness slot, at most 2.5 initial one-minute load and at most 16% busy across logical CPUs for a worker's recorded window. This applies to the cost panels and real town bursts. Keep an excluded batch intact outside the measured input folder. Rerun just the affected rotation with the same flags and arm order using `--start N --repeat 1` after rechecking the host. Record any different hardware criteria before measuring. The study replaced one plain finalCost town rotation this way.

The main timing is around four complete fresh decisions in one unscheduled callback. The next callback measures elapsed wall time from entry separately. The second series instruments 19 functions and counts additional points, generation, object reductions and margins. The A control uses unwrapped selection in the plain run. In the diagnostic run its original outdoor function bypasses the added generation counter. A zero in that particular counter does not imply zero stock points. No controller dispatch occurs in these missions.

## Generality and admission

```sh
run_reachable 36b9b13 inventory models
for panel in materials bearings
do
    run_reachable 36b9b13 stress "$panel" --arms A G K S --repeat 12 -j 6
done
for world in VR Altis
do
    run_reachable 36b9b13 stress obstruction --world "$world" --arms A G K S --repeat 8 -j 4
done
for panel in bearings materials
do
    run_reachable 36b9b13 stress "$panel" --world Altis --arms A G K S --repeat 12 -j 6
done

run_reachable 36b9b13 admissions controls --arms A G K D --repeat 16 -j 4
run_reachable 36b9b13 admissions stay --arms A G K D --repeat 8 -j 4
run_reachable 36b9b13 admissions detour --no-hops --arms A B D G --repeat 12 -j 4
run_reachable 36b9b13 admissions group --arms A G K S --repeat 12 -j 4

# On an idle host again
run_reachable 36b9b13 simultaneous townBurst --world Altis --light --arms A G K D --repeat 16
```

`materials` and `bearings` share six models. Their sweep observes a wider band than the original, including both sides of the thick barrier. `obstruction` includes stationary people and additional walls. The second ray ignores people. `subjects.sqf` bypasses trigger timing by making an incoming adapter request to every subject in one frame. The request, actual task admission, first movement command, first displacement and independent protection are separate observations. Subjects are passive for this control. In the group and town scenarios the contact becomes captive at 14 s and monitoring continues to 40 s or 32 s respectively.

The reference uses a clone of the same perceived state, with no admission. `stock` retains the normal quota. `price` measures all retained routes. `old` also retains positive original outdoor alternatives. `estimate` and `confirm` correspond to G and K. `slots` measures all alternatives on the expanded object and retains the other objects’ original alternatives as well. `objects` allows each eligible object to expand, then `verify` also requires an actual dry plan and its final-leg margin on every estimated addition. It still uses the stock collection limits and existing acceptance tests. These are diagnostics, never fallback destinations issued after the comparison.

## Moving formations and follow-ups

Four independent advances are observed at 4 Hz. The diagnostic series replays the other selector in the same frame before the winner is applied. `streetAA` assigns release logic to every unit. `--light` omits the second solve. `streetDamage` permits normal damage. No site drops out when a soldier dies, a reaction never happens or little movement occurs.

```sh
for spec in 'streetAA --light' 'street' 'streetDamage' 'streetAA' 'streetDamage --light' 'street --light'
do
    case "$spec" in
        *' --light') run_reachable 36b9b13 field "${spec% *}" --light --world Altis --repeat 4 -j 4 ;;
        *) run_reachable 36b9b13 field "$spec" --world Altis --repeat 4 -j 4 ;;
    esac
done
for spec in 'street --light' 'streetDamage --light' 'streetAA' 'streetDamage' 'street' 'streetAA --light'
do
    case "$spec" in
        *' --light') run_reachable 36b9b13 field "${spec% *}" --light --world Altis --start 5 --repeat 4 -j 4 ;;
        *) run_reachable 36b9b13 field "$spec" --world Altis --start 5 --repeat 4 -j 4 ;;
    esac
done

fixture_checkout 9733a5c
for panel in concrete stone course materials bearings obstruction
do
    case "$panel" in
        course) n=18 ;;
        concrete|stone) n=6 ;;
        obstruction) n=8 ;;
        *) n=12 ;;
    esac
    jobs=6
    if [ "$panel" = obstruction ]; then jobs=4; fi
    run_reachable 9733a5c margins "$panel" --arms G N M P --repeat "$n" -j "$jobs"
done
for panel in obstruction bearings materials course stone concrete
do
    case "$panel" in
        course) n=18 ;;
        concrete|stone) n=6 ;;
        obstruction) n=8 ;;
        *) n=12 ;;
    esac
    jobs=6
    if [ "$panel" = obstruction ]; then jobs=4; fi
    run_reachable 9733a5c margins "$panel" --world Altis --arms G N M P --repeat "$n" -j "$jobs"
done
for panel in refPair refWall refDense
do
    run_reachable 9733a5c referenceFixed "$panel" --repeat 4 -j 4
done
run_reachable 9733a5c referenceFixed refTown --world Altis --repeat 4 -j 4
for panel in streetCheck streetCheckDamage
do
    run_reachable 9733a5c confirmation "$panel" --world Altis --repeat 8 -j 4
done
run_reachable 9733a5c extraGroups groupReverse --arms A G K S --repeat 12 -j 4
run_reachable 9733a5c extraGroups groupWide --arms A G M K --repeat 8 -j 4
run_reachable 9733a5c extraGroups smokeEmpty --arms A G K S --repeat 4 -j 4
run_reachable 9733a5c extraGroups smokeTurn --arms A G K S --repeat 8 -j 4
```

Use **9733a5c** for every reference scene. The earlier `36b9b13` diagnostic reset the object allowance after one use, even on the larger budget. The current reader requires explicit expansion counts and the two-object control. Ignore the old reference series. The real one-object comparisons at `36b9b13` used the intended budget.

The follow-up arms each change one component of G. N leaves the old approach credit in place. M uses a 0.30 m margin. P tops up only to four points and preserves a higher existing approach bonus. `groupReverse` reverses the order subjects enter the adapter. `groupWide` starts the followers 3.50 m either side of the leader. The smoke fixtures borrow the scripted load and single close pass from the stock smoke benchmark. One has a known contact in the open. The other has a short barrier to the side. Their 20 s records distinguish an available smoke option, the chosen action, an accepted move or throw and an actual smoke release. `streetCheck` and its damage counterpart compare G with K, including every promoted local point even when another object wins.

## Standard benchmark review

Run the focused test outside the timing window. `benchmark.py` calls the stock `ab` subcommand with the standard scenario filter, repeats, packer, scheduler and verdict checks. It copies the pinned mod into a new output directory and packs a separate Extended PostInit research patch for the local side. This sets G as the treatment for incoming pools and records its body digest. The standard `--no-build` label marks that side's source as unknown to the harness. The separate `identity.json`, `research/` sources, unchanged main PBO digest, mounted mod digest and log marker identify it. The script checks the marker exactly once on each local worker and never on a release worker. It cannot prove that every scenario actually reached an eligible object.

```sh
(cd "$out/checkout-36b9b13" && python3 -B "$p/benchmark.py" "$out/abStudy" --order all --repeat 4 -j 8)
```

The output lists `Review aa`, `Review forward` and `Review reverse` with the respective run paths. Keep each complete directory. For fresh output the code below recovers the newly assigned run IDs from the saved individual reviews.

```sh
review_run() {
    python3 -B -c 'import json,sys; print(json.load(open(sys.argv[1]))["runs"][0]["id"])' "$out/abStudy/$1.json"
}
ab="$out/abStudy/ab"
aa=$(review_run aa)
forward=$(review_run forward)
reverse=$(review_run reverse)
python3 -B tools/analyze_benchmarks.py "$ab/$forward" "$ab/$reverse" \
  --baseline 9ad144b --noise "$ab/$aa" --report "$out/combined.md" --json "$out/combined.json"
```

The combined comparison uses candidate minus v1.26 whatever the original order. The [review guide](../../../../tools/benchmark_analysis.md) describes the availability counts and weighting. No research scenario is registered in the default suite.

For the two stock scenarios with opposite progress changes, a separate counter checks whether any additional point reached the local shortlist. This diagnostic first checks the uninstrumented G selector digest, then adds counters and a log after the comparison. Use a clean `36b9b13` worktree. These runs have a different local PBO and a single benchmark each. Do not pool their deltas with the main study.

```sh
python3 -B "$p/ab_activity.py" "$out/checkout-36b9b13" "$out/activityAttack" attack_red_damage --repeat 4 -j 8
python3 -B "$p/ab_activity.py" "$out/checkout-36b9b13" "$out/activityAdvance" advance_normal_damage --repeat 4 -j 8
python3 -B "$p/ab_activity.py" "$out/checkout-36b9b13" "$out/activityPositive" positive
```

The last command inserts the same instrumented body into a one-mission positive control with assigned profiles A, G, K and I. It checks that a known opportunity produces all four stages, expansion, local promotion, competitive offer and overall winner. Keep it outside the measured catalog. The two benchmark runs measure uptake in separate executions and cannot reconstruct a historical run's exact decisions. The positive control and the counting builds should print the same instrumented body digest. Compare the control with the `marker` in each counting build's `identity.json`.

## Checking one exposed end

Fixture `3dd4d58`. J adds one 0.40 m inflated box test across the projected end to G, only on its locally winning addition. It reuses the stock obstacle query. The person, terrain and turn checks remain with the executor. `streetGate` compares J with K. `lots` compares J with A on a VR advance with two isolated obstacles, the first near the formation and a second on the opposite side ahead. The AA variant uses A on both sides. All names designate research missions, never default suite tests.

```sh
fixture_checkout 3dd4d58
run_reachable 3dd4d58 ends course --repeat 18 --arms A G J K -j 6
for world in VR Altis
do
    run_reachable 3dd4d58 ends obstruction --world "$world" --repeat 8 --arms A G J K -j 4
done
for panel in materials bearings
do
    run_reachable 3dd4d58 ends "$panel" --world Altis --repeat 12 --arms A G J K -j 6
done
run_reachable 3dd4d58 ends course --world Altis --repeat 18 --arms A G J K -j 6
for panel in streetGate streetGateDamage
do
    run_reachable 3dd4d58 gate "$panel" --world Altis --repeat 8 -j 4
done
fixture_checkout 7415479
run_reachable 7415479 openVerified lotsAA --repeat 8 -j 8
run_reachable 7415479 openVerified lots --repeat 8 -j 8
run_reachable 7415479 openVerified lots --light --repeat 8 -j 8
run_reachable 7415479 openVerified lotsAA --light --repeat 8 -j 8

# One worker again, after unrelated jobs finish
run_reachable 3dd4d58 gateBursts townBurst --world Altis --light --arms A J K S --repeat 16
for panel in costWall costTown costDense costStay
do
    world=VR
    if [ "$panel" = costTown ]; then world=Altis; fi
    run_reachable 3dd4d58 finalCost "$panel" --world "$world" --light --arms A G K S M J N P E F H D --repeat 4
done
run_reachable 3dd4d58 finalCost costWall --arms A G K S M J N P E F H D --repeat 2
run_reachable 3dd4d58 finalCost costTown --world Altis --arms A G K S M J N P E F H D --repeat 2
```

Use **7415479** for the VR formation panels. It labels records emitted after the final observation during cleanup as separate `postField` data. All measured shots must balance at the cutoff. An earlier run had extra records after observation and failed that check. Preserve rejected records separately. No ranking rule differs between the two revisions.

## Validation and readout

Use the **delivery tip** reader from `$repo`. If running a subset, name only completed series. A mission includes a JSON header and the complete captured RPT. Each batch has `plan.json`, its own source copy, `load.json` and `index.json` with the original verdict and digest. No completed reader output is overwritten. Never mark a failed mission good in the index. Keep a rejected batch separately, fix the setup, and collect replacements in a new directory. Do not drop individual lanes. Log a missed cue, no move, failed admission or failed landing as an outcome.

```sh
cd "$repo"
results="$out/results"
mkdir "$results"
python3 -B "$p/catalog.py" "$out/catalog.csv" \
  "$out/primary" "$out/light" "$out/separation" "$out/bounded" "$out/timing" \
  "$out/stress" "$out/referenceFixed" "$out/admissions" "$out/field" \
  "$out/margins" "$out/confirmation" "$out/extraGroups" "$out/simultaneous" \
  "$out/ends" "$out/gate" "$out/openVerified" "$out/gateBursts" "$out/finalCost"

for name in primary light separation bounded stress margins ends
do
    python3 -B "$p/measure.py" "$results/$name" "$out/$name"
done
for name in admissions extraGroups simultaneous gateBursts
do
    python3 -B "$p/read_burst.py" "$results/$name" "$out/$name"
done
for name in field confirmation gate openVerified
do
    python3 -B "$p/read_street.py" "$results/$name" "$out/$name"
done
for name in timing finalCost
do
    python3 -B "$p/profile_cost.py" "$results/$name" "$out/$name"
done
python3 -B "$p/read_reference.py" "$results/referenceFixed" "$out/referenceFixed"
python3 -B "$p/retention.py" "$results/retention.csv" "$out/admissions" "$out/extraGroups"
python3 -B "$p/review.py" "$results"
```

- `catalog.py` checks RPT digests, saved inputs against their recorded Git revision, planned versus actual missions, pinned build and harness, exact engine and CBA banners, and a single image and mod identity. Review counts as well. The catalog can only see the directories supplied. It needs the historical fixture commits in local Git. Keep the published branch history available even if applying the documentation separately.
- `lanes.csv` retains proposals and distinct outcomes. Counts before owner events describe the **first** decision. Scored originals can be restored after a rejected estimate. A recorded discount is a trial adjustment and need not survive that fallback. `pairs.csv` and `contrasts.csv` compare matched layouts by fresh mission. The ninth lane is a separate control. A positive contrast favours the second named arm on sustained screening. `response` measures physical displacement of 0.40 m. Selection and command times have their own columns.
- `subjects.csv` separates application, the first method, report, release and screening. `body` concerns screening anywhere immediately before 14 s. `sustain` and `final` require a new cover point and do not measure Stay or Continue. Use `priorMet` for the existing Move. Read group `pairs.csv` for distinct horizontal close approaches on the 10 Hz grid. Whole-window per-actor minima include rejoining.
- `retention.csv` rechecks the two original-spacing group panels at the first sample following a timeout. It distinguishes screening outside 2.2 m from first screened proximity strictly after release. It uses the common pre-withdrawal window of 14 s.
- `decisions.csv` records the actual and optional alternative choice. `newOffered` counts only the additional points that survive to become **finalists**. An empty change field means no replay. `requests.csv` separates a movement request from a comparison and distinguishes the first associated task outcome from release. Intervening soldiers can count as a screen at 4 Hz. Use `completed` on decisions or filter requests by `observed` for fully observed 11 s windows. `teams.csv` and `pairs.csv` keep every lane, deaths and within-mission differences. The A/A split uses the same site labels as the active comparison.
- `batches.csv` preserves timers, wins, operations and interval samples. Use `missions.csv` for paired costs and `summary.csv` for the distribution. The load guard is specific to the timing host. Independently verify host state on replay. Observed wall costs are not portable performance promises.
- `comparisons.csv` lists same-snapshot score and goal differences for the small exhaustive reference. The RPT retains the underlying options, number of attempts and expansion coordinates. Do not count repeated choices as independent behavioural successes.
