# Which movement did guarded recovery remove?

[Investigation index](../perceived_evidence.md#investigation-index) · [Original regression](../perceived_evidence.md#challenge-the-waypoint-regression) · [Waypoint activation fix](../perceived_evidence.md#waypoint-activation-follow-up) · [Windows observations](playtest.md)

**14 December 2026.** The original benchmark appeared to lose 28.6 m. An isolated change to recovery appeared to lose 11.1 m. Subtraction suggested a second 17.5 m regression. The samples were different, and varying the recovery function on **both** hosts gave a better test. Guarded recovery accounted for the dominant repeatable difference. This led to two separate decisions. Protect active plans, then test whether a follower can renew the same relationship without giving anyone a destination.

All of the following measurements used Linux dedicated Arma 3 2.22.154089 with CBA. Mission overrides were diagnostic. The later Moving leader and shared route builds have their own [comparisons](timing.md).

## Reciprocal swaps in contact

Original archive `waypoint-evidence.zip`. Master `f71c1d9` and checkout `89cbb6d` with addon `5e55268`. The [advance benchmark](../../../tools/test_harness/bcombat_test.VR/bench/bench_advance.sqf) used six west versus three east, MOVE 400 m north. NORMAL, LIMITED and FULL ran 75 s without damage, NORMAL with damage ran 90 s. Two sites per condition in each of three fresh missions per arm. Progress is mean displacement north. Endpoints measure neither arrival nor ownership.

| Host | Old helper | Guarded helper | Effect of guard | Uninstrumented host |
| --- | ---: | ---: | ---: | ---: |
| Master | 60.86 m | 44.67 m | −16.19 m | 63.36 m |
| Candidate | 64.88 m | 46.42 m | −18.46 m | 50.33 m |

The uninstrumented difference was 13.03 m. Compare the earlier 72.58 → 43.95 m and the [A/A spread](../perceived_evidence.md#challenge-the-waypoint-regression). The candidate travelled slightly farther with either helper held constant. Interactions remain possible. There is no basis for assigning the apparent residual to a second feature.

- On the candidate host, old recovery gave 484 commands across 24 fields, 103 to leaders and 381 to others. All were during an unfinished plan. Of those, 206 occurred within 3 s of observed movement or scene start. Stock master issued 452. No scout orders in the swap comparison.
- Old → guarded on the candidate changed stationary samples 58 → 68%, members with formation plans 59 → 87%, scripted firing pauses 5 → 5%, rounds per soldier 15.42 → 18.33. Mean leader progress went from 87.35 to 67.28 m. With no damage, leaders had already gained 27.2 vs 19.7 m at 15 s, followers 7.4 vs 5.8 m. A distance change alone cannot separate pace, engagement, and travelling in the wrong direction.
- In the separate NORMAL withdrawal check, 36/36 guarded soldiers gained another 10 m inside 50 s with zero intervention, including all 21 stationary at removal. Median time to 10 m was 13.35 s. The old helper issued another 72 commands. Its three misses out of 36 were in one mission, going 90–131 m south. The source of those specific plans was unresolved. [Later stale-point tests](movement.md#when-a-straggler-keeps-going-the-wrong-way) isolated a mechanism for similar journeys. Deleting opposition differs from losing sight of a live contact.

### Alternatives that looked safer

Three fresh missions per arm per screen. The first screen used the three undamaged speeds. The second used NORMAL and LIMITED. Entries are mean northward metres. A blank comparison means that intervention was absent from the screen.

| Candidate intervention | Three speeds | Two speeds |
| --- | ---: | ---: |
| Guarded | 48.83 | 44.44 |
| Restore old recovery | 60.65 | — |
| Old routine on matching leader only | 51.93 | 48.80 |
| Old routine on matching other members only | 48.27 | — |
| Two matching stationary leader samples | 47.27 | 50.92 |
| At most one such retry, no recent shot or forced speed | — | 49.21 |
| Disable auto-targeting | 43.14 | — |
| Suppress direct fire pause | — | 48.15 |
| Disable halt cover | — | 45.85 |

The stationary screen required two readings within 4 s, movement at most 0.5 m and plan displacement at most 0.1 m. The limited retry excluded shots in the last 3 s. Its 4.77 m team improvement included 18.6 m on the leader and about 2 m per other member. A further NORMAL and LIMITED screen held guarded recovery constant. Master averaged 39.91 m, `65941d8` 49.12 m (50.93 without reveal), `9bae3aa` 39.96 m, `9d76cf8` 46.39 m and the candidate 45.93 m. These exploratory samples do not isolate all the intervening changes. None supplied a convincing independent explanation on the scale of the helper swap.

### One repeat can break the next order

Four clear-ground missions, AWARE three-person groups, mirrored layouts. After a speed hold of at least 4.65 s, issue the exact LEADER PLANNED point once to a stationary leader with matching waypoint in the treatment. Change the mission order about 1.65 s later. Check again at 33 s.

| Change | Untouched leaders on revised plan | Retried leaders on revised plan |
| --- | ---: | ---: |
| Next MOVE | 4/4 | 0/4 |
| Edit current | 4/4 | 0/4 |
| Delete current with a successor | 4/4 | 0/4 |
| Next HOLD | 4/4 | 0/4 |
| Replace leader's personal Move | 4/4 | 4/4 |

Direct orders beforehand prevented the experimental retry. An explicit replacement or stop could still work afterwards. Tests limited to direct orders would have missed the broken connection to the waypoint.

In six NORMAL missions with contact, nine of twelve fields qualified after two stationary observations, no recent shot, no visible assignment and the plan checks. Turn east and remove opposition 1.65–1.77 s after the decision. Controls had the revised plan in 4/4, retries in 0/5 after 40 s. Every one-second sample in the retry window still showed the wrong plan. Mean east travel was 79.6 vs 13.9 m, north −5.3 vs 110.3 m, leader gap from the centre of the others 26.9 vs 132.7 m. Waiting longer before issuing the point could not confer ownership.

The traced waypoint distances were rounded to metres and speed to tenths. Use the unrounded benchmark for stationary shares. Disregard the hold flag in the reciprocal swap traces (`cross`), where the observer used a legacy field. Subsequent batches read the owner. Neither flag identifies a motive.

The 82 accepted missions comprised four screens of 18, four clear-ground and six contact edits. The first clear-ground dispatcher lost its rows and was rerun. A scheduled contact pilot allowed two visits in one frame and was discarded. The replacement used an unscheduled entry and verified actual spacing. Traced arms used the same observer at about 0.5 s intervals. Concurrent workloads, different random outcomes and correlated fields preclude timing or significance claims.

## Movement without contact

Original archive `movement-diagnostics.zip`. After the [Windows comparison](playtest.md), 20 fresh missions tested whether overlap needed enemies, suppression or a target assignment. Each of five conditions had four missions with two six-person COMBAT groups and one AWARE group, YELLOW, NORMAL on open ground, MOVE 600 m north. The no-addon missions verified the absence of the recovery function. Addon builds were `25f808d` and `6d6039c`. Sampled roughly every 0.21 s, scored from 12 to 70 s with equal group weights. Moving means speed at least 0.3 m/s in any direction. Advancing requires more than 1 m/s north over roughly one second.

| COMBAT, eight groups per row | Mean moving | One or two moving | Four or more moving | Four or more advancing | North gain in window |
| --- | ---: | ---: | ---: | ---: | ---: |
| CBA alone | 2.33 | 53.3% | 13.1% | 11.4% | 75.2 m |
| Master | 3.16 | 28.5% | 37.5% | 31.1% | 111.3 m |
| Guarded candidate | 2.35 | 53.9% | 11.7% | 9.2% | 78.0 m |
| Master with guarded recovery | 2.24 | 59.5% | 11.6% | 9.5% | 72.0 m |
| Candidate with old recovery | 3.40 | 22.6% | 47.3% | 42.9% | 122.6 m |

- All six moved together throughout the AWARE measurement on all five arms. COMBAT groups remained in COMBAT without assignments. In the full 70 s master issued 161 recovery orders under MOVE. **141 changed the reported formation leadership chain in the same frame.** The actual group leader stayed the same. Guarded recovery issued zero. A six-member chain of `000000` meant everyone followed the group leader. With `011111` the other five reported M1.
- Consecutive one-second forward intervals, including partial runs at the edges, lasted 3.23 s with CBA alone, 4.96 s on master and 3.51 s guarded. Other intervals averaged 5.44, 4.93 and 5.66 s respectively. Forward runs per member averaged 6.52, 5.79 and 6.06. A slow or lateral step can break a run.
- As a descriptive check, independent movement with each person's measured share held fixed would predict 16.3%, 39.7% and 17.0% of samples with four moving in those three arms. Within 10 s blocks measured shares were 3.2, 2.1 and 5.1 percentage points below prediction. Much of the overlap can follow from time spent moving. The player saw behaviour resembling native bounding. The data cannot identify deliberate handovers or who was scanning.
- In four extra groups each without bCombat, repeating only the leader point at 10 s gave 2.52 moving, 18.4% with four moving and 86.6 m gained. Adding five follows gave 2.20, 12.0% and 70.4 m. A single burst need not reproduce repeated interventions. The [later command ablation](follow.md#master-needs-the-personal-move-to-create-this-pattern) separated the two sites on master.
- Rescoring the ten existing contact openings on each stock build gave 2.41 vs 1.85 moving and 20.3% vs 7.7% with four moving. Four openings with both sides excluded from the loaded addon gave 1.96 and 7.8%. These reused traces do not add independent replications.

## What the independent research changed

The first diagnosis consulted `dbc4f15e7867af1a29a9f1635bff15a547d35533`. [Unstuck ablation](../../research/unstuck_ablation.md) supplied both an order-loss counterexample and a benefit after a prolonged artificial obstruction. [Movement semantics](../../research/movement_semantics.md), [event delivery](../../research/event_delivery.md) and [benchmark reliability](../../research/benchmark_reliability.md) argue for checking actual owner-side plans, travel and releases separately.

The completed [formation study](../../research/native_formation.md) at `5f572e0adb3f73bba25a4dfc07f27173ecb3623d`, incorporated via master `25f808d`, recorded 21/24 followers pausing and resuming, a 30.58 s wait for 3 m, a slot moving 25.95 m while its soldier moved about 4 cm, and formation splits on 6/6 identical leader repeats. `formationTask` returned NOTHING throughout 73,160 samples. An unchanged waypoint index and an empty command at activation prompted the [sound and pursuit probes](../perceived_evidence.md#waypoint-activation-follow-up). The four ordinary established-route sound controls also had zero leader investigations and averaged 59.9 m east at 40 s. The induced activation race cannot account for the earlier pace difference.

The [performance study](../../research/performance_profile.md) found concentrated fresh cover collection costs. Eight simultaneous first responses took about 34–37 ms despite whole-burst 95th percentiles around 2–3 ms. This is a reason to measure peak work separately. It gives no estimate of Windows frame time for the follower policy and supplied no case for a new scheduler.
