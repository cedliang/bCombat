# What a soldier’s body can do, and how long movement takes

[Research queue](README.md) · 24 December 2026 · `codex/body_floor` from `origin/master` at `58724f7` · Original brief at `58724f7:docs/research/body_floor.md`

## Answer

**The largest two-metre gap came when a standing soldier started toward a point behind him.** At the 60 cap a standing soldier gained 2 m backward in 1.185 s with a direct rifle stride, versus 2.806 s for the current forward launch and 3.153 s for plain `doMove`. The launch also turned him and put him into a crouched gait. The direct stride left him looking the other way. The difference of medians reproduced at 1.703 s against 1.622 s originally. Only three first orders in 4,481 historical cover requests were launches.

The more useful next test is a soldier **already moving when bCombat rules out a cover hop**. Most soldiers with no room to blend were already moving. The directional probes started ready soldiers in clear lanes. The measured motions support a conditional ranking. Actual time saved in fights remains **inconclusive**. It gives no reason to bypass a refusal, speed up an animation, aim for a soldier or change an order.

### What the clocks mean

[All author timing cells](probes/body_floor/results.tsv) · [Shared clock and temporary wiring](probes/body_floor/README.md) · [Historical counts](probes/body_floor/frequencies.tsv)

These are owner-side VR measurements on Arma 3 2.22.154089 Stable Linux x64. The floor and native arms loaded no mods. The loaded arms used CBA 3.20.0.261124 and bCombat `58724f7`, the fetched master at the start, with an empty CBA override file. While this ran, master advanced through `750c760`, changing the route planner, the hop check for men in the lane and first-contact tooling. Those later changes were outside this pinned test. The eight parts ran in 44 fresh measured missions plus 44 independent replays, each using a disposable mission package. Every Arma launch went through the shared small queue. The host was shared. The queue log showed a peak of three concurrent small runs for this assignment. An early HC calibration attempted to sleep in an unscheduled call. The launcher now dispatches a scheduled script. An F pilot used an unavailable fatigue command. Both failed pilots were discarded and corrected before the measured panels. No full suite, human observer, player equivalence test or implementation. All 88 measured missions passed their focused harness checks without script diagnostics. Startup content notices and unrelated animation loop warnings are recorded separately.

The table uses the **server owner at the 60 cap**. Each measured arm gives median [min–max] mission seconds and valid/attempted. A gap is a difference of the two sample medians, loaded minus floor before rounding. A positive number favours the driven example. The arms are unpaired. Blank timing fields in the TSV denote missing crossings or missing events. They never count as zero. Repeat endpoints, simultaneous lanes and shared stimuli do not create independent missions. Both caps and the B–D headless-client runs remain separate. Read the part links for the achieved frame rates, setup and exclusions.

The common timer starts immediately before the command, after any dry plan. It measures first observed horizontal displacement at 0.5 and 2 m. D below uses **distance gained toward the goal** because sideways movement can cross a displacement threshold first. B compares an already prepared body with an idle one. C starts a rise clip from prone. D compares one normal-speed directional stride with the forward launch toward a 14 m goal. D's loaded column and gap give the forward launch first, then a short hop to a 5 m goal. The forward launch turns and crouches. The short hop can keep the original facing. All three movement arms are compared only through the first 2 m. F compares a sprint with a run hop. These choices deliver different end postures, facing or speeds. The directly played arm is an observed example, with no guarantee of a universal minimum.

| Action | Floor (s) | Arma’s soldier (s) | bCombat today (s) | Gap (s) | Can it be driven, and how | What went wrong in the probe |
| --- | --- | --- | --- | --- | --- | --- |
| [A](probes/body_floor/a/README.md) · Ready stop length | 1e-10 [same] 16/16 per state | No order | No mod | — | Read state metadata | Six stationary fields give unusable lengths |
| [B](probes/body_floor/b/README.md) · Idle to upright 0.5 m | 0.388 [0.275–0.598] 24/24 | 1.202 [1.016–1.306] 24/24 | 1.176 [1.072–1.328] 24/24 | +0.788 | Queue Mrun from ready | Preparation excluded |
| [B](probes/body_floor/b/README.md) · Idle to crouched 0.5 m | 0.976 [0.854–1.194] 24/24 | 1.863 [1.725–2.001] 24/24 | 1.787 [1.666–1.909] 24/24 | +0.811 | Queue Mrun from ready | Crouch follows the idle exit |
| [C](probes/body_floor/c/README.md) · Prone to crouch 2 m | 1.738 [1.624–1.785] 18/18 | 2.180 [2.076–2.551] 18/18 | 1.821 [1.641–1.936] 18/18 | +0.083 | Start rise and queue gait | Stands again after release |
| [C](probes/body_floor/c/README.md) · Prone to upright 2 m | 2.105 [2.031–2.204] 18/18 | 2.213 [2.111–2.437] 18/18 | 1.997 [1.818–2.163] 18/18 | -0.108 | Start rise and queue gait | Earlier run state, later crossing |
| [C](probes/body_floor/c/README.md) · Prone to sprint 2 m | 1.905 [1.817–1.995] 18/18 | No isolated order | No sprint hop | — | Start rise and queue gait | Second clip can stall the run |
| [D](probes/body_floor/d/README.md) · Upright 0° 2 m | 0.901 [0.722–1.031] 20/20 | 0.940 [0.673–1.994] 20/20 | Launch 1.403 [1.285–1.575] 20/20<br>Hop 1.339 [1.285–1.549] 20/20 | +0.503<br>+0.438 | Mrun Df | Upright vs crouched |
| [D](probes/body_floor/d/README.md) · Upright 90° 2 m | 1.079 [0.886–1.223] 20/20 | 1.700 [1.222–1.950] 20/20 | Launch 2.601 [2.509–2.713] 20/20<br>Hop 1.395 [1.225–1.559] 20/20 | +1.523<br>+0.317 | Mrun Dr | Upright vs crouched |
| [D](probes/body_floor/d/README.md) · Upright 180° 2 m | 1.185 [0.964–1.351] 20/20 | 3.153 [2.487–3.330] 20/20 | Launch 2.806 [2.688–2.905] 20/20<br>Hop 1.601 [1.482–1.774] 20/20 | +1.622<br>+0.417 | Mrun Db | Upright vs crouched |
| [D](probes/body_floor/d/README.md) · Crouch 0° 2 m | 1.004 [0.868–1.242] 20/20 | 1.069 [0.886–2.292] 20/20 | Launch 1.085 [0.951–1.285] 20/20<br>Hop 1.072 [0.919–1.163] 20/20 | +0.082<br>+0.068 | Mrun Df | Needs braking space |
| [D](probes/body_floor/d/README.md) · Crouch 90° 2 m | 1.043 [0.951–1.190] 20/20 | 1.996 [1.450–2.366] 20/20 | Launch 2.254 [2.045–2.379] 20/20<br>Hop 1.049 [0.869–1.211] 20/20 | +1.211<br>+0.006 | Mrun Dr | No turn on direct |
| [D](probes/body_floor/d/README.md) · Crouch 180° 2 m | 1.185 [0.964–1.365] 20/20 | 3.116 [2.331–3.382] 20/20 | Launch 2.278 [2.078–2.604] 20/20<br>Hop 1.235 [1.013–1.404] 20/20 | +1.093<br>+0.050 | Mrun Db | No turn on direct |
| [D](probes/body_floor/d/README.md) · Prone 0° 2 m | 1.860 [1.724–1.946] 20/20 | 2.347 [2.090–2.628] 20/20 | Launch 1.850 [1.723–2.009] 20/20<br>Hop 1.861 [1.687–2.027] 20/20 | -0.010<br>+0.001 | Rise then Mrun Df | Needs braking space |
| [D](probes/body_floor/d/README.md) · Prone 90° 2 m | 1.853 [1.739–1.984] 20/20 | 2.514 [2.351–2.639] 20/20 | Launch 2.300 [2.174–2.441] 20/20<br>Hop 1.861 [1.709–2.040] 20/20 | +0.447<br>+0.008 | Rise then Mrun Dr | No turn on direct |
| [D](probes/body_floor/d/README.md) · Prone 180° 2 m | 1.850 [1.756–2.026] 20/20 | 3.364 [2.885–3.531] 20/20 | Launch 2.637 [2.334–3.089] 20/20<br>Hop 1.852 [1.675–1.993] 20/20 | +0.788<br>+0.003 | Rise then Mrun Db | No turn on direct |
| [D](probes/body_floor/d/README.md) · Free moveTo 2 m | No paired clip | Miss 0/20 | No loaded arm | — | Native | Point set, no step |
| [D](probes/body_floor/d/README.md) · STOP then moveTo 2 m | No paired clip | 0.916 [0.706–1.914] 20/20 | No loaded arm | — | Pre-existing STOP | Order state changes the result |
| [E](probes/body_floor/e/README.md) · Leg 0.70 upright 2 m | 2.027 [1.853–2.106] 20/20 | 2.008 [1.875–3.193] 20/20 | 2.028 [1.914–3.157] 19/20 | +0.002 | Queue Mlmp | One loaded idle excluded |
| [E](probes/body_floor/e/README.md) · Leg 0.70 crouched 2 m | 1.758 [1.627–1.947] 20/20 | 1.838 [1.643–2.871] 20/20 | 1.779 [1.678–3.010] 20/20 | +0.021 | Queue Mlmp | Needs braking space |
| [E](probes/body_floor/e/README.md) · Leg 0.70 prone 2 m | 3.626 [3.455–3.772] 20/20 | 3.605 [3.505–4.030] 20/20 | 3.625 [3.437–3.913] 20/20 | -0.001 | Queue Mrun | Injured crawl is slower |
| [E](probes/body_floor/e/README.md) · Leg 0.50 upright 2 m | 2.051 [1.838–2.163] 20/20 | 2.019 [1.885–3.142] 20/20 | 2.022 [1.913–3.120] 20/20 | -0.030 | Queue Mlmp | 0.49 ran in plain |
| [E](probes/body_floor/e/README.md) · Overall and leg 0.70 2 m | 2.210 [2.032–2.369] 20/20 | 2.200 [2.106–3.404] 20/20 | 2.245 [2.092–3.368] 20/20 | +0.035 | Queue Mlmp | Other hit points changed |
| [E](probes/body_floor/e/README.md) · Overall 0.70, leg reset 2 m | 0.999 [0.837–1.163] 20/20 | 1.029 [0.919–2.083] 20/20 | 1.079 [0.901–2.204] 19/20 | +0.080 | Queue Mrun | One loaded idle excluded |
| [F](probes/body_floor/f/README.md) · Upright sprint 2 m | 0.829 [0.708–0.984] 16/16 | 0.927 [0.788–1.033] 16/16 | 0.943 [0.837–1.032] 16/16 | +0.114 | Meva | Later brake, more fatigue |
| [F](probes/body_floor/f/README.md) · Crouched sprint 2 m | 1.009 [0.853–1.146] 16/16 | No matched order | 1.056 [0.870–1.304] 16/16 | +0.047 | Meva | Long brake slide |
| [F](probes/body_floor/f/README.md) · Fast crawl 2 m | 1.977 [1.760–2.178] 16/16 | 2.161 [1.776–2.404] 16/16 | No prone hop | — | Meva | No prone hop |
| [F](probes/body_floor/f/README.md) · Step over 0.8 m | 2.007 [1.934–2.111] 16/16 | Miss 0/16 | No step owner | — | Aovr | Foot points only |
| [F](probes/body_floor/f/README.md) · Step over 0.95 m | Miss 0/16 | Miss 0/16 | No step owner | — | Aovr | Foot points only |
| [G](probes/body_floor/g/README.md) · Live watch 0° to shot | No driven turn | 1.902 [1.807–2.010] 18/18 | 1.899 [1.815–1.978] 18/18 | — | Native watch | Includes acquisition |
| [G](probes/body_floor/g/README.md) · 90° turn to ±35° | No driven turn | 0.760 [0.483–0.888] 18/18 | 0.764 [0.369–0.949] 18/18 | — | Native watch | No ±10° before shot |
| [G](probes/body_floor/g/README.md) · 90° ±35° to shot | No driven turn | 3.228 [2.887–3.581] 18/18 | 3.175 [2.912–3.549] 18/18 | — | Native watch | Includes acquisition |
| [G](probes/body_floor/g/README.md) · 180° turn to ±35° | No driven turn | 2.211 [1.882–2.332] 18/18 | 2.156 [1.912–2.319] 18/18 | — | Native watch | No ±10° before shot |
| [G](probes/body_floor/g/README.md) · 180° ±35° to shot | No driven turn | 2.939 [1.744–3.318] 18/18 | 2.942 [2.712–3.371] 18/18 | — | Native watch | Includes acquisition |
| [H](probes/body_floor/h/README.md) · AI shot in Mrun | Miss 0/16 | Miss 0/16 | Miss 0/16 | — | None observed | Other states carried shots |
| [H](probes/body_floor/h/README.md) · Trigger in Mrun | Miss 0/16 | No native trigger | Miss 0/16 | — | No discharge | No enemy in trigger lanes |
| [H](probes/body_floor/h/README.md) · Trigger in Mtac | 0.000 [0.000–0.000] 16/16 | No native trigger | No Mtac hop | — | Direct trigger | No AI shot in Mtac |
| [H](probes/body_floor/h/README.md) · AI shot in Mwlk | No directed walk | 3.283 [3.114–3.374] 6/16 | No walk hop | — | Native walk | Only some walked and fired |

The full [D breakdown](probes/body_floor/d/README.md) gives both distance thresholds. In plain `doMove` trials, 187/720 had moved 2 m without getting 2 m nearer the point when first crossing the displacement threshold. On replay that was 197/720. Directional strides gave 0/720 in each panel.

### How much of a cover run is at stake

**The long launch is the wrong frequency to use for an ordinary hop.** I recounted the two shipped squads in each of 320 archived 80 m missions from the close-contact study (`195a6c2:docs/research/close_contact.md`, “The still second of a run”), panels P1, P2 and P4 on `883316b`. Of 4,481 requests, 4,460 had a first order. Of 1,558 first hops, 777 were straight and reported 3–6 m, 111 reported 2 m, 239 reported at least 7 m, 242 had a corner, 186 followed routes and **three** were launches. I also checked the stance counts with the historical reader at `3184617`. These were earlier fights, separate from the new timing runs.

For the [recount](probes/body_floor/README.md#historical-frequencies) I kept the last sample strictly before the request and no older than 0.35 s. There were 287 unknowns. The ranking uses only stationary samples below 0.5 m/s with the exact raised rifle stop. It keeps 4,481 in the denominator. Each scenario multiplies the signed median gap to 2 m **in that stance** by the count of such cases divided by 4,481. For D it averages the ahead, right and rear examples equally because the archive lacks the requested bearings. The sensitivity span puts every case at each tested angle in turn. These are scenario estimates, not confidence intervals or seconds saved in a fight. The source did not test driving after a refusal. A live guard still takes precedence.

| Rank in equal-angle calculation | Archive case and measured contrast | Ready cases, stand / crouch / prone | Weighted s/run | Fresh s/run | Angle sensitivity, author s/run |
| --- | --- | --- | ---: | ---: | ---: |
| 1 | Leader also moving to cover, loaded doMove vs stride | 43 / 49 / 12 | 0.02058 | 0.02013 | 0.00277–0.04210 |
| 2 | Straight 3–6 m, short hop vs stride | 119 / 136 / 89 | 0.01169 | 0.01033 | 0.00872–0.01372 |
| 3 | Obstacle, loaded doMove vs stride on open ground | 1 / 15 / 13 | 0.00594 | 0.00588 | 0.00179–0.01088 |
| 4 | Unlabelled doMove vs stride | 6 / 6 / 11 | 0.00456 | 0.00450 | 0.00145–0.00860 |
| 5 | No room to blend, loaded doMove vs stride | 9 / 1 / 0 | 0.00186 | 0.00179 | 0.00012–0.00417 |
| 6 | Explicit crouched rise in rank 2's prone subset | 0 / 0 / 89 | 0.00164 | 0.00222 | Forward only |
| 7 | Sprint instead of run on straight 7+ m hops | 13 / 29 / 0 | 0.000635 | 0.000746 | Forward only |
| 8 | Long launch vs stride | 0 / 1 / 0 | 0.00018 | 0.00016 | 0.00002–0.00027 |
| 9 | Wounded doMove, if every wound were leg-only 0.70 | 18 / 23 / 85 | 0.000095 | 0.000254 | Forward only |
| — | Idle immediately before request | 0 observed in 4,194 recent samples | 0 observed | Same archive | 287 requests lack a recent sample |

[Recalculate](probes/body_floor/weight.py) with `python3 docs/research/probes/body_floor/weight.py`. The comparisons overlap. Do not add them. In the all-forward calculation the short hop ranks ahead of the leader case. The explicit rise and no-room estimates switch order in replay, as do the launch and wound estimates. Rank 3 deliberately illustrates the cost on clear ground. A blocking obstacle makes the tested straight stride ineligible. Ranks 1 and 5 also lack evidence that the move is permissible or physically possible. Of 1,748 no-room doMove orders, 1,620 were sampled moving, 37 had no recent sample and 91 were sampled still, of whom only ten were ready. D's broad sensitivity calculation in its own record uses all 1,748. It cannot predict realised savings.

Taking every stationary prone first hop regardless of animation gives 441/4,481. Applying C's four measured crouch gains to that much wider group gives 0.008–0.019 s per request, 0.004–0.011 on replay. The historical 0.37 s was time in **all** posture changes. It cannot be recovered wholesale. Wounded doMove accounted for 495/4,481. Their exact damage distribution remains unknown. Likewise no archived frequency separates a clear sprint lane with braking room, obstacle height, post-turn permission to fire or firing while driven. Those benefits cannot be ranked directly.

### Exact start and stop for the two largest directional gaps

In [D's probe](probes/body_floor/d/probe.sqf) the largest 60-cap launch differences to 2 m were a point **behind** and one **to the right** of an upright ready rifleman. In both cases the soldier started with MOVE available, a clear lane, no other command, the rifle raised and facing north. The probe restored AUTO and selected `AmovPercMstpSrasWrflDnon` before taking the command mark. The only difference below is the chosen direction. The same mechanism supplied the short-hop and native-walk comparisons used in the ranking.

```sqf
// 180 degrees behind
private _run = "AmovPercMrunSrasWrflDb";
// For 90 degrees right use "AmovPercMrunSrasWrflDr" instead.
private _mark = [_u] call BF_clock;
_u disableAI "MOVE";
_u playMoveNow _run;
_u playMove _run;
```

Sample once per owner frame. On the first frame with 2 m gain against the original point, or elapsed time above 3.7 s, issue the stop once and remember the brake time.

```sqf
_u playMoveNow "AmovPercMstpSrasWrflDnon";
```

At least 0.35 s after the brake, when `vectorMagnitude velocity _u < 0.25` or brake age reaches 0.75 s, release once.

```sqf
_u enableAI "MOVE";
```

For the crouching and prone comparisons the same sequence uses `Pknl` in both names and lets Arma rise. Use `Df` for forward. No steering or aim command ran during these strides. These fixture commands assume the original unlocked state. They cannot safely be transplanted onto a soldier with another owner's MOVE lock. The soldier still faced across the route and slid after braking. An existing destination, an intervening order and the view on another machine remain separate tests.

### What was run and what remains unconfirmed

- **A and B.** The live [configuration graph](probes/body_floor/a/links.tsv) lists connectors, while `getUnitMovesInfo` reports clip metadata. The prone-to-kneeling and prone-to-upright rises have duration fields of 1.01235 and 1.65432 s respectively, identical extrema, 16/16 readings at each cap. Playback can leave a state earlier. The 10 s second sprint field is particularly misleading. In B, 192/192 stationary AWARE men per build were idle at the opening report versus 0/64 SAFE. No AWARE soldier sampled idle 3–7 s later. Even playing a run directly from idle retained the delay. A screened report plus a raised-stop prompt shortened exit, but no timed start followed it. The archived first sample after ambusher placement showed 0/3,840 idle on the approach. To measure useful preparation, randomise the prompt within matched lanes and issue the same move at several warning intervals.
- **C and D.** The current hop already uses rise transitions. The explicit kneeling rise shortened the first two metres slightly. Directly starting the standing rise made the run animation appear earlier yet delayed the 2 m crossing. Asking explicitly for the second sprint clip blocked sprint entry. The 144 admitted C hops arrived and accepted a fresh move in each panel. In D, a matching destination was insufficient. Bare `moveTo` moved 0/720 free soldiers half a metre, while 720/720 under a prior STOP gained two metres in each panel. That fixture does not authorise breaking a mission STOP. For the next test, log the actual bearing, speed, gait, idle state at issue and reason for refusal on a live cover request. Compare a safe lane during a moving start with one that must yield to an existing order. Extend the rear-launch observation past release for the 35/720 short follow-ups and observe braking from another client.
- **E.** With leg damage 0.49 the plain soldier ran and at 0.50 he limped. Overall 0.70 with leg damage reset still permitted a run despite a mod hop refusal. Driving a matching limp showed no consistent large lead. All 400 driven trials stopped in each panel. Log damage and `HitLegs` separately on the next real cover panel and retain cases already idle when ordered.
- **F.** At cap 60 upright and crouched Meva reached median 5.05 and 4.32 m/s, with 1.09 and 1.92 m of slide. The plain upright Mrun control was close at 2 m. The crouched sprint once slid 2.854 m on replay. The fastest prone gait tested was Meva at 1.33 m/s. The [motion cells](probes/body_floor/f/motion.tsv) include speed, slide, stamina and fatigue with their spreads. No fatigue setting changed. Compare repeated equal-distance strides with matched stops before pricing sustained effort. Sampled foot points cleared 0.80 m and failed at 0.95 and 1.20 m. The body could cross even when the feet failed the clearance check. Test a narrower height ladder with a human side view and blocked landing before treating any height as safe.
- **G.** On an empty range from 90° and 180°, plain rotation at the 60 cap was 70.9 [70.8–73.0] and 68.1 [67.5–72.8] °/s, 16/16 each. That is the observed angular change from 3° progress to first entry within 35°. The directly played turn states changed no headings by 3° in 64 trials. In the live test every off-axis soldier fired before entering ±10°. Most of the interval from ±35° to discharge preceded the first personal sight sample. `hop.sqf`'s 300 and 170°/s are steering inputs read in code. Player speed is unconfirmed. Time an instrumented player's unaided turn at the same bearings and test a previously acquired enemy separately.
- **H.** In both panels, all 192 driven contact trials produced shots only in stop states. The measured zero-second trigger means discharge in the cue frame. The effective rifle configuration read 1/1 for `disableWeapons` and `disableWeaponsLong` in Mrun and 0/0 in Mtac. Those fields alone cannot establish what the AI will do. The cue came after movement began. A mechanical trigger during Mtac proves discharge only. No autonomous or ordered shot qualified in the driven stride. A post hoc recount of the native lanes found a qualifying Mtac shot on replay at 30 (1/16, 3.467 [3.467–3.467] s), none at 60 and none on either original cap. Filter the native shot rows for `amovpknlmtacsraswrfldf` using the same motion test as the native walk. This was outside the planned endpoints. Check a target acquired and already engaged before movement with a longer uninterrupted tactical pace to distinguish an acquisition delay from loss of fire during playback. This is a feasibility question only.

### Independent replays

Of 2,140 timing cells, 94 missed the respective criteria. Each part went to a new reviewer at the submitted revision. The linked reviews give the reviewer's own numbers, controls and tolerances. The reviewers used different criteria for variable outcomes. “Reproduced” below means the stated tolerance was met, including agreement on empty outcomes where required. It does not imply identical extrema or independent missions for every soldier. The [exception index](probes/body_floor/timing_exceptions.tsv) pairs each timing cell outside its reviewer's criterion with its original. See the linked comparisons for both ranges, denominator changes and the auxiliary measurements.

| Part | Timing verdict | What did not come back or needs qualification |
| --- | --- | --- |
| [A](probes/body_floor/review/a/review.md) · [cells](probes/body_floor/review/a/comparison.tsv) | 124/124 exact | Both configuration tables matched. Metadata cannot establish when the soldier finishes. |
| [B](probes/body_floor/review/b/review.md) · [cells](probes/body_floor/review/b/comparison.tsv) | 142/152 | Six movement and four contact misses. All 32 same-method idle penalties reproduced. Screened prompt effects reproduced in size in 4/8. At 60 on the server, loaded 0.598 s became 0.249 s. The prepared native crouch at 30 on HC changed from 0.546 to 2.021 s to half a metre. Five SAFE readiness counts missed. |
| [C](probes/body_floor/review/c/review.md) · [cells](probes/body_floor/review/c/comparison.tsv) | 160/184 | Nine run-entry, eight half-metre and seven two-metre misses. Both HC crouch gains shrank, the 60 server queued upright run changed sides relative to the hop. An explicit crouched stop slid up to 1.234 m in replay. |
| [D](probes/body_floor/review/d/review.md) · [cells](probes/body_floor/review/d/comparison.tsv) | 1,051/1,072 | 21 misses. At 60 on the server the upright 90° native half metre changed from 1.0555 to 0.9405 s. The crouched rear launch gap to 2 m fell from 1.093 to 0.9685 s. Off-axis launches showed idle in 477/480 versus 480/480. The duplicate control split by 0.799 s when idle frequency crossed half. |
| [E](probes/body_floor/review/e/review.md) · [cells](probes/body_floor/review/e/comparison.tsv) | 109/116 plus 12/12 request delays | Seven median and five gap misses. Loaded ready count 229 → 231 of 240. The 30-cap combined wound gap switched from +0.5485 to −0.0195 s. Five maximum slides differed. |
| [F](probes/body_floor/review/f/review.md) · [cells](probes/body_floor/review/f/comparison.tsv) | 218/230 | Twelve timing medians, 21/412 motion medians and 6/38 contrasts missed. Both extrema met tolerance in only 119/188 timed and 369/412 motion cells. All clearance counts matched. |
| [G](probes/body_floor/review/g/review.md) · [cells](probes/body_floor/review/g/comparison.tsv) | 180/198 | Six of 52 headline timings missed, all sight-to-shot intervals. Seven of 36 further checks missed. Two gaze samples exceeded the nominal 3 s cutoff. The turn clips again caused no turn and 144/144 off-axis soldiers fired outside ±10°. |
| [H](probes/body_floor/review/h/review.md) · [cells](probes/body_floor/review/h/comparison.tsv) | 50/52 | At 30 the first shot anywhere with direct Mrun changed from 3.6965 to 3.8000 s, and the native walking shot from 3.246 to 3.421 s. The native tactical-pace exception was outside the planned reader. Neither panel had an AI shot in the driven stride. |

## Resume

All eight author branches were pushed and merged here with separate merge commits after review. The last commit column pins each author submission. [Replay instructions and offline recount](probes/body_floor/README.md#index-and-recount). No pending worker or test wiring. No gameplay change, player playtest, integration into master or pull request.

**Coordinator handoff.** A three-way check against `750c760` conflicts in [the queue](README.md). Preserve both new rows for first contact and close contact from master and use this branch's body-floor row. The highest-value missing observation is a moving start at an actual hop refusal. Keep the same frozen baseline for reproductions. Test later route-planner changes separately.

| Part | Branch | State | Last commit |
| --- | --- | --- | --- |
| A | `codex/body_floor_a` | replayed | `b05f777355` |
| B | `codex/body_floor_b` | replayed | `69ac534136` |
| C | `codex/body_floor_c` | replayed | `40d174c398` |
| D | `codex/body_floor_d` | replayed | `645469bc54` |
| E | `codex/body_floor_e` | replayed | `ed0623d5d0` |
| F | `codex/body_floor_f` | replayed | `a3abeb7eb2` |
| G | `codex/body_floor_g` | replayed | `2025a3ebb4` |
| H | `codex/body_floor_h` | replayed | `2affeaf68b` |
