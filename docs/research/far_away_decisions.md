# Decisions whose contact evidence came from far-away soldiers

[Research queue](README.md) · 24 December 2026 · Branch `claude/far_away_decisions` on `claude/bench_shipped_defaults` `57e4403` · Tested addon: master `d8aa46d` · [Launcher, observer and reader](probes/far_away_decisions/README.md)

## Question

`bench_stride` never sets the detail distance. With nobody connected its soldiers are beyond it, so bCombat's danger queue, cover search and reactions to fire do not run ([how that was found](../plans/bench_shipped_defaults.md#five-scenes-run-in-far-away-mode)). Four merged decisions used its two contact lanes. Does what they claimed about a squad in contact hold when bCombat really runs, as it does near a player? And why does a squad gain only half the ground there in full detail?

## What the records claim

None of them set a number that would have failed the feature. The quoted sentences are the nearest thing to a criterion. The rows were recounted from the archived runs and agree with the records.

| Decision | Claim about a squad in contact | Runs | Its own test |
| --- | --- | --- | --- |
| [Voluntary positioning](../plans/voluntary_positioning_synthesis.md#matched-scenes) | "All eight stride trials per arm reported the new east plan. The four-moving fraction averaged 0.235 on both builds while the slowest northward gain fell from 51.6 to 44.2 m." [Kestrel](../plans/voluntary_positioning_kestrel.md#orders-and-other-costs): "kept all 12 edited plans", four moving 20.56 → 21.20%, east 34.05 → 36.44 m | `ab1-ed579c68827c`, control `ab1-52f7e3f321e3`. `ab1-5d5ec022cf3b`, control `ab1-9c039f348dbb` | "Loss of real orders calls for revision" |
| [Formation renewal](../plans/movement_fluidity.md#paired-trial) | "Contact remains mixed." YELLOW, three squads: four moving 6 → 11%, slowest north 33.0 → 29.2 m, gain from 24 to 47 s 29.6 → 34.0 m, east 29.2 → 36.1 m, shots 151 → 157. RED: 1 → 1%, 3.0 → −3.8, 16.9 → 6.6, 34.6 → 39.4, 150 → 157 | `ab1-6ad132b07f24`, control `ab1-4cd02764730e` | "A frequent command with no useful motion, lost orders or newly idle shooters calls for a different choice" |
| [Movement and cover combined](../plans/fluidity_cover_playtest.md#paired-sanity-checks) | Four moving 18.3 → 17.1%, all eight edited plans kept, east 31.1 → 38.0 m. "The standalone overlap gain remains unconfirmed here" | `ab1-76578f693dc3`, control `ab1-c723912f0fe8` | None beyond the paired control |
| [Steady travel](../plans/steady_travel.md#merged-with-master) | "Squad travel with strides is level." Progress after the edit 29.4 → 24.9 m in six repeats, then "28.4 m on both in 80 trials a side. No difference." | `ab1-694ec53ea695`, `ab1-c04832a04eae`. Not found on this machine, so not recounted | "No difference" |

The four-lane averages mix two quiet lanes with the two in contact. In quiet lanes the detail distance changes nothing.

## The scene cannot test three of them at any detail distance

Seen in a pilot in full detail (`fad-pilot-9dfb28ee`, one mission an arm):

- **The contact lanes are bare ground.** The walls stand in a lane without an enemy. In full detail no soldier of the two contact lanes walked to cover, held a position or was offered another one. Voluntary trips, successive cover and steady travel all need cover, so they had nothing to act on.
- **The RED lane lies outside the map.** It stands at x 10,400 and the VR map ends at 8,192 ([seen before](true_arma_arms.md#a-trap-for-benchmark-authors-ground-that-has-seen-a-fight)).

So the claims are run in scenes where the features can act:

| Scene | What it is |
| --- | --- |
| `contact` | The stride scene with an enemy in every lane and all lanes on the map. Lanes 0 (YELLOW) and 1 (RED) are bare, as in the record. Lanes 2 (YELLOW) and 3 (RED) have the walls of its quiet lane |
| `advance`, `advance_damage` | `bench_advance` as checked in: six men, a MOVE 400 m ahead, barriers and walls on the way, three defenders at 200 m. Without and with damage. It has always run in full detail |
| `stride` | The checked-in scene, for the record's own lanes |

## Criteria, written before the runs

One build. A block holds one server of every arm, started in shuffled order at the same moment. Every server is a fresh mission with one scene, 30 fps, shipped settings apart from what the arm switches off. Two copies of a reference arm in every block give the same-build control. The unit is the mission, and differences are paired by block.

| Decision | On | Off |
| --- | --- | --- |
| Voluntary positioning | Shipped | **Initiative in Lulls** off, its own setting. It also stops raising, looking and bursts, so a second arm leaves those and empties only the search behind a voluntary trip |
| Formation renewal | **Long Strides** off, which brings the renewal back | The same, with the renewal refused in the test mission. It has no setting |
| Movement and cover combined | **Long Strides** off | The same, with the renewal and the trips refused |
| Steady travel | Shipped | **Keep Moving Under Fire** off |

**Ground** is the mean gain before the turn (47 s) and the gain east after it in `contact`, and `wAdvance` in the two others. `contact` is read as bare lanes and as walled lanes.

- **Does not stand**: the feature costs ground by 3 standard errors or more in one of these, with the same sign in both halves of the blocks and more than the two copies of the reference differ. The same for any lost edit.
- **Stands**: no such loss, every edit kept, and two standard errors exclude a loss of a fifth of the level.
- **Not settled**: neither. The report says what is excluded.
- **A claimed gain** (four men moving, ground after the contact or after the edit) counts as shown at 3 standard errors, otherwise as not shown.
- **Each record's own test on top.** Renewal fails its own if it renews often, gains neither ground nor men moving at 3 standard errors, or if shots fall or standing rises by 3. Voluntary positioning fails its own if an edited plan is lost.
- **Anything else** that moves by 3 standard errors is named, with the number of comparisons and how often two copies of one build do the same.
- Also counted, without a criterion: how often each feature acts in these scenes. A feature that never acts has not been tested there.

Blocks: 32 of `contact`, 16 of each `advance` scene (two squads a mission). If a verdict is "not settled" the arm and its reference may be extended once, by as many blocks again.

**Added after the claims in `contact` had been read, before its own run.** Long Strides replaced the renewal in the shipped build, and cannot act while Arma's alarm is up. An arm `bridge` lets the test mission renew orders during that alarm with Long Strides on. 16 blocks of `contact` beside the shipped build and the one with Long Strides off. It answers whether a repair is worth proposing: ground before the turn above the shipped build by 3 standard errors, and no loss by the rule above.

**The lost ground in the stride lane.** An observer logs every half second what each soldier is doing. The difference between far away and full detail is split into the metres gained in each activity. One reaction at a time is then switched off by its setting, 12 blocks: fire back, prone under fire, cover. A later addition, made before any of these runs had been read: the stop a soldier makes to fire, switched off in the test mission (`pause`). A reaction explains the loss as far as its arm gives the ground back. The standing is compared with the 24 against 24 panels by the same definitions: still below 0.3 m/s, a stop from 4 s on, split into holds, fire pauses and soldiers standing on the route.

## Other decisions that rest on these scenes

All 45 benchmarks were checked. Ten never set the detail distance in their own file. Four of those (`bench_peek_arrival`, `bench_peek_completion`, `bench_peek_return`, `bench_search_return`) set full detail through a shared helper. The other six are the five known scenes and `bench_cover_waypoint`, which sets it only in `route_shelter` and `return_shelter`. No scene had full detail in one version and lost it in another (read in the history). The two older scenes `bench_close_awareness` and `bench_contact_loss` set it through a list.

| Record | What it took from a far-away scene | A claim about contact? |
| --- | --- | --- |
| [Launch integrity and late orders](../plans/cover_launch_integrity.md) | `bench_cover_launch`, `bench_cover_route`, six of the eight scenes of `bench_cover_waypoint`: whether a requested walk starts and a late order wins | No. There is no enemy. Its two scenes with incoming fire run in full detail, and so do its live fights |
| [Shared route after cover](../plans/perceived_evidence.md#cover-release-and-the-group-route) | `bench_cover_route`: a waypoint edited during or after a leader's hold | No. Its contact figures come from `bench_advance` and a probe of its own |
| [Following a moving leader, v1.26](../plans/perceived_evidence.md#moving-leader-implementation-and-controls) | `bench_formation`: quiet travel and a turn | No. The record says itself that the quiet test "cannot establish freedom from stragglers after contact". Its contact figures come from `bench_advance` |
| [Waypoint activation](../plans/perceived_evidence.md#waypoint-activation-follow-up) | `bench_waypoint`: who goes to look at a sound, the leader's way | No fight. [Measured in both modes](../plans/bench_shipped_defaults.md#the-five-scenes-in-far-away-mode): the same scouts, the leader's way level within about 6 m |
| [Long strides](../plans/long_strides.md) | Nothing. Its probe switches the detail distance off | — |
| [Framework guards](../plans/framework_guards.md), [team fights](../plans/teamfight_benchmarks.md), [harness speed](harness_speed.md), [time acceleration](time_acceleration.md) | `bench_cover_launch` or `bench_formation` as a check that nothing changed | No |
| Not merged: `claude/alarm_strides` | "Unchanged on the open lane", a quiet lane of `bench_stride` | No |
| Not merged: `claude/combat_handback` | `stride_pause` as a regression check, averaged over four lanes: 54.8 → 49.0 m, read as noise because nothing of the change runs there | No, but the check covered far-away soldiers. The change acts after a contact, and its own benchmark sets the distance itself |

So the four decisions above are the only ones with a contact claim from a far-away scene.
