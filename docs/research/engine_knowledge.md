# Engine knowledge and memory

[Research queue](README.md) · [Arma 3 2.22.154089](engine_builds/2.22.154089.md) · 13 December 2026 · v1.25 `527e4d9` · Workflow `0d1b859` · [Probe](probes/knowledge/probe.sqf) · [P2](../decision_roadmap.md#p2) and [P3](../decision_roadmap.md#p3)

## Answer

**A sight timestamp identified personal sight history in this quiet scene. It gave no guarantee of current visibility or position accuracy.** Only the observer with an open view acquired a nonnegative sight time. The second knowledge flag eventually became true on the screened member too. Both flags and `knowsAbout` alone cannot identify who saw anything. A scripted boost can supply the same flags and apparent confidence as a shared report.

**Later limit on that finding.** In [a separate screened control with more distant subjects](event_delivery.md#two-kinds-of-unknown), the first read could give exactly zero for both timestamps, the error and the position, with both flags false. This passed a nonnegative sight-time check despite no verified sighting. The same pairs later returned the negative sentinel, sometimes by the next check. Preserve the distinction between that empty record and a positive personal timestamp. The original scene below did not produce the empty record.

The strongest counterexample comes from [ordinary movement](#turning-behind-a-wall). After the subject turned behind a wall, both position APIs continued in the wrong direction. The raw error field stayed close to 0.015 while actual horizontal error grew to tens of metres. A timestamp, position and error read together can describe different aspects of the contact. **Do not interpret the error field as a bound on current location.** Confidence is high for these distinctions on the tested dedicated build. Exact timing, behaviour under fire, human targets, terrain and other AI settings remain open.

## Question and evidence before the experiment

Can one read distinguish direct sight, group knowledge, scripted information and a past fix? Test the hypotheses that the unit flag is personal, the sight timestamp is sufficient, and the position freezes on loss of visibility. The alternative is asynchronous fields and a position that can update independently. Reverse who receives the cue, compare a stationary target with an unseen displacement and include an unrelated witness behind a screen. Keep the observers stationary in all arms.

- [Geometry](../../addons/main/lib/geometry.sqf) returns the OR of the first two flags, age since the later sight or positive danger time, error or 1000, and raw position even for an unknown target. Its `get_threat_anchor` can accept unknown age. `perceived_contact` rejects it, and `precise_fix` also requires age below ten seconds and range-dependent precision. [Contact](../../addons/main/lib/contact.sqf) and [alertness](../../addons/main/lib/fsm.sqf) consume this distinction. [Chase](../../addons/main/lib/maintenance.sqf) reads `getHideFrom`.
- The [perception test](../../tools/test_harness/bcombat_test.VR/tests/test_perception.sqf) screens a member with all AI disabled and already separates a 12 s policy window from target-list membership. [Alertness tests](../../tools/test_harness/bcombat_test.VR/tests/test_alertness.sqf) mix reveal with potential sight. The [checkpoint archive](../checkpoint_roadmap_2026_12.md) records near-miss danger times, stepped reveal errors and ignored targets. Those results motivated controls here. None of the current scenes includes incoming fire, a simulated danger callback, a target ignore order or a transfer.

## Controls and reproduction

Arma 3 2.22.154089 Stable Linux x64, dedicated server owner 2, Regular, VR test mission at noon, no HC or human. CBA 3.20.0.261124 and v1.25 in loaded arms. The [runner](probes/README.md) verifies the addon list and `CAManBase.fsmDanger` (`-` in native, the bCombat path when loaded). Fresh process per command, one worker. Other batches were active on the host. All elapsed times below are sampled simulation time, never boot time or wall-clock latency. The fixed baseline has no runtime or harness drift. No shared server changes. The [event study](event_delivery.md) later confirmed that the stock mission can contain an extra AI at [1012, 1012]. This study did not remove it. The nearest field centre is more than 1.6 km away. Shot and foreign-subject checks cover the experimental actors. They do not audit the entire world.

In normal runs the master switch, hearing, Enhanced Threat Reveal and CQB radar were on, degradation distance 1250 m. With no human present the detail predicate was false. The noReveal arm changes only Enhanced Threat Reveal. Detection still has to happen in the engine. The wrapper was read separately where available. All accepted missions passed the harness parser, including its existing allowance for the pre-mission Linux missing-content warning. The tests below are opt-in measurements, separate from the release suite. A separate unchanged `suite -k test_perception,test_alertness,test_hc_locality --hc --timeout 240` check passed 3/3 without skips or harness-detected script errors or warnings.

Four simultaneous fields, 4 km apart. Each has two active west observers at x offsets −9 and +9 m, a separate west group at +27 m and a quiet east subject 34 m north of the centre. Observers stand, watch a fixed point and cannot move. The stationary subject has AI disabled. Groups hold fire, firing is locked and the shot count must stay zero. A concrete screen initially blocks each observer. Remove just one screen for ten seconds or issue `unit reveal [subject, value]` behind all three. Restore the screen, then leave the subject in place or move it 18 m sideways once with `setPosATL`. Truth coordinates are used only by the fixture and the independent analysis. Check group, locality, unrelated knowledge, foreign subjects, acquisition and three VIEW rays at each sample. All three must reach 0.9 when open and stay at or below 0.01 when screened. Those thresholds validate geometry at the sample, without proving what internal sensor the engine used between reads.

The [observer log](probes/knowledge/probe.sqf) separates ground truth (`truth`, ASL feet, aim and eye) from `sample` (role, rays, raw array with side stringified, `knowsAbout`, `getHideFrom`, wrapper, membership in `targets [true,500]`, gaze, behaviour). There are two pre-cue samples. Requested sleeps 0.05 s during exposure and the first five seconds of each new phase, 0.25 s through 16 s and 1 s thereafter. Timestamps in each file give actual intervals. Four fields in one mission are related. Counts describe repeated observations. Estimating a rate would require independent trials.

## Results

### What the fields could distinguish

The main comparison comprises four fresh missions with 16 fields. Native sight, v1.25 normal with the exposed role reversed, v1.25 without Enhanced Threat Reveal and native sight with late displacement. Each contributed two exposed leaders and two exposed subordinates. Every source had a paired screened member and a separate screened control. Zero shots, unintended VIEW readings or known subjects in the separate groups. Earlier calibration, script-only and sensitivity checks are separate.

The eight raw fields below are indexed from zero. G and U denote the two flags in the order the wrapper calls group and unit. S and D denote sight and danger times. A dash in a time means the negative sentinel (printed approximately −2.14748e+06). All phases below had D negative and the ignored field false. The data cannot distinguish danger sources.

| Condition | G,U | S | Side, error field and position | Other reads |
| --- | --- | --- | --- | --- |
| Before the cue, all 48 observers | 0,0 | – | UNKNOWN, 1000, **nonzero** noisy vector, sometimes below ground | `knowsAbout` 0, `getHideFrom` zero. Wrapper where loaded returned false, −1, 1000 and the noisy vector. |
| First list entry, witness | 0,0 | recent | EAST, about 0.062, near the subject | Listed, 0, hide zero. Loaded wrapper false, age around 0.03 s, error 1000. |
| Same sample, screened peer | 0,0 | – | Same side, error and point | Also listed, 0, hide zero. Loaded wrapper age −1. |
| First positive G, witness / peer | 1,1 / 1,0 | recent / – | Shared position | Both at 4, both with a hide point. Loaded wrapper true for both. |
| Settled sight, witness / peer | 1,1 / 1,1 | recent / – | EAST, about 0.015, shared position | 4, same hide point. Wrapper age −1 on the peer. |
| After loss, before native forgetting | often still 1,1 | retained / – | Can move, remain fixed, or diverge from the target. See below. | A nonnegative S is evidence of a history in this scene. Current sight needs separate evidence. |

16/16 witnesses first appeared in the target list with nonnegative S while both flags were false. This occurred 2.829–3.788 s after opening. In every field the peer was listed in the same sample. G and `knowsAbout` turned positive for both 1.416–1.518 s later. U followed for the peer another 2.651–3.596 s later. No peer acquired a nonnegative S. The observed median interval during the cue was 0.067–0.100 s by mission, maximum 0.134 s. These are first observed times. They do not establish exact event latency or a fixed timer. The `targets [true,500]` check in [danger processing](../../addons/main/lib/fsm.sqf) can see an entry that the wrapper still classifies unknown.

Across these four missions, all 8,500 known reads had the same logged x and y in the raw position and `getHideFrom`, with raw z higher by 5 m. That matches ASL versus terrain-relative height on this flat VR datum. The test cannot resolve ATL versus AGL above a structure. Neither API supplied independent corroboration. The two group members shared the raw position, first flag, `knowsAbout` and hide result in each matched sample.

### Hidden displacements

| Time between new screen and 18 m step | Valid / attempted fields | Result |
| --- | --- | --- |
| About 2 s | 12/12 across native, normal reversed and noReveal | 6/6 displaced points jumped about 18 m for **both** observers in the first sample after the step. 6/6 stationary points stayed fixed horizontally. |
| About 10 s | 4/4 native | 2/2 displaced points stayed at the old fix, now about 18 m wrong. Both stationary points also stayed put. |

With the ten-second exposure, the witness's **last** S was 1.961–2.810 s after the new screen. In the two-second cases, immediately before the step the timestamp was only 0.033–0.035 s old even though the three VIEW rays had been blocked for nearly two seconds. In the late case it was already 7.0–7.8 s old. In the earlier seven-second calibration, S advanced only 0.10–0.46 s past closure and neither of two shifted points followed. The precise delay is unstable. A freshly created wall, perception update cadence and teleportation are plausible confounders. No evidence here establishes intentional omniscience or a safe waiting period.

One native trace (mission seconds, field 1). Screen restored at 12.883. At 14.877 all rays were zero, S was 14.844 and the reported x was 6199.99. The subject moved at 14.910. That frame returned x 6217.99 with S 14.877. The screened member got the horizontal change without a sight time. At 14.977 the witness had S 14.910 and x 6217.96. The trace shows why a recent time cannot by itself validate a location.

Two native sensitivity missions at one-second and normal cadence, each with four fresh fields after separating screen construction from subject creation, reproduced the order of events. All eight had list membership before the flags and a delayed second flag for the peer. In both missions both two-second lateral steps were reflected in the first post-step sample and both stationary estimates remained fixed. In one additional normal v1.25 mission both steps after just 0.067 s were reflected too. This reduces concern about high-frequency queries causing the pattern. It cannot exclude effects common to both sampling schemes.

### Scripted knowledge only

Across two fresh missions (`native scripts`, `normal swap`), only the recipient of `unit reveal [subject, value]` was addressed. No visual opportunity for either member. The second mission reversed which rank got each intervention and changed fields. Both the recipient and the peer had G=U=true and the injected `knowsAbout` in the first sample, about 33 ms after the cue, in 8/8 fields. This bounds delivery at that cadence. Neither S nor D became nonnegative on either observer. Age in the loaded wrapper stayed −1. All four displaced subjects left a stationary reported point in this arm.

| Injected value | Fields | Raw side, error | Actual XY offset before displacement (m) |
| ---: | ---: | --- | ---: |
| 0.5 | 2 | UNKNOWN, 100 | 105.76–118.77 |
| 1 | 2 | UNKNOWN, 5 | 4.55–6.91 |
| 4 | 4 | EAST, 0.05 | 0.041–0.064 |

For this setup the step in reported error reproduced the earlier pattern. Even the level 1 point could be over 5 m off. These samples are too few to calibrate a curve. A settled group report and a boost to 4 both yielded G=U=true, no personal timestamp, `knowsAbout` 4 and a precise-looking point. Their raw errors differed here. Distance, source and subsequent updates can also affect the raw value. No single error threshold here establishes source. If source matters, record the intervention and its time at the caller.

### Turning behind a wall

[Walking control](probes/knowledge/walk.sqf) and [analysis](probes/knowledge/walk.py). Four fields per mission again, this time with a single observer per group and a separate screened control. The subject moves laterally under `doMove`, then turns away once past 16 m. The occluding wall is present **before** the walk. No relocation after observation begins. One field stays clear, one has the wall, a third adds a HEARING lock on observers behind the wall, and the last is screened throughout. Five VIEW rays to the head, torso, two lateral offsets and waist must close before the turn in the wall arms and stay closed. The clear field must maintain a view and the never-exposed field must stay unknown. Confirm the actual turn by displacement. The subject is CARELESS, upright and under hold-fire controls. This is ordinary navigation under a scripted order. No live combat or pursuit.

| Mission and direction | Wall / HEARING disabled, actual XY error (m) at first sample aged ≥9 s | Clear control final XY error (m) | Exception |
| --- | ---: | ---: | --- |
| Native east | 43.56 / 44.49 | 0.03 | Before extra starting screen |
| Normal west | 31.11 / 39.40 | 0.02 | Before extra starting screen |
| Normal east | 44.53 / 44.37 | 0.01 | Both returned `fresh_contact=true` |
| Native west | 31.29 / 31.35 | 0.02 | No wrapper |
| Full detail west | 44.95 / 31.21 | 0.02 | Both returned `fresh_contact=true` |

All five accepted missions passed all four controls (20 fields), including never-exposed controls staying unknown. All ten wall arms were 31.11–44.95 m off at the first sample aged 9.00–9.07 s, while field 5 was 0.0149–0.0153. Direct predicate instrumentation was added for the last three missions. Both loaded missions with that instrumentation accepted all four points. Full detail changed only the server's degradation distance to −1. This is a separate sensitivity check.

An illustrative normal east trace, hearing enabled. Seconds from last sample with a nonzero ray. Coordinates in metres east and north relative to the observer, rounded. At 2.54 s the direction change had been requested.

| Time | Actual x,y | Reported x,y | S age (s) | XY error (m) | `fresh_contact` |
| ---: | --- | --- | ---: | ---: | --- |
| 0 | 6.0, 34.2 | 6.0, 34.3 | 0.14 | 0.06 | true |
| 1.01 | 10.1, 34.0 | 10.0, 34.0 | 1.14 | 0.02 | true |
| 3.00 | 17.0, 34.3 | 21.2, 29.1 | 3.14 | 6.67 | true |
| 4.99 | 17.1, 37.9 | 30.7, 25.9 | 5.13 | 18.12 | true |
| 8.99 | 17.9, 50.9 | 49.8, 19.5 | 9.12 | 44.84 | true |
| 12.02 | 17.9, 50.9 | 54.0, 18.0 | 12.15 | 48.87 | false |

Field 5 remained around 0.0152. The increasing eastward estimate while the subject actually went north is consistent with extrapolation. The trace does not establish a prediction algorithm, prove no other cues or show that the AI acted on the point. The early agreement for a moving target can be misleading. The unseen turn is what distinguishes continued tracking from a prediction.

### Native retention

The four original native sight fields were still known 172 s after closing the screen. Extend observation with `--case expiry`. Two fields used personal sight and a screened peer. Two others used a boost to 4 or 1 under full screening. Time below brackets the last positive and first negative sample for the flags. Measure sight from **screen closure**, scripted knowledge from **intervention**. These clocks have different origins. Each row represents a pair of group members whose flags dropped in the same sample.

| Source | Native interval (s) | Normal interval (s) |
| --- | ---: | ---: |
| Leader saw, subject shifted at +10 s | (360.18, 361.18] | (359.98, 360.98] |
| Member saw, stationary | (359.15, 360.18] | (359.98, 360.98] |
| Leader received 4, stationary | (109.05, 110.08] | (109.52, 110.56] |
| Member received 1, shifted | (109.05, 110.08] | (109.52, 110.56] |

In both builds, at loss of both flags, `knowsAbout` dropped to 0 and `getHideFrom` to the zero vector. Each raw point was still present. The witness's S remained nonnegative. All 16 previously positive observers across the two missions still listed the subject about 425 s after the cue, with the original reported errors still visible. The normal wrapper returned false, age about 358 s and error 1000 for the original witness at flag loss, with the old raw point. The peer and the script-only recipients had age −1. We did not observe when the list entry disappears. With two missions, one group per row in each, treat the intervals as examples of distinct lifetimes under these conditions. Initial state, exposure duration, group sharing, skill and script strength have not been independently varied for expiry. A 12 s action policy and actual native forgetting are separate clocks.

## Implications

- **Source.** The sight timestamp was the best personal-history marker under the tested cues. The second flag, list membership and confidence value each admitted a screened observer. A mixed danger clock in [the wrapper](../../addons/main/lib/geometry.sqf) does not identify the observation responsible for its position. Keep the two original timestamps if that distinction matters. An attempt to reconstruct scripted versus shared information from one settled read has no validated discriminator here.
- **Position.** Current sensor estimates and an independently recorded last sighting can serve different purposes. If an action needs the last justified point, a time-stamped snapshot at observation is worth comparing against a reread. Treat unknown age and apparent precision separately. Neither a small error nor agreement between the two position APIs proves current accuracy. No evidence here selects a new threshold.
- **Tests.** Include a hidden change in direction, an initial knowledge check and an open control. A stationary target alone hides drift. A blank screen introduced by the test can have a different timing signature from a subject crossing existing geometry. Keep permissions independent of this uncertainty. No pursuit, firing, engagement or cancellation policy was evaluated.

The question is bounded to local, quiet dedicated-server infantry on flat VR. Player motion, high latency, sensory cues under fire, group changes, ignoring a target and transfer of locality were outside the comparison. No human playtest was performed.

## Run list and exclusions

There were 16 accepted measurement missions (four main sight, two scripted, three sensitivity, five walking and two long retention), one accepted shorter pilot and four rejected missions including the runner failure. No field of a failed mission enters the results. Use the [setup instructions](probes/README.md). The fixture is independent of later work on master. Start at the repo root. Keep every log name unique. These examples use one fresh mission each, even if another test pool is warm.

```sh
D=$(mktemp -d)
P=docs/research/probes
python3 "$P/run.py" knowledge --mode native --case sight --window 170 --timeout 300 --log "$D/sight.rpt"
python3 "$P/run.py" knowledge --mode normal --case reverse --window 20 --log "$D/reverse.rpt"
python3 "$P/run.py" knowledge --mode noReveal --case sight --window 14 --log "$D/off.rpt"
python3 "$P/run.py" knowledge --mode native --case late --window 14 --log "$D/late.rpt"
python3 "$P/knowledge/summarize.py" "$D/sight.rpt" "$D/reverse.rpt" "$D/off.rpt" "$D/late.rpt"
python3 "$P/run.py" knowledge --mode normal --case walk --window 17 --log "$D/east.rpt"
python3 "$P/knowledge/walk.py" "$D/east.rpt"
```

Other runs use the same commands with these parameters. [Stationary CSV](probes/knowledge/summarize.py) uses `source`, `peer`, `control` for roles, `group`, `unit`, `seen`, `first_list` and `first_about` for first observations in seconds after the cue. G and U were nested in this sample. `group` is measured as the first known by either flag. `step_jump` compares the last pre-step point with the first known post-step point. `n_known` counts repeated measurements. `disagreements` compares paired reads. `hide_mismatch` checks horizontal match and the VR height difference. Blank means not observed. For walks use `walk.py` instead.

| Setting | Case | Window after step or movement start (s) | Purpose |
| --- | --- | ---: | --- |
| native / normal | scripts / swap respectively | 14 | Injected levels with roles reversed |
| native | sparse then sight | 14 | 1 s versus dense sampling |
| normal | edge | 14 | Early displacement |
| native / normal | walk and mirror in each | 17 | East and west turns |
| detail | mirror | 17 | Repeat with full-detail paths |
| native and normal | expiry | 405, timeout 540 | Long retention after passive sight and scripted knowledge |

The main sight comparison and first two successful walk missions used earlier versions of these probes. See `475f7bb` for the original sight fixture and `9126745` for the late arm, additional measurements and the revised turn setup. The final stationary setup creates subjects one second after the screens. It rejects pre-existing knowledge immediately. All accepted main traces passed the same pre-cue check at analysis. Use the retained version for new work.

Rejected separately, with no production test changes.

- The first 70 m pilot never acquired in seven seconds despite clear rays. Prototype runner cleanup also failed. Its disposable container was stopped and the log recovered for diagnosis. A 34 m pilot with seven seconds of exposure acquired in all four fields. Subsequent runs allowed ten seconds.
- The first walk test failed 267 open checks because its 0.3 m ray measured about 0.65 on open ground. The other four rays read 1. The revised fifth ray uses 0.9 m and retains the threshold. One later mission had a pre-existing sight time in an open-control field. All its fields were excluded. The retained turn setup uses an extra initial screen and creates actors in one simulation frame.
- A sparse trial had a pre-existing sight time in an unrelated group even with measured VIEW zero. Excluded the whole mission and separated screen construction from subject creation. A zero ray at sampling time cannot validate an unknown starting state by itself.
