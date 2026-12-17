# Replaying cover departures

[Report](../../cover_departures.md) · [Testing guide](../../../../tools/AGENTS.md) · [Previous participation observer](../cover_participation/observer.sqf) · [Earlier return journal](../cover_return/return_watch.sqf)

Use the study commit with `addons`, `.hemtt`, `tools` and the shared [research bootstrap](../server.sqf) unchanged from `3eaebabf35f6451e9c6952ce1af2e0ab9770319b`. The launcher takes a Git build of that exact revision and pins the [released PBO](../../../plans/cover_cohesion.md#package). Nothing is installed into the normal test mission or addon. Historical pilot logs require the raw reader only.

## Offline

The handoff root was `tmp/cover_departures` in the study checkout. Keep the run directories intact if moving it. Open `index.html` locally for thirteen selected traces. Select a run and actor and drag the time slider. Each button jumps to the first sample at or after its event. Use the exact RPT order for events in the same frame. E0, E1 and E2 are the left, centre and right opponents. Concatenated indices are sets, so `02` means both flanks. There is no observer geometry after withdrawal. Commands can still settle later.

From the repository root, set `D` to the archived evidence and leave the output in a separate directory. Python 3.14, standard library only. The saved RPT includes a JSON metadata line followed by the original server output.

```sh
P=docs/research/probes/cover_departures
D=tmp/cover_departures
T=$(mktemp -d)
(cd "$D" && sha256sum --check --quiet SHA256SUMS)
python3 -B "$P/measure.py" "$T/main" "$D"/main/*
python3 -B "$P/measure.py" "$T/control" "$D"/control/*
diff -ru "$D/tables" "$T/main"
diff -ru "$D/controls" "$T/control"
A=$D/main/a17c02bb861a/a17c02bb861a
B=$D/main/a735ef35b133/a735ef35b133
python3 -B "$P/view.py" "$T/index.html" \
  "$A-10.rpt,0,40.38" "$A-10.rpt,6,44" "$A-10.rpt,8,41" "$A-13.rpt,3,22.5" \
  "$A-8.rpt,0,35.12" "$A-14.rpt,9,47.46" "$A-2.rpt,2,29.4" "$A-5.rpt,0,71.5" \
  "$B-5.rpt,5,13.25" "$A-13.rpt,5,56.49" "$B-15.rpt,2,8.5" "$A-3.rpt,10,7.76" \
  "$D/control/03de736c4248/03de736c4248-1.rpt,0,72"
cmp "$D/index.html" "$T/index.html"
```

## Live

Run on Linux with the repository’s seeded volume, local Docker image and HEMTT. Use the [testing skill](../../../../.agents/skills/bcombat-testing/SKILL.md) for prerequisites. One fresh server per 105 s mission, shared admission scheduler, no clients, read-only game volume, no network. Each invocation creates a unique subdirectory. Use a single worker to start. The recorded repeats used five after calibration. Do not mix pilots or controls into the main tables. Every run has a new ID and independent combat timing.

```sh
hemtt check && hemtt build --no-bin
python3 tools/run_tests.py self-test
P=docs/research/probes/cover_departures
D=$(mktemp -d)
python3 -B "$P/launch.py" "$D/pilot" free
python3 -B "$P/launch.py" "$D/main" free route script --repeat 5 -j 5 --opening
python3 -B "$P/launch.py" "$D/main" free route script --repeat 5 -j 5
python3 -B "$P/launch.py" "$D/control" script --repeat 5 -j 5 --opening --no-cover
python3 -B "$P/launch.py" "$D/control" script --repeat 5 -j 5 --no-cover
python3 -B "$P/measure.py" "$D/tables" "$D"/main/*
python3 -B "$P/measure.py" "$D/controls" "$D"/control/*
```

The [scene](probe.sqf) reuses the four stone wall offsets from [the patrol field](../cover_policy/policy_field.sqf), extends the squad to twelve and adds four H-barriers and two concrete walls. `--opening` changes just the four barrier elevations from +0.06 m to −0.38, −0.46, −0.16 and −0.23 m respectively. Opponents are individual east groups, free to aim and change posture. No reveals or assigned targets are injected. A north point is 510 m from the base. The turn is 400 m west and 55 m north of the base. The private `doMove` is 300 m east and 55 m south. Send the first follower with an owned STOP, otherwise soldier 1. The latter rule applied to the cover-disabled control. The control changes `bcombat_allow_cover` through a disposable mission overlay and restores it on completion.

[Observation](observe.sqf) wraps the production calls and passes through their results. The server samples the group in one frame and buffers the journal until the end. No decision receives any measured view or true opponent position. The median full roster poll in the main fights took about 4 ms and the maximum about 12 ms on a shared host. Event callbacks add work outside that figure. The largest sampling gap was 0.271 s. Treat apparent timings and incidence as instrumented. No same-scene low-overhead control was run.

### Identity and exclusions

All runs reported Arma 3 2.22.154089 Stable Linux x64, CBA 3.20.0.261124, bCombat 1.27.1. The harness checkout showed uncommitted probe work. The stock mission tree and original addon were unchanged. [The launcher](launch.py) stores the exact overlay inputs, including the CBA settings and description changes from [the participation launcher](../cover_participation/study.py). `plan.json` pins each run, role, per-mission parameters and packed mission hash. Packing includes filesystem and current timestamps. Compare source and overlay hashes across replays. `index.json` pins each log and any error. The main and control overlays differ only by the cover switch.

| Recorded input | SHA-256 |
| --- | --- |
| Mounted mod tree | `53353b115931815b62d7679452e21937d38f3279ded00b10da1938d87b7dfcda` |
| Main PBO | `25a651b3628ff93a8e9a84340a308f9836286425d7a158ffc052ea0b18edd42c` |
| Stock mission | `b9dfec685509be939ce121f9ab771d6b9e50b0646a5fad84c4ab5980fe7279d9` |
| Main overlay before parameters | `e1343ce10c603fbde22c6a30f07020f74fdecc12b32f4e09c2ef4ff602a38429` |
| Control overlay before parameters | `5b648617e3bc04bd1dbd07d5e5b970566ba6925631acf1aa0dc07dc2a59f1b53` |

The no-contact pilot `4e03f59572b0` had denser walls and 165 m opponents. Three calibrations `03057033607f` exchanged fire at 120 m. Scheduled owner callbacks sometimes began one frame before a poll and finished after it, producing nine journal inversions. The main observer records the event atomically. All four development missions passed harness checks but were excluded from the comparison. The historical overlays are preserved in their `inputs` directories. Use `launch.validate(path)` to inspect them without assuming the current schema.

## How to count

[Journal reader](journal.py) checks metadata, log hash, script diagnostics, shot serials, locality, timing, exchange and sample completeness. [Tables](measure.py) verify the archived fixture against the replay checkout. Join on run and soldier `i`. Times are seconds after initial orders. The same simulation time can contain multiple decisions, so process raw events in journal order. Treat repeated actors within a mission as dependent. All distances are horizontal. An empty numeric field means unobserved or inapplicable. Direction columns use the same sets as the viewer. Read those columns as strings.

- **actors.csv** covers every original soldier. Timed fields integrate a left-hand observation to the next sample, clipped to the window. `stillOpen` requires speed below 0.5 m/s and at least one opponent with no obstruction on any of the three torso rays. The distance to slot and native formation parents are separate from ownership. The endpoint is the 105 s observation.
- **holds.csv** follows each holding event to the first claim, release or 62 s. `whileOwnedPeak` and `whileOwnedCross` measure displacement while STOP is still owned, from the holding event. `recentSameShot` counts linked shots in the last three seconds with screening against the struck opponent. `recentScreenedHit` permits screening against any opponent. `jointPolls` counts simultaneous corroborated sight and three-point screening against one opponent. `linked` needs no sight gate. `linkedScreen` credits the struck opponent’s screen and `linkedOther` credits only another direction. These are outgoing primary events at issue with a matching later impact, counted once per serial. `recovery` is sampled time under STOP above suppression 25. A shorter interval can reflect release or censoring.
- **cycles.csv** contains only released holds. Use `moved` for first displacement over 3 m before the next claim. The sequence in the report requires nonempty `renewed` and `trigger=incoming fire`. A renewed pass or impact follows crossing and precedes the claim. `prePressure` flags an earlier round between release and crossing. `distanceBack` uses the first actual arrival on that next claim before 62 s, even if later than the ten-second claim window. `confirmed` requires a joint view at release and two stationary joint samples against the same opponent within 1.5 m in the preceding three seconds of that hold. `recentScreened` similarly restricts previous linked screened shots by time and position.
- **requests.csv** covers accepted requests. `claim` joins `holds.end` for direct replacements with reason `claim`. An owned STOP at request need not have a prior holding event, as an abandoned trip may also leave STOP. Scores are actual options. `contact` comes from admission, `shooter` from the comparison. `rays` are the actual Stay and Continue probes with ASL base, height, result and distance. Ordinary Halt has no common Stay comparison. `method` is the owner’s first moving log. Follow-up fields in requests, holds and openings give delays or durations over the next ten seconds, capped at 62 s. A new claim can intervene. Use cycles for release-only attribution.
- **openings.csv** takes the first two consecutive stationary polls with the same screened sight, speed below 0.5 m/s, no active cover move or hop. `stay` means no sampled crossing in the available follow-up. `no claim` means no observed intervening release, claim or measured refresh and no continuing ownership at crossing. Unobserved issuers are possible.
- **switches.csv** follows the old target from the second shot, requiring `getAttackTarget` and matched projectile events on each target within one second. `occupied` means the last pre-switch poll showed an owned STOP. `follow=8` selects complete observations. **squad.csv** uses means over simultaneous roster polls and counts distinct soldiers with impact-linked shots in each interval.
- **returns.csv** includes releases carrying a prior point throughout all 105 s. The `command` field separates personal point reissues from `doFollow` or no command. First match known mission duties within 0.25 m. Otherwise require the first matching LEADER PLANNED point within 0.4 s of a bCombat chase or investigation marker by initial capture. Scout attribution also requires its owner event. Repeated returns share the original attribution. These are observer associations. They cannot prove that the same coordinates never acquired another duty.
- **attacks.csv** starts at every pre-62 movement claim. `issueCmd` is the command visible at the first moving log. `attackIssue` includes any later moving log in that same trip too. `attackStopPolls` includes cleanup STOPs. `attackHoldPolls` requires an actual holding event first. `personal`, `sameScreen` and `threatMatch` compare against the current attack target at these polls. `targetHits` matches that target at issue. `afterLanding` counts those after the hold began and `farHits` those over 3 m from its start. End and hand-back columns can extend past 62 s. Follow a release for ten seconds at most, stopping on another claim or contact withdrawal.
- **duties.csv** takes the last recorded leader state before the turn. Private checks use the selected actor. `firstPrivateLP` and `privateGain` stop before the group turn. Final plans require LEADER PLANNED within 0.25 m of the exact point. `following` excludes leader and private recipient and requires both native formation parents to be the leader, no end claim, the correct final leader plan and over 10 m gain toward the new point. All final gains use the last pre-order position.

The timeline is a selected reading aid. Its stationary samples do not reproduce every animated frame. Keep raw logs for event-time poses, source checks, prior destinations and score details.
