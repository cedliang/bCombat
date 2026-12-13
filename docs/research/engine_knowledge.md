# Engine knowledge and memory

[Research queue](README.md) · 13 December 2026 · v1.25 `527e4d9` · Workflow `0d1b859` · [Probe](probes/knowledge/probe.sqf) · [P2](../decision_roadmap.md#p2) and [P3](../decision_roadmap.md#p3)

## Answer

**A personal sight history was distinguishable in this quiet scene. A reliable current position was not.** The sight timestamp separated the observer who saw the subject from its screened groupmate and from scripted knowledge. The second knowledge flag eventually became true on the screened member too. Both flags and `knowsAbout` alone cannot identify who saw anything. A scripted boost can supply the same flags and apparent confidence as a shared report.

The strongest counterexample comes from [ordinary movement](#turning-behind-a-wall). After the subject turned behind a wall, both position APIs continued in the wrong direction. The raw error field stayed close to 0.015 while actual horizontal error grew to tens of metres. A timestamp, position and error read together can describe different aspects of the contact. **Do not interpret the error field as a bound on current location.** Confidence is high for these distinctions on the tested dedicated build. Exact timing, behavior under fire, human targets, terrain and other AI settings remain open.

## Question and evidence before the experiment

Can one read distinguish direct sight, group knowledge, scripted information and a past fix? Test the hypotheses that the unit flag is personal, the sight timestamp is sufficient, and the position freezes on loss of visibility. The alternative is asynchronous fields and a position that can update independently. Reverse who receives the cue, compare a stationary target with an unseen displacement and include an unrelated witness behind a screen. Use an observer moving on neither side of the comparison.

- [Geometry](../../addons/main/lib/geometry.sqf) returns the OR of the first two flags, age since the later sight or positive danger time, error or 1000, and raw position even for an unknown target. Its `get_threat_anchor` can accept unknown age. `perceived_contact` rejects it, and `precise_fix` also requires age below ten seconds and range-dependent precision. [Contact](../../addons/main/lib/contact.sqf) and [alertness](../../addons/main/lib/fsm.sqf) consume this distinction. [Chase](../../addons/main/lib/maintenance.sqf) reads `getHideFrom`.
- The [perception test](../../tools/test_harness/bcombat_test.VR/tests/test_perception.sqf) screens a member with all AI disabled and already separates a 12 s policy window from target-list membership. [Alertness tests](../../tools/test_harness/bcombat_test.VR/tests/test_alertness.sqf) mix reveal with potential sight. The [checkpoint archive](../checkpoint_roadmap_2026_12.md) records near-miss danger times, stepped reveal errors and ignored targets. Those results motivated controls here. None of the current scenes includes incoming fire, a simulated danger callback, a target ignore order or a transfer.

## Controls and reproduction

Arma 3 2.22.154089 Stable Linux x64, dedicated server owner 2, Regular, empty VR test mission at noon, no HC or human. CBA 3.20.0.261124 and v1.25 in loaded arms. The [runner](probes/README.md) verifies the addon list and `CAManBase.fsmDanger` (`-` in native, the bCombat path when loaded). Fresh process per command, one worker. Other batches were active on the host. All elapsed times below are sampled simulation time, never boot time or wall-clock latency. The fixed baseline has no runtime or harness drift. No shared server changes.

In normal runs the master switch, hearing, Enhanced Threat Reveal and CQB radar were on, degradation distance 1250 m. With no human present the detail predicate was false. The noReveal arm changes only Enhanced Threat Reveal. Detection still has to happen in the engine. The wrapper was read separately where available. All accepted missions passed the harness parser, including its existing allowance for the pre-mission Linux missing-content warning. The tests below are opt-in measurements, separate from the release suite.

Four simultaneous fields, 4 km apart. Each has two active west observers at x offsets −9 and +9 m, a separate west group at +27 m and a quiet east subject 34 m north of the centre. Observers stand, watch a fixed point and cannot move. The stationary subject has AI disabled. Groups hold fire, firing is locked and the shot count must stay zero. A concrete screen initially blocks each observer. Remove just one screen for ten seconds or issue `unit reveal [subject, value]` behind all three. Restore the screen, then leave the subject in place or move it 18 m sideways once with `setPosATL`. Positions are read for analysis only. Check group, locality, unrelated knowledge, foreign subjects, acquisition and three independent VIEW rays at each sampled geometry. All three must exceed or equal 0.9 when open and stay at or below 0.01 when screened. Those thresholds validate geometry at the sample, without proving what internal sensor the engine used between reads.

The [observer log](probes/knowledge/probe.sqf) separates ground truth (`truth`, ASL feet, aim and eye) from `sample` (role, rays, raw array with side stringified, `knowsAbout`, `getHideFrom`, wrapper, membership in `targets [true,500]`, gaze, behaviour). Two pre-cue samples. Requested sleeps 0.05 s during exposure and the first five seconds of each new phase, 0.25 s through 16 s and 1 s thereafter. Timestamps in each file give actual intervals. Four fields in one mission are related. Treat the counts as replications of an observation, not independent estimates of a rate.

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

16/16 witnesses first appeared in the target list with nonnegative S while both flags were false. This occurred 2.829–3.788 s after opening. In every field the peer was listed in the same sample. G and `knowsAbout` turned positive for both 1.416–1.518 s later. U followed for the peer another 2.651–3.596 s later. No peer acquired a nonnegative S. These are first observed times, not event timestamps or a proposed fixed timer. The `targets [true,500]` check in [danger processing](../../addons/main/lib/fsm.sqf) can see an entry that the wrapper still classifies unknown.

Across these four missions, all 8,500 known reads had the same logged x and y in the raw position and `getHideFrom`, with raw z higher by 5 m. That matches ASL versus terrain-relative height on this flat VR datum. The test cannot resolve ATL versus AGL above a structure. Neither API supplied independent corroboration. The two group members shared the raw position, first flag, `knowsAbout` and hide result in each matched sample.

### Hidden displacements

| Time between new screen and 18 m step | Valid / attempted fields | Result |
| --- | --- | --- |
| About 2 s | 12/12 across native, normal reversed and noReveal | 6/6 displaced points jumped about 18 m for **both** observers in the first sample after the step. 6/6 stationary points stayed fixed horizontally. |
| About 10 s | 4/4 native | 2/2 displaced points stayed at the old fix, now about 18 m wrong. Both stationary points also stayed put. |

With the ten-second exposure, the witness's **last** S was 1.961–2.810 s after the new screen. In the two-second cases, immediately before the step the timestamp was only 0.033–0.035 s old even though the three VIEW rays had been blocked for nearly two seconds. In the late case it was already 7.0–7.8 s old. In the earlier seven-second calibration, S advanced only 0.10–0.46 s past closure and neither of two shifted points followed. The precise delay is unstable. A freshly created wall, perception update cadence and teleportation are plausible confounders. No evidence here establishes intentional omniscience or a safe waiting period.

One native trace (mission seconds, field 1). Screen restored at 12.883. At 14.877 all rays were zero, S was 14.844 and the reported x was 6199.99. The subject moved at 14.910. That frame returned x 6217.99 with S 14.877. The screened member got the horizontal change without a sight time. At 14.977 the witness had S 14.910 and x 6217.96. The trace shows why a recent time cannot by itself validate a location.

### Turning behind a wall

First two accepted movement missions, with ordinary `doMove` and fixed walls, show 31.11–44.49 m XY error in four screened turns around age nine seconds despite reported errors around 0.015. Two observers had HEARING disabled. Two clear controls ended within 0.03 m and the two continuously screened controls remained unknown. See [fixture](probes/knowledge/walk.sqf) and [analysis](probes/knowledge/walk.py). The first clean normal walk with the release predicate returned true at ages 9.056 and 9.022 s despite independent errors of 44.53 and 44.37 m. A second direction and detail-range comparison are pending.

## Resume

The [runner](probes/README.md) has completed the main comparison. From the checkout root, `python3 docs/research/probes/run.py knowledge --mode native --case sight --window 170 --timeout 300` is the long control. Also run normal reverse 20 s, noReveal sight 14 s and native late 14 s. Supply each log to [the summarizer](probes/knowledge/summarize.py). Native scripts 14 s found both flags with no time. Repeat with normal swap. Native walk and normal mirror at 17 s established the drift counterexample. Cross those arms after the setup controls below. The normal walk arm has now passed on that fixture.

A 70 m pilot had no contact in seven seconds. Its runner cleanup failed, so I recovered the diagnostic output, stopped its container and fixed cleanup. A 34 m pilot then acquired in 4/4. The first walk calibration had an attenuated low ray in open space. A second rejected walk trial found knowledge before opening in the clear field. Moved the low sample to waist height and grouped creation in one simulation frame with extra starting screens. No production or registry edits. Check the 405 s expiry case, repeat the surprising contrasts and close with the trade-offs. Raw reports remain outside Git.
