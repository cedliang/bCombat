# Native ATTACK and useful cover · Codex

21 December 2026 · Independent implementation on `codex/attack_tactical_authority_codex` · [Design and handoff](../plans/attack_tactical_authority_codex.md) · [Reproduction](probes/attack_tactical_authority_codex/README.md)

**Playtest the narrower travel rule at `a5a92aa`.** Restoring the individual combat mode in the same call worked. Interrupting every fresh reactive planner leg was too costly. In the withdrawal test, an 8 m trip with cancellation bought zero extra physical arrivals and lost 14 of 16 opportunities to regain sight compared with the parent. Keep the more selective version and judge recovery in play. Treat the independent three-second pause as a lower-confidence experiment. It sometimes protects recovery. There is little evidence yet of more effective fire from the position.

## Starting evidence

All builds here descend from `ceb886e9e97ce8be49ad704b229d7687ddd8e11e`. I used the historical studies and their existing controls, including the following.

- Claude `7bf6152` and `3a0f7c0` established that a brief change to individual BLUE could end an active attack. The coordinator's recount of the first baseline series and the playable prototype found 55/121 and 55/86 physical arrivals for ATTACK at claim, including 8/45 and 13/27 without hops. A different denominator after cancellation mixes execution and selection.
- Gemini `96315a8` and `5f6f30e` found real pursuit costs from preventing native engagement. The extended mode, speed cap, fallback locks and finishing nudge each change execution. I rejected the repeated mode override, prolonged hold-fire and extra AI locks. They increase the number of states to restore and were unnecessary for the controlled first leg. Native fire can continue through an individual speed limit.
- OpenAI `8e6e85d` established that the owner and the position can diverge. I verified the coordinator review manifest and counted 40 displaced holds in 410, 19 with sight before crossing and 32 beyond it. Only three had stationary screened sight at the first stationary observation, eight at any stationary observation. This motivated a short period of reconsideration and rejection of blanket restraint. The earlier study's observer, not its command interventions, supplies the main outcome measurements.

The reports are retrievable with `git show REV:docs/research/FILE` for `attack_authority_claude.md`, `attack_lease_playtest.md`, `attack_authority_gemini.md`, `attack_authority_gemini_proto.md` and `attack_authority_openai.md` at the respective refs. The two historical Gemini refs were local. The review is at `/home/ced/Projects/bCombat/tmp/attack_authority_review/` on dev2.

## What changes in one frame

Loaded RED controls, eight isolated groups per fresh mission. One subject per group. The test offered a lateral doMove at 17 s. The closer approximation to travel disabled TARGET and AUTOTARGET, cleared watch and set speed to 20 for ten seconds. It applied no arrival STOP. Count a physical visit within 2 m. Return is first sampled ATTACK from half a second after issue. The unmodified control generally remained in ATTACK.

| Sequence | Visit within 10 s | Within 35 s | Median return among returns | Shots over 35 s |
| --- | ---: | ---: | ---: | ---: |
| Bare doMove under ATTACK | 0/8 | 0/8 | continuing | 271 |
| BLUE, doMove, restore in call | 7/8 | 8/8 | 12.20 s | 261 |
| BLUE, doMove, restore next frame | 7/8 | 8/8 | 12.75 s | 262 |
| BLUE, doMove, restore at 3 s if still BLUE | 8/8 | 8/8 | 11.56 s | 251 |
| BLUE, restore, doMove in call | 8/8 | 8/8 | 11.94 s | 251 |

Every interrupted travel lane saw ATTACK again. Without the targeting and speed treatment the last sequence made 3/6 visits by ten seconds, 4/6 by the end. The one-frame sequence made 3/6 and 5/6. The longer one made 4/6 and 6/6. A mode change does not guarantee arrival. Releasing after issuing doMove, waiting a frame or using a remote restore provides no clear advantage. Same-frame restoration also avoids owning an individual fire policy across an interruption. The engine can still change that policy later.

### Concealed orders

Four unloaded and four loaded parent missions reproduced the earlier STOP → ATTACK → private doMove at 12 s → optional doFollow at 17 s → opponent death at 23 s. All 32 assignments per environment remained masked until death. In each environment, all four private Moves left alone ended with the right plan and more than 10 m progress. All four with doFollow lost the plan and failed to gain 10 m. Both a repeated STOP and the original STOP survived 4/4 without hand-back and 0/4 with it. A real order can be completely invisible.

In the two loaded BLUE panels all 14 private Moves surfaced as MOVE, accompanied by DoNotPlan in the controlled reads. All 14 original and 14 repeated stops exposed STOP. Leave every such command to its owner. An active travel claim cannot certify the destination. The first travel-only field arm yielded to JOIN four times and MOVE once. In the latter, `61a7116c6b-8`, W5 at 39.134 s, the target point was stale and the claim already had a hop. Whether this command was a genuine mission duty is unknowable from that poll.

A later order can still be buried under an ATTACK during an ordinary hold. I kept the parent's cleanup rule because otherwise an undisclosed old STOP can strand a soldier. Cancelling an attack solely for cleanup can break pursuit. Neither discarding the claim nor blindly following is generally safe. A mission needing absolute priority for indistinguishable orders needs an explicit signal. This ambiguity is separate from the editable group waypoint convention.

## Withdrawing opponent

Four missions of eight explicit incoming-fire offers per build. Hops, initiative, scripted pursuit, Halt and smoke off. This isolates planner movement. No actual incoming pressure. All 32 per build had ATTACK at claim. At 20 s a new barrier between the subject and a relocated living, harmless target blocked all first views. Half the original walls remained. At 43 s all walls disappeared. Keep every assignment. The sight measure requires a fresh personal estimate within 2 m of truth and a current eye or aim VIEW over 0.5, using truth only in the observer.

| Build | Visits by withdrawal | Controller arrivals | New view before reopening | New view on 8 m trips | New view on 18 m trips | Primary rounds with confirmed sight during obstruction |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Parent | 23/32 | 28/32 | 30/32 | 15/16 | 15/16 | 246 |
| Broad cancellation `2491600` | 26/32 | 27/32 | 11/32 | 1/16 | 10/16 | 80 |
| Short quiet legs exempt `a5a92aa` | 29/32 | 31/32 | 27/32 | 13/16 | 14/16 | 275 |

All three recorded ATTACK in 32/32 after withdrawal. No hold pause activated. The broader build eventually moved over 3 m in 29/32, yet often searched without seeing. In its first mission W0 held STOP until about 26 s, then turned under ATTACK and stopped near the old wall. On the parent W0 moved around it much sooner. These are separate trajectories. The command can return without a useful view. The short-leg exception uses the existing 12 m hop range and the ordinary suppression threshold, with neither boundary estimated as an optimum. The narrower build still interrupted all 16 long legs. Its better contact result at 18 m cannot be credited to the new short-leg rule.

## Restraint without cancelling ATTACK

In each of three missions per arm, four actors already holding cover received a later RED stimulus. Two received a fire request. Two got a subsequent private Move. Compare with the same parent and hop setting. Diagnostic restraints start only if stationary under ATTACK with unrestricted speed. They end at 27 s unless another cap superseded them. Firing totals include the rest of the encounter. This is a mechanism check with passive opposition.

| Diagnostic arm | Displaced over 3 m during ATTACK | Mean personally seeing, 21–27 s | Screened, 21–27 s | Primary shots after offer | Private plan at end |
| --- | ---: | ---: | ---: | ---: | ---: |
| Native | 8/12 | 63% | 37% | 170 | 6/6 |
| One cancellation | 5/12 | 31% | 64% | 143 | 6/6 |
| Speed zero | 3/12 | 8% | 87% | 76 | 3/6 |
| Speed 0.01 | 1/12 | 15% | 71% | 117 | 6/6 |

These are whole-hold displacement counts. Offers are clustered in missions. Both speed limits risk exchanging observation for shelter. I rejected a continuous cap and all hold cancellation. The near-zero value allows cleanup to recognise an unrelated zero. The candidate also releases before a physical fire pause can snapshot its speed. It never forces a weapon or posture.

## Independent field missions

Nine missions per build, three each of routed YELLOW and RED without damage, plus waypointless RED with damage and an additional mobile opponent. Each mission assigns twelve west soldiers, three fixed opposing riflemen and, where applicable, the fourth opponent. Only west is in scope. Keep the first four builds as one mechanism comparison. The last two are follow-ups with additional callback timing. The observer uses 0.25 s polls and events. These are separate encounters, with shared conditions within a fight. Every setting, injected input and runtime identity is in the archive. The executable, command timing and checkout supplying the mission are separate.

| Arm | Revision | Claims / requests | Arrivals | Visits for ATTACK at claim | Same excluding direct starts | Holds displaced / overlapped / total |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Pinned parent | ceb886e | 219/220 | 172 | 40/61 | 12/30 | 19/48/170 |
| Early travel only | 26ea73a | 261/262 | 214 | 50/68 | 16/31 | 19/49/210 |
| Early hold only | 4ba5b77 | 260/260 | 206 | 33/56 | 9/23 | 13/38/198 |
| Early combined | e843f0a | 220/221 | 163 | 37/45 | 13/17 | 8/27/159 |
| Broad combined with stricter permissions | 2491600 | 196/196 | 160 | 20/23 | 7/9 | 5/21/159 |
| **Playtest** | **a5a92aa** | **234/234** | **179** | **28/48** | **9/21** | **11/33/179** |

A visit is a body position within 2 m during a tracked trip, before the first ending, replacement, death or 80 s. A controller arrival can stop short and a physical visit can fail to establish a hold. The first recorded method defines a direct start. Keep refusals in the non-direct denominator. Later ATTACK is a different cohort. Among 48 already attacking claims on the playtest build, 31 had a controller arrival, six timed out, four were censored, three suffered classified drag, two were preempted, one yielded to an exposed order and one died. Of 18 starting with moveTo, eight had a controller arrival and seven visited. Both starting with doMove visited. There were 27 direct starts, with 19 visits. Only one more claim saw a new attack during travel and it started with a hop.

**Physical protection.** In a separate 15 s follow-through from claim, allow entry *after* controller cleanup, stop on death, next claim or 80 s. Require a poll within 2 m with two of three torso rays screened by named barriers against every surviving opponent. Across all claims the six arms respectively achieved 149/219, 195/261, 180/260, 156/220, 149/196 and 163/234. Among those attacking at claim it was 34/61, 47/68, 31/56, 34/45, 20/23 and 24/48. Conditional median times were 3.81, 4.82, 3.52, 2.92, 4.76 and 3.90 s. No general reliability gain is established.

**Choice and execution.** The playtest build made 912 observed utility comparisons with 229 cover wins. All 234 requests were admitted. These populations differ because decisions can continue an action and launches have other entry points. First methods were 122 doMoves, 93 direct hops, 18 moveTos and one refusal. The parent recorded 841 comparisons, 212 wins and 220 admissions. All four completed playtest interruptions reached the goal and established holds, including two at hop handoff. A fifth attempt exposed MOVE and yielded. This is a small, selected subset. Within 30 s only one of the four was observed attacking again and one fired. The previous broad comparison saw one and seven respectively among 18. Death, lost targets and opportunities compete with recovery.

**Staying useful.** Seven hold-only pauses, four early combined, three broad and eight playtest pauses all selected recovery. The eight on the playtest build spent 21.75 soldier-seconds at the cap, 21.52 screened against the current focus and 2.99 with sight of any opponent. All still sampled ATTACK, all released, and none was left capped or BLUE at 130 s. Three primary rounds during a single pause, W9 in `fad92ec7d7-8`, recorded no opposing impact. A firing task overlapped 16/33 ATTACK holds, a peek six. One of 15 linked rounds under overlapping ownership was screened against the recipient. Two of those 15 came beyond 3 m. On the parent it was one of 40 screened and six beyond 3 m. Across *all* holds joint screened observation was 145.80 of 3,131.62 held seconds on the parent and 143.49 of 3,502.55 on playtest. Stationary open time during holds rose from 191.61 to 212.70 seconds. A lower absolute departure count alone is a poor acceptance test.

| Arm | Primary shots | Outgoing links / screened links | Incoming links | Joint sight s | Open still s | Suppressed s | West / east deaths | Net north m |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Parent | 1,126 | 231 / 12 | 314 | 242 | 1,494 | 1,188 | 1 / 12 | 984 |
| Travel | 1,175 | 221 / 21 | 367 | 304 | 1,677 | 1,180 | 9 / 8 | 1,087 |
| Hold | 1,289 | 242 / 19 | 329 | 295 | 1,763 | 1,094 | 6 / 9 | 1,272 |
| Combined | 1,213 | 203 / 22 | 372 | 287 | 1,609 | 1,196 | 3 / 12 | 1,425 |
| Broad | 1,073 | 265 / 24 | 299 | 259 | 1,233 | 963 | 0 / 12 | 1,035 |
| **Playtest** | **1,029** | **211 / 29** | **294** | **259** | **1,344** | **1,042** | **5 / 9** | **1,041** |

Counts cover the first 80 s. Hits are distinct primary rounds linked to an opposing HitPart within three seconds. Screening uses at least two blocked torso rays against the recipient at firing. Joint time requires that screen and personal sight against the same opponent. Stationary exposure requires under 0.5 m/s and no screen against at least one opponent. Suppressed uses native suppression above 0.1. North is summed displacement including the dead. Opposed time differs, 6,399 s on the parent versus 6,878 s on playtest. Most playtest screened links came from YELLOW routes (23 of 29), with only one ATTACK hold overlap in those fights. RED route outgoing links fell 111 to 83 and incoming fell 170 to 139. All five playtest deaths by 80 s came from a single free fight. Avoid a causal attribution to the rare interventions.

**Subsequent duties.** At 80 s the first surviving stopped follower, otherwise a surviving follower, gets a private Move. Edit or add the group route at 90 s and withdraw opposition at 96 s. Among survivors at 130 s, the parent had seven private plans and seven gains over 10 m in nine, leaders nine gains in nine. The playtest build had eight plans and seven gains in eight, continuing leaders seven gains in eight. No living STOP at cutoff on the parent, early combined or playtest. Earlier travel-only, hold-only and broad had seven, one and two respectively, of which five, one and one lacked STOP ownership. Keep those unresolved. Do not infer a clean release from a visible label.

**A failed movement setup.** The playtest free fight `fad92ec7d7-4` passed the script checks, but all twelve west soldiers remained in `acinpknlmstpsraswrfldnon` at their spawn points for the full 130 s. This is the only such mission in the six panels. It accounts for both observed failures to gain ground after orders. No new intervention occurred there. All six trips timed out, including three under ATTACK. Removing it for sensitivity leaves 28/45 visits on attacking claims and 9/18 without direct starts. Keep it in the table. A separate rerun `bc5d1db6d2-1` restored physical travel, 14/17 controller arrivals, 6/8 visits under initial ATTACK and both later gains. The two interrupted trips there both timed out, one with a visit. No blanket success for the intervention. The original failure's cause remains unverified.

**Runtime.** The playtest field observer timed 5,099 hold callbacks, 775 ms summed across nine 130 s missions. The 297 nested evaluations accounted for 53 ms, 207 planner calls for 16 ms. The largest single hold reading was about 2 ms. This includes nested logging, coarse timer quantisation and host contention. Neither a frame budget nor an incremental cost estimate follows. No global idle handler, new unit thread, persistent mode state or command reassertion. The original local hold array and duty are retained by one delayed callback at a time.

## Controlled compatibility

- The real ATTACK permission panel `bf62249c18` supplied pressure during first dispatch. All three repetitions used moveTo at 25 on a short trip and doMove at 26. They also used doMove for a hit, the retry trigger and the 18 m control. Player predicate, a later speed cap of 2 and a controlled leader kept moveTo. The speed remained 2 at issue. All 24 ended the call in the original RED mode.
- In `a851b3fe5a` the playtest AI controls achieved 12/12 early controller arrivals with hops and 10/12 without. Long initial attacks used doMove in three of three no-hop cases. Short initial attacks kept moveTo in three of three. All three 8 m ordinary walks that gained ATTACK arrived. Only one of the three 20 m ordinary walks arrived, with no sampled ATTACK during those walks. Under the earlier travel policy all four long launch hops already attacking and three later onsets during a launch used cancellation at handoff. Completed short hops did not.
- The corrected player-led predicate panel triggered neither cancellation nor the new cap on 48 assignments. Among its 24 late assignments, 15 displaced over 3 m under ATTACK. Nine of twelve subsequent private Moves ended on the intended plan with over 10 m progress. AI-led controls also achieved nine of twelve. Three losses apiece remain concerning. These scripted arrivals and movements cannot prove human Engage obedience. The earlier `a45f41da6e` pilot applied the player stub to both nominal arms, so use it only as a player control.
- The regular suite exercises preemption, mission speed zero and positive changes, STOP, personal Move, death, local execution on HC and the trip back to the server. A real group transfer used an installed speed snapshot, deliberately isolating transport from the short deadline. A transfer actually landing within a natural three-second pause was not established. BLUE has no scheduled interval in which to transfer ownership. The automated controls cannot qualify Zeus, player orders, JIP or radio side effects.
