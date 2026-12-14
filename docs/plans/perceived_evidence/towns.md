# What happens when the next soldier cannot move?

[Investigation index](../perceived_evidence.md#investigation-index) · [Further town experiments](movement.md#dense-towns-and-a-soldier-walking-in-circles) · [Launch and interruption tests](movement.md#a-separate-loss-between-acceptance-and-travel)

**14 December 2026.** Initial comparison of master `25f808d` with guarded recovery `6d6039c`. Both predate Moving leader and the shared route correction. Dedicated Arma 3 2.22.154089 with CBA. The original evidence bundle was `town-and-cover-evidence.zip`.

## What was reported

In Windows playtesting in Neochori a squad with a MOVE order remained almost stationary for 60–120 seconds. One soldier appeared to turn in a tight circle as the others waited. A second attempt in Lakka also stalled. The user raised the possibility of placement problems in a dense area and a related concern about simultaneous individual cover moves. The original coordinates, precise Zeus placement and command history were unavailable. The instrumented runs below were constructed separately.

## Neochori and Lakka

The first street start in eastern Neochori reproduced the reported pattern on the guarded build. The following observations refer to M2 in that run.

From 50 s to 180 s M2 travelled 57.88 m in the horizontal plane and ended 0.67 m from the point where the interval started. Its path wound seven net turns around [12610.6,14321.9], staying within 1.75 m of that point. The leader, M1, M3 and M4 each travelled at most 0.11 m. M5 moved about 8 m. The leader reported REPLAN throughout those 130 s. M2 switched between several reported states. No target assignment or recovery issue. Without bCombat on the same layout M2 travelled 48.73 m in the same interval, ending 2.17 m away. Neither run tests an infinite wait. The forward waypoint was still active at 200 s.

Three Neochori and two Lakka routes, with mirrored initial ranks, per setup. Each mission has five groups of six. Two fresh missions per setup and arm. For the main comparison there are 30 group journeys across six missions per arm. Outcomes within a mission are correlated. These repeated stress cases cannot estimate prevalence in ordinary missions. Full-detail runs use the bundled PBOs with command tracing on the matching recovery helper. The no-bCombat comparison uses CBA with an empty addon directory. No enemy, WEDGE, COMBAT, YELLOW, NORMAL. Original group leaders and roster retained throughout. The three starts were a street, a further approach and a street with M2 in a nearby engine building position. Other start points were chosen using approximate terrain footprints. A building slot is a placement stress test. The tests do not simulate the Zeus UI.

A **near-freeze** requires the same five or more of six soldiers each to stay within 5 m of their own position at the start of a continuous interval. The first MOVE must remain active, with the leader at least 40 m from its goal throughout. Started windows every third sample, using all observations to test the whole interval. Sample gaps at most 0.31 s. A turnaround or a detour that merely ends near the start does not qualify. We measured group gain as the average reduction of each soldier's horizontal distance to the waypoint. Separation is the maximum distance of any original member from the original leader at the end.

| 200 s window | ≥60 s | ≥120 s | All six ≥60 s | Mean gain | Mean separation | Separation >100 m |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Master | 0/30 | 0/30 | 0/30 | 178 m | 122 m | 23/30 |
| Candidate | 11/30 | 8/30 | 10/30 | 74 m | 33 m | 0/30 |
| Without bCombat | 13/30 | 10/30 | 12/30 | 65 m | 28 m | 0/30 |

- Candidate minute-long events occurred in 4/10 street, 2/10 approach and 5/10 building cases. Eight were in Neochori, three in Lakka. The longest qualifying minute-scale event was still in progress at cutoff in nine cases. The most restrictive all-six test gives essentially the same conclusion. The candidate groups without a minute-long stop averaged 98 m, against 97 m in the corresponding no-addon subset. This last comparison conditions on outcome.
- On street and approach routes, putting the guard into master gave 8/20 minute-long stops. Putting the old routine into the candidate gave 1/20. At 180 seconds the guarded master averaged about 65 m of gain, the candidate with old recovery 159 m. Their final separations at 190 seconds averaged 33 and 131 m. Old recovery issued 2,504 orders over the 30 ordinary master journeys and zero on the ordinary candidate. Improved group progress can conceal individual failures.
- The candidate street AWARE control had 0/10 minute-long freezes. Two of ten unloaded solo COMBAT leaders stayed within 5 m for over a minute, both on the central Neochori route. A solo actor can get stuck. Being in a group is not required for every delay.
- Two pairs of master groups approached each other within 10 m, starting 90 s and 124 s into those missions. No candidate or no-addon groups in the main comparison came within 35 m of one another. Two isolated position discontinuities exceeded 3 m, one on an approach without the addon and one on a candidate building start. Neither occurred in the highlighted street example. This is a dedicated stress test. Neither host load, engine animation nor placement is perfectly matched to a Windows client.

## Simultaneous movement to cover

Four fresh missions per arm. Each has four separate VR fields with a west group of six and an active MOVE. All west soldiers were exposed at the cue. Both sides are invulnerable. The tests start shortly after the waypoint is issued. Short and long assigned cases exercise actual cover execution with explicitly supplied, distinct destinations. Shared pressure delivers the benchmark's simulated incoming event to all six in the same frame, five times at two-second intervals. Each soldier chooses a response. Live contact uses three stationary opponents. It does not guarantee identical pressure across members. No terrain or enemy state from the main city runs was used in these VR tests.

| Case | Master | Candidate |
| --- | ---: | ---: |
| Short assigned moves, reached a screened position | 24/24 | 24/24 |
| Long assigned moves, reached a screened position | 20/24 | 20/24 |
| Shared pressure, reached a screened position | 24/24 | 24/24 |
| Live contact, screened near first cover choice | 20/24 | 21/24 |
| Live contact, mean exposed share | 40.3% | 36.6% |

A physical success here requires at least half a second continuously inside 3 m of the first requested destination and screened from all opponents by the benchmark's geometry check. The search window extends through 1.5 seconds after the first task outcome. It does not require remaining safe for the rest of the mission. The exposure metric counts samples with an unobstructed line from at least one opponent to the stance-adjusted sample point. It does not evaluate visibility through smoke, incoming hits, or survival. In the live case run-level exposure ranged from 30.2–46.8% on master and 34.4–39.5% on the candidate. The difference is inconclusive. Full-window shared-pressure exposure was 62.8% versus 64.3%. First-ten-second exposure was 29.0% versus 28.7%.

All six moved toward active cover goals simultaneously at the peak in every short and shared-pressure run on all four arms. Each had to move and reduce distance to its current cover goal by more than 1 m/s over the same two-sample gap. In the shared-pressure scene all 24 soldiers per stock arm chose a Direct Cover Hop. Median first screening near the target was 2.5 s in both. The candidate logged 22 arrival outcomes and two order-replacement outcomes despite 24 physical successes. On the long moves five simultaneous movers were recorded in every original run. The old routine issued 125 individual commands across the ordinary master and candidate with old recovery. Zero coincided with an active cover task or movement claim at issue. Other effects before or after a task remain possible.

### A distinct simultaneous-launch problem

In every original long case one soldier, M1, lost its accepted task before travel. The request and execution checks are in addons/main/lib/task.sqf near lines 295 and 1605. The order comparison is in addons/main/lib/movement.sqf near line 316. A scheduled cover task can inherit a changed formation role between admission and launch. The recorded command still says MOVE.

A second experiment used only long moves. It varied the order of submission and which soldiers had tasks. Actual scheduled order varied further. In one candidate run the leader issued its own cover move in frame 243. The formation-leader indices changed from 010345 to 012345. In frame 244 M2's order changed from FORMATION PLANNED to LEADER PLANNED toward the original group goal, and the accepted move was dropped. Three of three reversed candidate runs lost M2, one of three forward candidate runs lost M4. All followers launched when only the five followers were requested or only M1 was requested. No such prelaunch loss in the six corresponding master forward and reversed fields of this second experiment. The original 16/16 setup shows the issue on both builds. Timing matters.

A third comparison queued only M1 in four simultaneous fields. In six missions across both builds, 6/6 untouched requests launched. Sending the leader to cover, sending the leader to its exact waypoint again, and directly giving M1 its own order to the waypoint each blocked 6/6. The direct M1 command initially showed DoNotPlan while the other two immediately promoted M1. At the scheduled check, all 18 showed MOVE, LEADER PLANNED, the original group point, and M1 as its own formation leader. These tests support keeping the external-order veto. A coordinate match or a short delay alone cannot license a retry. The earlier formation research at 5f572e0adb3f73bba25a4dfc07f27173ecb3623d describes immediate changes of formation leadership.

## Mission-only diagnostic interventions

To probe the suspected bottleneck, the first street layout was repeated in fresh candidate missions. At 78 s check that the leader and M2 have MOVE, the initial waypoint is still active, its goal matches the leader's plan and the leader is more than 65 m away. In separate arms observe, have M2 follow the leader, temporarily separate M2 or M1 into its own group for the remainder, or have the leader repeat the existing point individually. At 120 s move the original group waypoint 140 m east of the leader. Finish at 151 s. These are experimental actions by the scenario, never proposals to change group membership or take orders away from a mission.

On Neochori east, in the 42 seconds after the intervention, use at least 10 m gain by the leader toward the unchanged goal. The measured counts were 0/3 left alone, 0/3 after removing M1 from the group, 3/3 after removing M2, and 2/3 after asking M2 to follow its own leader once. In the separation experiment M2 itself barely moved during those 42 seconds. These paired roles argue that membership and the stuck soldier's role mattered. They do not identify Arma's internal wait condition. This was a selected site, with three runs per condition. No general rule should nominate M2, break up a group, change behaviour or redirect a stationary actor.

Across all five routes, repeating the leader's waypoint as an individual move produced at least 10 m leader gain in all 15 attempts. One of the eastern Neochori groups was already moving normally at intervention. After editing the waypoint, **0/15** retried leaders ended with the eastward plan, against **15/15** in the untouched arm and **15/15** after ordering M2 to follow. Physical gains of at least 10 m east occurred in 2, 11 and 13 trials respectively. The plan and travel measures are separate. The follow experiment used only mission-owned groups with no competing individual orders. It cannot establish safety for arbitrary scripts or player orders.

## Assessment

Treat excessive stillness during group travel and cancelled simultaneous cover launches as distinct issues. A bounded attempt to rejoin a formation may be worth testing for a genuinely stuck follower. Establish authority first, validate that the role and all orders are still current at issue, and include replacement orders, ordinary waits, existing cover tasks and native recovery as counterexamples. Leave ordinary travel pacing as a separate design decision after the freeze problem is isolated. Do not treat a single movement threshold as evidence of intent or permission.

## Scope and definitions

Logs distinguish the in-game test endpoint from behavioural success. All 75 server missions completed, including two terrain surveys, 18 main town missions, 12 movement controls, 15 intervention missions, 16 cover missions and 12 launch checks. The harness reported no SQF errors. The Linux server emitted the known pre-init a3_characters_f startup warning allowlisted in tools/run_tests.py. Separate groups share a server and some jobs ran concurrently. The tests do not measure FPS. The HTML controls were exercised on reduced data under JavaScript. No graphical client or browser rendering check was available.

- Arm codes mo and cg are the master 25f808d and candidate 6d6039c builds with their respective recovery routines traced. mg and co swap only those routines. nn omits bCombat. The contemporary branch tip was `c4c1926`.
- cityrpt.csv covers town and group control runs. Read gain180 for equal-duration comparisons with the 190 s controls. near4, near5 and near6 are longest qualifying intervals in seconds. The leadPause figure uses the leader alone. quality.csv includes distances from the nearest other group. single.csv covers the solo controls. orbitrpt.csv contains overlapping 15 s windows used for discovery. Windows can cover the same occurrence. diagnostic.csv covers the intervention tests, lane 2 is Neochori east.
- covergroups.csv and covermembers.csv record the four cover fields. A participant can have both an arrival and a failed task during the same run. The field heldHalf is the physical screening test. The first request defines its destination. In the raw data CUint describes the launch order comparison, CUtravel the formation change across cover travel, CUcause the scripted comparison. In the launch experiment lanes 0–3 are normal submission, reversed submission, followers only and M1 only. In the conflict experiment they are untouched M1, leader to cover, leader to existing destination, and direct order to M1.
- The diagnostic missions used the harness template, switching the world from VR to Altis for streets. The intervention and launch variations applied only to the generated groups.
