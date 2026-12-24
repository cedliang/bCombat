# Decisions whose contact evidence came from far-away soldiers

[Research queue](README.md) · 24 December 2026 · Branch `claude/far_away_decisions` on `claude/bench_shipped_defaults` `57e4403` · Tested addon: master `d8aa46d` · [Launcher, observer and reader](probes/far_away_decisions/README.md)

**Outcome.** All four decisions stand in full detail. Nothing needs reverting. The formation renewal does more than its record says: it gets a squad going again right after a contact, and the shipped build does not have it. In `bench_stride` a squad loses its ground to posture, not to standing: returning fire and going prone take 84% of it. No other record rests a contact claim on a far-away scene.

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

## Results

One build (`d8aa46d`), 30 fps, fresh missions, no failed mission and no script error in any run.

| Run | Missions | What |
| --- | ---: | --- |
| `fad-claims-5c2b47d6` | 288 | The claims in `contact`, 32 blocks |
| `fad-advance-1380697c` | 256 | The claims in both `advance` scenes, 16 blocks |
| `fad-extend-61a8933d` | 32 | Renewal in `advance_damage`, 16 more blocks |
| `fad-explain-5fa6b3bd` | 108 | The lost ground, 12 blocks |
| `fad-pause-4efa5fc7` | 60 | The same without the stop to fire, 12 blocks |
| `fad-bridge-4ebe4bf0` | 64 | The renewal during the alarm, 16 blocks |

### Verdicts

Voluntary positioning and steady travel are compared on the shipped build. The renewal and the combined build are compared with long strides off, as they were when they were decided.

| Decision | In contact, in full detail | What it did there |
| --- | --- | --- |
| Voluntary positioning | **Stands: no cost.** But no gain can be shown either, because it never acts here | Not one trip in 580 missions |
| Formation renewal | **Stands, with a larger effect than recorded.** It gains ground right after a contact. During the contact it changes nothing | About 41 renewed orders a squad in 75 s |
| Movement and cover combined | **Stands.** The overlap, recorded as unconfirmed, is now shown. All of it comes from the renewal | The renewal as above, no trips |
| Steady travel | **Stands: level**, as recorded | Walks to cover end in cover more often |

Every edited waypoint was taken, in every arm.

Ground, feature on minus off. `2 SE` is the worst loss that two standard errors leave open, as a share of the level.

| Decision | Scene | Off | On | Difference | SE | `2 SE` |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Voluntary, whole setting | bare, north / east | 21.3 / 26.2 | 22.1 / 24.6 | +0.8 / −1.6 | 0.9 / 0.6 | −4% / −11% |
| | walls, north / east | 32.6 / 25.7 | 31.6 / 25.1 | −1.1 / −0.6 | 1.3 / 1.4 | −11% / −13% |
| | advance / with damage | 45.9 / 49.2 | 45.3 / 51.8 | −0.6 / +2.6 | 2.0 / 3.5 | −10% / −9% |
| Voluntary, trips alone | bare, north / east | 22.6 / 24.8 | 22.1 / 24.6 | −0.5 / −0.2 | 0.6 / 0.7 | −7% / −7% |
| | walls, north / east | 32.3 / 23.7 | 31.6 / 25.1 | −0.7 / +1.4 | 1.3 / 1.6 | −10% / −7% |
| | advance / with damage | 43.1 / 48.3 | 45.3 / 51.8 | +2.2 / +3.6 | 2.3 / 3.4 | −5% / −7% |
| Renewal | bare, north / east | 21.8 / 18.9 | 29.6 / 28.4 | **+7.8 / +9.4** | 0.9 / 1.0 | gain |
| | walls, north / east | 31.6 / 19.6 | 34.7 / 33.1 | +3.0 / **+13.5** | 1.2 / 1.4 | gain |
| | advance / with damage, 32 blocks | 44.5 / 54.7 | 48.5 / 53.1 | +3.9 / −1.5 | 1.5 / 2.5 | +2% / −12% |
| Combined | bare, north / east | 22.0 / 18.9 | 29.6 / 28.4 | **+7.6 / +9.5** | 1.0 / 1.0 | gain |
| | walls, north / east | 32.5 / 20.3 | 34.7 / 33.1 | +2.1 / **+12.8** | 1.5 / 1.7 | −3% / gain |
| | advance / with damage | 49.0 / 51.6 | 48.5 / 51.9 | −0.5 / +0.4 | 2.1 / 3.0 | −10% / −11% |
| Steady travel | bare, north / east | 22.0 / 25.6 | 22.1 / 24.6 | +0.1 / −1.0 | 0.8 / 0.9 | −6% / −10% |
| | walls, north / east | 31.2 / 23.4 | 31.6 / 25.1 | +0.4 / +1.7 | 1.1 / 1.4 | −5% / −4% |
| | advance / with damage | 48.4 / 49.9 | 45.3 / 51.8 | −3.1 / +1.9 | 2.3 / 3.0 | −16% / −8% |

Bold passes 3 standard errors.

After 16 blocks the renewal's cell with damage was not settled (−5.9 ± 4.2 m, −25%), so it was extended once, as the criteria allow. All others were settled by the planned blocks.

**Two copies of one build** passed 3 standard errors in none of the 120 comparisons of the claims (76 in `contact`, 44 in the advance scenes).

**Voluntary positioning.** No soldier asked for a trip in any of the 580 missions in which the trips were on. The squads always have a live waypoint, and there a trip is allowed only from a hold (read in code). So these scenes show that the feature leaves a travelling squad alone. They say nothing on what a trip is worth. One of 82 measures passed the bar, with the whole setting: the least eastward gain on bare ground, 9.7 → 6.8 m (−3.1 standard errors). It did not move with the trips alone off, and the mean did not pass. Nothing in the setting is known to act there.

**Formation renewal.** Its own test is met. It renews often (41 orders a squad), squads gain ground, and neither shots (147 → 145, −1.0) nor standing rises. Standing after the contact falls from 67 to 57% of the time on bare ground (−9.8) and from 70 to 65% in the advance (−5.3).

- **The gain is after the fight, not in it.** While the enemy shoots the squad gains 5.3 and 5.6 m with and without. From 24 to 47 s it gains 16.5 and 24.0 m.
- Four men move at once in 10% of the samples against 2% (+11.2). The record had 6 → 11% and called it mixed.
- In the fight with damage it renews only 1.9 orders a squad, nearly all in the first 30 s. That scene shows that it does no harm there, not that it helps.
- **YELLOW and RED differ**, as in the record (read after the runs, not part of the criteria). On bare ground YELLOW gains 23.5 → 39.0 m before the turn (+13.2), RED 20.2 → 20.3. Most RED soldiers are under Arma's attack order, where nothing is renewed. After the turn both gain, 8.7 and 10.1 m. The loss the record had for RED's slowest man (3.0 → −3.8 m) does not come back: 3.7 → 3.4.

**Combined.** With the trips off as well, nothing changes against the renewal alone. The overlap the record left unconfirmed is there: 2 → 10% on bare ground (+11.4).

**Steady travel.** It acts here: with walls on the route a requested walk was given up as timed out in 3 of 232 cases, without it in 24 of 108. In the advance 0 of 122 against 5 of 66, with damage 10 of 202 against 9 of 81. Five of 82 measures passed the bar. Three go with that: more time in holds with walls on the route (+5.4), less time walking to cover after the contact (−3.6) and in the advance (−3.8). The two others are unexplained: the least northward gain on bare ground (10.7 → 9.2 m, −3.0), where no soldier walks to cover, and men far from their slot in the fight with damage (4 → 7% of the time, +3.4).

### What the shipped build does after a contact

The renewal is not in the shipped build. [Long strides](../plans/long_strides.md) replaced it, and they need Arma's alarm to be down. In the 256 shipped squads a stride was under way in 20 squad samples between 5 and 48 s, and in about 1,480 from 48 to 75 s. The opponents are gone at 24 s. So for about 25 s after a contact neither acts, and until the turn the shipped squad gains no more than one with both off. Strides help it only later:

| Bare ground | Neither | Long strides, shipped | Renewal |
| --- | ---: | ---: | ---: |
| North before the turn, m | 21.8 | 22.1 | **29.6** |
| East after it, m | 18.9 | 24.6 | **28.4** |
| Standing from 24 to 47 s, share | 0.67 | 0.67 | **0.57** |

Shipped against renewal: −7.5 ± 0.9 m north, −3.7 ± 1.0 east. With walls −3.1 ± 1.3 and −7.9 ± 1.8. In the advance −3.2 ± 1.4 and standing +3 points (+4.0). In the fight with damage no difference (−0.1 ± 2.6).

This does not contradict the long strides record. It measured town and march, where they act most of the time, and the maintainer kept the renewal's code on 22 December to "try it during contact, where strides cannot act".

**Would the renewal help beside long strides? Yes, in this scene.** The arm `bridge` is the shipped build with one change in the test mission: while the squad's alarm is up, maintenance renews formation orders as it does with long strides off. 16 blocks, all arms side by side (`fad-bridge-4ebe4bf0`).

| | Shipped | Renewal during the alarm | Long strides off | Gain over shipped, SE |
| --- | ---: | ---: | ---: | ---: |
| Bare, north before the turn, m | 21.1 | **30.0** | 29.7 | **+8.9 ± 1.2**, higher in 16 of 16 |
| Bare, east after it, m | 25.1 | 27.8 | 30.4 | +2.7 ± 1.4 |
| Walls, north, m | 32.7 | 33.9 | 32.1 | +1.2 ± 2.4 |
| Walls, east, m | 22.9 | 28.4 | 33.7 | +5.5 ± 2.7 |
| Bare, standing from 24 to 47 s, share | 0.67 | 0.57 | 0.57 | −0.10 ± 0.02 |
| Bare, shots | 146 | 143 | 146 | −3.3 ± 3.3 |
| Renewed orders a squad | 0 | 18 | 38 | |

It meets the criterion written before its run: above the shipped build by 3 standard errors before the turn, and no loss that two would leave open beyond a fifth (worst −11%). The gains east are not shown. On bare ground it is all YELLOW again (+16.4 m, RED +1.5). Fewer than one order a squad is renewed while the enemy still shoots. The strides start at the same time as before. The run also repeats the finding above in new missions: long strides off against shipped, north on bare ground +8.6 ± 1.0. One of its 38 same-build comparisons passed 3 standard errors.

## The lost ground in the stride lane

**The squad does not stand more. It gets up less.** The YELLOW lane of the checked-in scene, seconds and metres north a soldier (`fad-explain-5fa6b3bd`, 12 missions a side, the measured cost is −17.2 ± 1.9 m, lower in 12 of 12):

| | Far away, during contact | Full detail | Far away, 24 to 47 s | Full detail |
| --- | ---: | ---: | ---: | ---: |
| Still | 20.1 s, 2.4 m | 19.3 s, 1.1 m | 14.9 s, 2.7 m | 14.7 s, 2.0 m |
| Moving upright | **3.0 s, 8.6 m** | **0.3 s, 0.5 m** | **7.5 s, 25.5 m** | **2.7 s, 8.3 m** |
| Moving crouched | 0.5 s, 0.5 m | 0.7 s, 1.1 m | 0.4 s, 0.6 m | 2.0 s, 4.5 m |
| Moving prone | 0.3 s, 0.1 m | 3.6 s, 3.0 m | 0.2 s, 0.1 m | 3.5 s, 2.6 m |
| All | 11.6 m | 5.7 m | 28.9 m | 17.3 m |

Both squads stand about as long and move about as long. Far away a soldier gets up and runs at 3 m/s. In full detail he crawls at 0.8 or walks crouched at 2, and he keeps doing so after the enemy is gone, because a suppressed soldier is ordered down, then to a crouch, until his suppression ends (read in code). **Two thirds of the loss, 11.5 of 17.2 m, comes after the last shot.**

**Which reaction takes it.** Both bare lanes of `contact`, metres north lost against far away. One line a run:

| Switched off | Lost | Given back |
| --- | ---: | ---: |
| Nothing (`fad-explain`) | −12.8 ± 1.9 | |
| Cover | | 1.4 ± 1.5 |
| Fire back | | 2.7 ± 1.1 |
| Prone under fire | | 5.1 ± 1.4 |
| Fire back and prone | | **10.8 ± 1.4** |
| Nothing (`fad-pause`) | −12.3 ± 1.5 | |
| The stop to fire | | 2.3 ± 1.1 |
| The stop to fire and prone | | 6.0 ± 1.9 |

So returning fire and going prone, together, explain 84% of it. Neither does much alone: a soldier who does not lie down to crawl stops to shoot, and one who does not stop crawls. The rest is the crouch after the contact. Cover moves and holds take nothing on bare ground, because there are none. Without its stop to fire a squad fires 26 rounds fewer (147 → 120, −8.5 standard errors).

With walls on the route the difference between far away and full detail is not settled: −1.8 ± 1.8 and −3.3 ± 1.7 m.

**Is it the standing of the large fights?** Partly. Share of a soldier's time, by the same definitions:

| | Stride lane, 0 to 24 s | 24 against 24, attackers, 20 to 60 s |
| --- | ---: | ---: |
| Below 0.3 m/s | 0.81 | 0.78 / 0.77 |
| Standing 4 s or more | 0.70 | 0.53 / 0.52 |
| … in a fire pause | **0.52** | 0.11 / 0.11 |
| … in a hold | 0.00 | **0.19 / 0.17** |
| … free on his route | 0.18 | 0.19 / 0.20 |
| Share of his moving time spent crouched or prone | 0.93 | 0.68 / 0.65 |

The large fights are the shipped arms and the 0.2 s arms of `ab1-7408d2f73d58`, `ab1-dc0693339790` (30 fps) and `ab1-4cc8e21933ed`, `ab1-7b0de8decd3c` (60 fps), the same build on both sides, 40 missions each.

- **The fire pause is the scene's own.** On open ground with an enemy in view, a soldier who has stopped gets the full pause, 3 to 10 s, and again at the next round. In a large fight walls end that (inferred).
- **The posture is common to both.** In the large fight, too, two thirds of the moving is done crouched or prone at 0.9 to 2.2 m/s. What that costs there has not been measured.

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

## Questions for the maintainer

None of the four decisions fails, so there is nothing to revert. Three things are worth a decision.

1. **Should the renewal also run in the shipped build while the alarm keeps long strides away?** Today a squad on a MOVE stands two thirds of the time for about 25 s after the last shot, and neither of the two gets it going. In the test mission the renewal gave a YELLOW squad 16 m more in that time. It would take one more condition where [maintenance](../../addons/main/lib/maintenance.sqf) asks for the renewal: long strides off, *or* the squad's alarm up. No new setting. With it a guard test that nothing is renewed once strides may act, the row in [command ownership](../command_ownership.md) and, before any merge, a 24 against 24 panel and a playtest. Not known: what it does in a fight that goes on, because the scene with damage renewed only 1.9 orders a squad. **Recommended: build it on a branch of its own and measure that.**
2. **Which contact scene should `bench_stride` be?** If the five scenes switch to full detail, its contact lanes still have no cover and the RED one lies off the map. The `contact` patch of [the launcher](probes/far_away_decisions/run.py) shows the change: four lines, all lanes on the map, an enemy in each, walls in two. Recommended together with the switch, because the mission digest changes anyway.
3. **How long should a soldier stay low once the shooting has stopped?** Two thirds of the ground lost in full detail goes after the last shot, crawling and crouching while suppression fades. That is a matter of taste as much as of figures: it looks careful and it is slow. Nothing is proposed. The large fight's price for it is unmeasured.

**What a trip of voluntary positioning is worth in a fight remains open.** It would take a scene in which squads hold, not travel.

## What is confirmed, and how

- **Measured:** every figure above, from the logs of the runs listed. The launcher checks each mission's settings against the server's own log.
- **Read in code:** when trips, renewals and strides may act, the length of the fire pause, the order to go down.
- **Inferred:** that the crouch after a contact takes the ground neither fire back nor prone explains.
- **Limits.** One squad of six against two fixed riflemen on the VR map, nobody can be hurt in `contact`, 30 fps, a dedicated server without a Headless Client. The opponents vanish at 24 s. In a real fight they withdraw, die or stay, and the alarm lasts accordingly. Nobody has watched any of this.
- **A lost run.** The first bridge run (`fad-bridge-b69f71f4`) hit the two-hour limit of its shell, mostly queue time, at block 13 of 16. The launcher then wrote logs only at the end, so nothing of it was read. It has saved every group of blocks since, and the run was repeated whole with the same seed.
