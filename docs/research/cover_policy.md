# Restoring reactive cover without losing the mission route

[Investigation record](../plans/cover_policy.md) · [Fixtures, builds and replay](probes/cover_policy/README.md) · [Close of measurement](../plans/cover_policy.md#close-of-measurement) · 17 December 2026

**Play Recovery against CEH first.** I would choose CEH for an ordinary editable-waypoint patrol on the measured evidence. I would develop Recovery for bCombat as a whole. CEH also loses new personal orders that the local owner can observe. Accepting an ambiguous private point would leave that second problem unresolved. Recovery passed the full automated suite and repaired consequential timing failures in the first assembly. Its field performance and cost remain unmeasured. The coordinator stopped runs after the last focused repetition. There is no human playtest or release decision here.

## Which soldiers actually made it?

Both builds chose and admitted cover in all seventeen original launch challenges. Accepted v1.26 started 17, sustained protection in 16 and met 11 later orders. Pinned master started five, protected five and met all 17 orders. Six cancellations involved changed waypoint alignment and six changed formation. Raising the utility of cover would miss this gap.

The following is a **separate five-build comparison** on Arma 3 2.22 dedicated servers. Each build faced the other four in both orders with two independent mission pairs per order. Each scene contributes sixteen missions per build. Lanes within a mission share scheduling. Same-build controls and confirmations are separate. See `cohort.csv` and `contact_missions.csv`.

| Build | Overlap starts | Overlap screens, leader / partner | Joint success under overlap | Joint in live contact | Joint in moving pair | Three reacting |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| A · v1.26 | 248 | 144 / 93 | 72 | 6 | 12 | 26 |
| B · master | 249 | 143 / 88 | 68 | 3 | 6 | 31 |
| CEH · editable precedence | 288 | 144 / 143 | 143 | 30 | 29 | 84 |
| Guarded · observed departures | 286 | 142 / 140 | 138 | 25 | 19 | 62 |
| Combined · Guarded plus reconsideration | 286 | 142 / 142 | 140 | 22 | 24 | 73 |

Each pair column has **144 pairs** or 288 soldiers. Starts count actual first travel or animation calls across attempts. A screen requires approaching the issued destination, proximity and both sampled lines blocked for a continuous second. Joint success also requires the original members to travel over ten metres under the right later plan with the group restored. The last column requires all three first decisions to deliver protection and **everyone** in the group to obey, in 96 assigned groups. Only overlap and the three-cue column supply reactions. The assignments cannot estimate field incidence.

Count only screens with arrival or hold and the whole second before hand-back, interruption or replacement. Overlap joint successes become **46, 46, 137, 126, 130** in table order. The fresh direct A/B overlap draw actually favoured B, 23 to 19 of 36. The earlier observer favoured A, 31 to 22 of 54. The improvement over both is more persuasive than the size of their difference.

Under overlap the mean time to protection including failures charged ten seconds was 5.17, 5.42, 4.23, 4.24 and 4.22 s. Exposed low-speed time averaged 5.87, 6.07, 3.69, 3.97 and 4.02 s. B had 21 extra admissions and 60 requests without first issue. CEH had zero of either. In live contact CEH actually had 50 extra admissions and Guarded 56 against B's 44. Repeated work depends on the situation.

**How stable is this?** In twelve extra independent mission pairs CEH beat Guarded 19 to 13 joint results in 108 live lanes, ahead in six missions, tied in four, behind in two. Against Combined it lost 16 to 21, reversing an earlier lead. CEH against itself gave 13 to 7 in 54. The ordering of the small live differences is uncertain.

## Returning to the formation

| Build | Moving six | Town A | Town B | Town B protected and obeyed | Town B still on old plan |
| --- | ---: | ---: | ---: | ---: | ---: |
| A | 63 | 35 | 35 | 120 | 30 |
| B | 63 | 31 | 34 | 115 | 41 |
| CEH | 64 | 40 | 44 | 141 | 0 |
| Guarded | 61 | 35 | 35 | 107 | 67 |
| Combined | 60 | 40 | 33 | 110 | 64 |

The first three columns count complete groups of six out of 64. The last two count individuals out of 384. CEH still missed sixteen Town B groups allowing for probable early completions. Conversely all 20 CEH and 48 Guarded individual misses in the normal three-cue panel were short on the **right** plan after twenty seconds. These include 14 and 31 of 128 uncued duties. The long simultaneous control ran on B only. Do not assume every shortfall recovered.

A screen can buy little activity. CEH had 72 long stationary holds without observed sight or subsequent fire in Town B, against 64 on B and 65 on Guarded. In `urban_CEH_B`, second layout, lane 3, member 5 recorded 25.87 s this way in repetition 1. In repetition 2 member 1 accumulated 17.73 s without the paired sight observation yet fired 25 times after shelter. The observer cannot judge useful observation or effective fire. In live contact Guarded had 30 actors firing after protection against CEH's 25, and 46 versus 44 gaining at most ten metres in the lull. See the [participation study](https://github.com/cedliang/bCombat/blob/ae7fb3c14904169495a3e3cc2a69452a12ed2e8b/docs/research/cover_participation.md) before interpreting that trade.

## What earns its place

**Start independently.** A leader yields for up to 0.25 s only to already admitted direct local followers. Alone this raised partner screens from 13 to 19 of 24 while leaders fell from 18 to 12. Keep it with a return rule that survives departure and a conditional native first leg for a follower whose leader is already diverting. With the same return policy, adding the wait raised repeated joint success from 28 to 36 of 36. Restoring that native leg separately raised it from 25 to 36. It also reduced successful single partner hops from 14 to one. In five matched over-budget pauses the wait reduced joint success from five to one. Keep the bound and watch animation quality.

**Separate two compatibility questions.**

- An eligible self-led AI plan within 0.1 m of an active MOVE can be an editable route or a settled private obligation. CEH chooses the route even alone. All 24 detouring solos lost the matching private point, all 24 untouched twins kept it. Matching team points can fool ownership too. In the separated pair test CEH and Guarded each turned 24/24 editable pairs and each kept **0/12** fixed team duties. B kept 12/12 fixed duties and turned 0/24 against Guarded. Distinct points and player orders remain mandatory.
- A **new** Move can supply additional evidence. In both direct seventeen-case comparisons CEH protected 11 and obeyed 14 against B's six and 17. CEH lost prior matching personal and team points and the new same-point Move during admission. Between trips, the group reported a MOVE in all 18 personal interventions. Without a new cue both policies obeyed all 18. With a second detour CEH kept zero and Resume kept 18. Both took all twelve editable turns in that exercise. The group event omits the recipient.

**Keep ownership bounded.** Recovery retains the common decision, final permission gate, executor and corrected cooldown. Its component results are evidence for individual mechanisms.

- Record the actual direct members on a live departure. Verify at most one native callback per leg. Suspend evidence during a missing initial plan, check once after 0.12 s and never restore a replaced record. A two-person leader can use one observed self-follow for one later incoming detour within ten seconds. It conveys no command authority. Resume improved live turns from 98 to 105 of 108 versus Guarded and 97 to 104 under the older observer. It also missed all six turns after a genuine separation in one comparison, where CEH kept four.
- Watch the first hop through hand-off. Against Guarded, Through recovered 16/16 matching leader and 8/8 matching team assignments from zero during actual playback. All sixteen partner-only orders also interrupted the leader. Yielding has a visible price.
- Let an eligible follower return to its own route when the original leader alone gets a private point. Rally raised complete groups from 5 to 24 of 24 versus Relay on matching leader assignments and from one to twelve of twelve on distinct ones. On an ordinary town comparison it fell from 23 to 17 of 32. Separate trials cannot predict the sum.

One local group command listener, plus a departure listener when needed, serves the owner. Listeners can outlast a claim while the group remains local. Departure, supersession, expiry and locality cleanup retire the relevant records. The cost grows with the roster. The anonymous event and variable delay to native plan publication are the main maintenance risks. Keep the ownership tests before any refactor. In matched transfers all twelve untreated private orders were also lost, alongside the twelve treated orders. All 56 actors passed cleanup and fresh Move checks. That comparison supplies no evidence of an additional transfer loss.

**Cost.** In eight worker observations per build a 36-cue burst averaged 77.62 ms on B, 72.12 on CEH, 81.50 on Guarded and 81.25 on Combined. Same-build differences reached 7 ms. The isolated twelve-person alignment scan rose from 6.71 µs on B to 47.00 on Guarded and the group MOVE callback from 39.14 to 59.41 µs. The scheduled yield is separate. The average accepted leader gate moved from 0.237 to 0.382 s. Recovery adds callback work. No measured frame budget for that build.

**Leave reconsideration separate.** Combined rechecks eligibility and makes one fresh common choice after a confirmed edit. In 360 forced challenges it compared again 173 times, made 169 additional searches and delivered 76 active-trip screens on 79 starts. In the separate timing exercise 36/36 leaders gained shelter against zero on Guarded. First calls averaged +1.38 s. Leader exposure fell from 11.64 to 4.06 s. Forty of 204 followers fell short at twenty seconds, all on course. All 240 people obeyed by 62 s. There were zero reconsiderations in the balanced field block or during 1,620 unprompted moving-objective writes on Combined. Revisit it if missions often edit in that narrow interval.

## Diagnostic handoff

All branches below start with `codex/cover_policy_`. Open `index.html` on the coordinator host for six unsigned packages, `PLAY.md`, two Eden missions, the comparison archive and source bundle in `/home/ced/Projects/bCombat/tmp/cover_policy_research/`.

| Branch suffix | Revision | Automated status |
| --- | --- | --- |
| `recovery` | `8776677` | Full 80/80 with locality. Focused 9/10 automatic, 10/10 two shards, 8/10 one shard. Three missed opening-hop checks. All 2,160 waypoint outcomes and controls met the subsequent duties and cleanup. |
| `editable_wait_walk` | `209dfd3` | CEH 66/70. Three reproducible compatibility failures. A separate ATTACK setup also failed. Supplemental tests preserve the original failures. |
| `guarded` | `ad45c2f` | 74/74. Two focused hop-method misses. Measured ownership reference. |
| `combined` | `b7abe7b` | 72/75 and 73/75 before 75/75. Three focused method misses. Compare with Guarded only for reconsideration. |

A is `9ad144b`, B is `cfe2799`. Master advanced to `ae7fb3c` without changing the gameplay or harness. The [full record](../plans/cover_policy.md#close-of-measurement) retains failed setups, observer exclusions, earlier candidate failures and the unrun checks. No finalist completed the planned full stock A/B. The master-based candidates retain the cooldown correction and final order check. Recovery has no ordinary field, comparative transfer or cost measurement on its assembled code. None is release-qualified.

Play **Watch the six on street B**, then **Two trips** with and without a personal Move. Compare recovery of the turn, involvement during the hold, unnecessary breaks in smooth hops and where each uncued soldier actually goes. Check player Move and Stop, Zeus, JIP and real ownership changes separately. I would keep B in compatibility-sensitive missions pending qualification and use Recovery for the next compatibility comparison. I would favour a refined CEH if it kept observable replacements and Recovery surrendered the measured ordinary gains. The maintainer still has to decide whether genuinely indistinguishable private points can yield to editable routes.
