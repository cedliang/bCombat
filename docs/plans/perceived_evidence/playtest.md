# Reading the waypoint playtest

[Investigation index](../perceived_evidence.md#investigation-index) · [Recovery swaps](recovery.md) · [Town controls](towns.md)

**14 December 2026.** Control `25f808d` and guarded candidate `6d6039c`, before the follower refresh and the shared route correction. The Linux dedicated probes used Arma 3 2.22.154089 with CBA. They test explanations for the Windows observations. They cannot recover the commands from that session.

## Human observations

- **9A, sound at activation.** Two scouts left the route on the candidate. The player saw Scout A engage and no sign that Scout B saw the enemy. The leader and M3 kept going east. On master M3, outside the initial scout pair, received ATTACK. The leader appeared to redirect to the cue. The camera alone cannot distinguish a new group waypoint from a personal order.
- **9B, established travel.** The same split between the two scouts and the two members continuing east on the candidate. On master the leader and another soldier received ATTACK and moved toward the threat. In quiet **9C** both squads went to the waypoint.
- **8A, unchanged north route.** On master the leader, M1, M4 and M5 appeared to reach the fourth or fifth piece of cover before fighting. Two members lagged by roughly 100 m under ATTACK. One, possibly M2, eventually walked the other way and ended an estimated 300 m from the group. The candidate appeared to fight earlier.
- **8B, eastward edit.** The player again saw M2 and M3 far behind on master and the main element continue on the old axis after the edit. The candidate appeared more faithful to the route overall. There was no paired Windows measurement of the original leaders.

The player also saw fewer autonomous ATTACK labels in YELLOW and fewer simultaneous movers on the candidate. This suggested earlier detection or a switch to COMBAT, and the possibility that stationary soldiers were watching. The [quiet movement controls](recovery.md#movement-without-contact) and [fresh information experiments](movement.md#give-the-observers-genuinely-new-information) tested those explanations separately.

## First contact and progress

The opening 75 seconds of 8A and 8B have identical setup. Scripted reports on the opposing leaders arrive at the outset. The two sides are invulnerable and the opposition cannot travel. The table pools three fresh missions of each scene per build, taking the mean over six missions. Unit state is sampled roughly every 0.21 s. First shot and counts come from FiredMan, excluding Put and Throw.

| West | Master | Candidate |
| --- | ---: | ---: |
| Group report available to all six, seconds | 0 | 0 |
| All six in COMBAT, seconds | 0.56 | 0.44 |
| First west shot, seconds | 0.84 | 0.85 |
| Different members firing in first 15 s, including leader | 4.33 | 4.83 |
| Nonempty assignedTarget, % of person samples | 19.8 | 68.3 |
| Stationary below 0.3 m/s, % of person samples | 60.2 | 71.8 |
| Team shots in 75 s | 91.3 | 131.5 |
| Mean north gain per soldier, metres | 54.6 | 44.7 |
| Leader north gain, metres | 76.7 | 56.5 |

A sustained assignment does not prove continuing sight. A fired event does not identify a target or prove effectiveness. M1 accounted for 171 of the 241 extra shots across these six runs. The leader fired 38 vs 37 in total. Neither stock arm showed ATTACK in these twelve runs. Both fired frequently under MOVE. Do not infer that everyone fired earlier or that ATTACK is impossible. The earlier larger RED benchmark in docs/plans/perceived_evidence.md recorded more ATTACK on the candidate.

Master's recovery code issued 37 individual moves and 78 follows while the sampled units already had MOVE before removal. Guarded recovery issued zero. Swapping recovery between builds in three 8B missions per cell kept the high assignment share with the candidate (64% using the old recovery, against 16% on guarded master). More soldiers followed the edit with guarded recovery on either host. Across the two stock 8A arms every soldier gained at least 10 m north after removal. This is a low bar. A soldier can cross it and remain far apart. See the larger reciprocal recovery study in the branch's implementation record for the magnitude of the movement effect.

## Turning and splitting the group

The mission edits the existing waypoint 75 seconds in. In the initial three 8B missions per stock arm, 3/18 soldiers on master and 16/18 on candidate gained 10 m east in 50 seconds. In two candidate missions the original leader still went north.

A separate comparison on the candidate kept guarded recovery throughout. It logged the cover release in bcombat_fnc_task_rejoin. All six ordinary runs reissued the original north point as an individual move for the leader. The north plan remained 40 s after the edit in all six. Two included an actual replay after the waypoint was already east. Four had only earlier replays. The group score often showed five of six gaining ground east.

An experimental mission substituted doFollow self at that precise release for the original group leader and only for the known north goal. Five of six runs exercised that substitution. All five and the one unexposed run showed the new east plan. Mean final distance from original leader to farthest member fell from 200 to 38 m across the two six-run sets. These independent missions include AI variability. This experiment knows which point came from the mission. Production cannot assume that an arbitrary individual move belongs to the group from the coordinates alone. Test explicit player and script orders, canceled and edited waypoints, and interruptions before generalising. The handback is common to both builds.

## What ATTACK shows

One of four extra missions excluded both sides from bCombat. M2 and M3 entered ATTACK at 3.54 s while YELLOW. Immediately after the opposition was deleted their assignment and attack-target fields were empty, yet ATTACK was still sampled 19.47 s after deletion. Both later moved east. The addon remained loaded and the scenario used its original scripted report. This supports an engine contribution. It does not establish the cause of the Windows outlier.

In three missions of each sound condition per build, every master leader and no candidate leader received bCombat's initial scout order. The candidate sent two followers in every 9A and none in these 9B replays. The Windows observation of two in 9B is a useful reminder that member eligibility varies. In onset-mo-2 the initial scouts were the leader and M2, then M1 and M3 received ATTACK around 24 s. In onset-cg-0 both scouts received ATTACK around 35 s. One fired. The SCOUT label records dispatch at the cue. Later commands can change. The quiet control is from human observation and the prior single pack check, with no new 9C runs here.

## Reading the diagnostic records

- runs.csv and units.csv give event times in seconds, distances in metres and percentages of samples. Missing event times mean no event recorded in the window. Member 0 is the initial leader. Positive x is east and positive y north. Target flags aggregate across the three opponents. first_seen_field is the first positive time field and cannot establish independent sight. attack_n counts soldiers ever sampled under ATTACK. ten_after counts soldiers reaching a 10 m displacement along the requested axis at any time in the observation window.
- turns.csv checks the original leader's expected destination 40 seconds after editing against the new goal and old goal separately, with a 3 m coordinate tolerance. Gains and maximum gap use the end of the 50 s window. A blank return count means the cover path was not instrumented.
- advance and edit correspond to 8A and 8B. onset and established correspond to 9A and 9B. mo and cg are master and candidate with their respective recovery routines traced. mg and co exchange only recovery. excluded means all nine soldiers checked outside the addon's scope. coveredit-cd and coveredit-cy are the ordinary and experimental cover releases. The final numeral indexes independent missions, without matched random seeds.
- The original `waypoint-playtest-diagnostics.zip` recorded scenario times in seconds. Command and shot positions are absolute, while sampled displacements use [1500,1800] as the origin. Its mission and run names below identify counterexamples. The comparisons here stand on their own.
- Builds use the bundled PBOs from 25f808d and 6d6039c, with full detail enabled on the dedicated machine. Instrumentation and server scheduling can change behaviour. These are small diagnostic samples, with no claim about Windows incidence or performance.

## Trying to disprove the initial reading

An additional four opening runs per build compared master with tracing around its reveal commands (focusadvance-mt) against the candidate (focusadvance-cg). Combining these with the original six per build gives ten opening windows each. Only the initial 75 s matter here. The focus runs truncated the second phase, so ignore the mission's final recovery score in those traces.

| West, ten missions per build | Master | Candidate |
| --- | ---: | ---: |
| Median time for all six to enter COMBAT | 0.42 s | 0.42 s |
| Median time to first shot | 0.80 s | 0.79 s |
| Mean assignment share | 18.5% | 65.8% |
| Mean stationary share | 59.9% | 69.2% |
| Mean shots per team | 93.7 | 116.8 |
| Mean north progress per soldier | 58.3 m | 50.6 m |

Medians round from the sampled times. One candidate mission was silent through 75 s, so its first shot ranks later than the other nine. M1 accounted for 150 of the 231 additional shots. These missions do not show a consistent head start in acquiring the first contact. They do show a difference in how long a target is assigned.

- In the four traced master runs the old reveal routine's glanceAt on an estimated position immediately left a previously assigned target empty 34 times in total (OBSdrop index 3). Another four master missions skipped the routine's gaze commands while retaining its reveal calls (focusadvance-mn). Assignment share rose from 16.7% to 40.5%. Switching off enhanced reveal on master altogether (focusadvance-mf, four runs) gave 35.5%. The scripted mission report still occurred in every cell. These comparisons support one mechanism for the difference. Other watch and focus changes, stochastic behaviour and reciprocal changes in enemy behaviour also matter.
- In focusadvance-cg-2 the candidate M2 and M3 went under ATTACK at 5.73 s. Their final gaps were 82 and 72 m. The leader advanced 123 m. West fired zero shots and east first fired around 70 s. The configuration can still produce the split seen on Windows. A large north score can accompany a poor encounter.
- In focusadvance-mf-2, master with enhanced reveal disabled, old recovery issued M2 three personal moves to [2047.86,1793.8] during ATTACK. The mission goal was [1500,2200]. The first order was roughly 537 m from M2 and almost due east. The same routine ordered M3 to follow M2. The point was already in the engine plan. Distant plans also occurred in excluded-edit-cg-0 and focusadvance-cg-2 without any recovery command. M2 never covered that distance in the diagnostic. His Windows route is unknown.
All 62 diagnostic missions reached their endpoint with no harness-reported SQF error. The server logged the existing startup content and animation warnings. These were diagnostic observations only.

## Windows scenario display

In the original five-mission pack the camera worked but H produced neither labels nor a score panel. Scripted camera HUD suppression was the suspected cause. The v2 missions explicitly restored HUD drawing, moved the panel to the upper left and separated H (mission annotations and panel), V (camera) and F8 (session-only developer overlay). The original missions had no forced CBA setting. The developer overlay had its own 150 m range. Ten automated mission runs passed, including F8 setting changes. Those tests could not verify Windows rendering. These keys belonged to the diagnostic missions.
