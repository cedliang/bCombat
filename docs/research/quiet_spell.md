# Five quiet minutes at a town post

[Probe](probes/quiet_spell/README.md) · [Cover in combat](../plans/own_halt_cover.md) · [A look on memory](../plans/look_on_memory.md)

[Research queue](README.md) · 27 December 2026 · Build `6736d87d`

## Answer

**After five minutes without incoming fire, six of 43 survivors were
at a held spot with combat cover on. Off, none of 44.** With the
variable on, the owner still recorded 19 holds. Thirteen had lost
their spot and all thirteen had been retained
because the squad was stopped. Counting holds alone greatly overstates
the gain. Of the six still there, two lay prone, two knelt and two
stood. Among all survivors a close hard screen protected 13 off and
14 on toward the reference point.

**A place can survive five minutes.** The estimate with age waived
survived all 300 samples for all 198 defender–enemy pairs with an
earlier corroborated sighting, no new one and both alive throughout.
The oldest sight was 363 seconds old. Some other estimates disappeared,
including the last available one in Neochori. Acceptance says little
about accuracy.

**The window is long, the opportunity much smaller.** On, 3,591 of
7,058 hold-seconds (50.9%) fell in the proposed interval. There were
351 seconds with a tested opening and none with a man to see through
it. The plan's 5% stop line is about time in the interval. This
passes it. The only openings were in Sofia and the scripted return
came *after* a 180-second memory would normally have expired. This
does little to predict what a look would find during an earlier return.

**Limit.** All twelve return fights began with contact and had 300 s
without a recorded nearby bullet. Six had fresh corroborated sightings
during withdrawal. Only one pair had no further defending shots
throughout, and there the only enemies previously seen had died.
The result is stronger for a long gap in incoming fire and for memory
of individual enemies than for an entire squad sitting undisturbed.
More men were hit on return with the variable on. The two sides
reached the return with different strengths.

## Before the fights

Use the stationary perimeter squad and the southern column. Both traded
fire in the earlier panel in all three towns. The first question is
whether the soldier keeps cover through five minutes after contact and
whether a useful estimate survives to let him renew. The second is how
much hold time there is for a look when the squad has seen nobody for
30 to 180 seconds. Count the squad clock, accessible memories, open
angles and actual opportunities separately. Keep the plan's rough 5%
line. A possible view cannot prove a detection.

Use the first two observed slots per town for a return and the next
for a MOVE. Compare like ground and sides. Keep all completed scenes,
including a failure of contact or concealment. Record the real observed
silence of each. Do not pool time after a waypoint into undisturbed time.

## Scene and clocks

A fresh Linux x64 dedicated server for each mission, Arma 3
2.22.154089 Stable, CBA 3.20.0.261124. All AI server local. The
[fixture and replay commands](probes/quiet_spell/README.md) use this
report's probe and the town benchmark at the revision above. The
first Sofia run counts once. All 18 runs used the same addon digest
`5a8e055de88bd2516a90adc201bb9c999916266074dab144f2ab27c6c1d24d72`.
Up to twelve servers shared the host. Mission seconds per elapsed
second were 1.000 to three decimal places in every lull. Mean frame
rates were 62.0–62.2 per second. The observer used 0.17–0.33 ms per
frame on average per fight, at most 33 ms on a single frame. Its work
varies with the number of holds. No comparison against an unobserved run.

One eight-man attacking column (RED, AWARE, COLUMN) faces the eight
perimeter defenders (YELLOW, COMBAT, LINE) from the 24 against 24
town benchmark, at the original spawns with normal damage and the
benchmark's no-fleeing setup. There are no supporting squads. Slots
1 and 4 use the west roster for the column, slot 3 the east roster.
All attack along the same geographical approach. Both `bcombat_dev_body`
and `bcombat_dev_cover` are on and both sides are in detail range.
Only `bcombat_halt_combat` varies. No reveal or knowledge injection.

The defenders have no waypoint. At 70 s (90 s in Kavala where contact
came later in the earlier logs) the scene saves each surviving
attacker's spot. It stops the column, holds its fire, locks its path
and weapon and puts it prone in the lee of existing terrain. It tries
offsets away from the original post, looking for hard screens against
five fixed points at the post and 24 m around it. It reads nothing
from the defenders to do this. The scene changes each attacker's
position in one step. This can affect how Arma extrapolates movement.
Nobody is deleted, made captive or hidden from the engine.

After ten seconds to settle, run 300 s of real mission time, then put
the attackers back at their saved spots, lift the locks and send them
towards their original goal for 100 s. The MOVE variant instead gives
the defenders a waypoint 34 m east and 70 m north of the post after
210 s and watches them for 90 s. Only time before that order counts
toward the quiet census. Neither arm shortens a game clock.

Times are in seconds unless stated otherwise. The comparisons pair
terrain and attacking side. The encounters differ in who survives,
what each side sees and how far the defenders go. Repeated samples
of a soldier and shared reports inside one squad are correlated.
The counts are descriptive.

The observer samples one defender at a time at eighth-second offsets.
Each living man gives one sample per second. A hold takes precedence
over a task. Outside a hold count tasks first, then men moving at
0.5 m/s or more. Idle means everyone else, even under a stationary
engine ATTACK. The cover test is the mod's close hard probe. For the
idle, use the nearest accepted live-enemy estimate, then the last
corroborated squad estimate, then the initial approach if neither
exists. The latter two are observer references. They do not imply
that the soldier still has a place.

For a holder use the stored Halt point or arrival estimate when
available. A short ray from 1.05 m tests the view over the immediate
screen. Also count when 0.38 m fails, and when the actual eye sees
all the way to the point. An order can outlive the soldier's stay
at the spot. Keep the claim in the census and show separately when
he remains within the hold's three metres.

Count a second with a nearby bullet by the engine suppression event,
with no filter on side. Record the squad's latest personal sight
stamp, requiring a personal report at most one second old, a view
to the estimate and an actual eye or torso line to the live enemy.
Keep the stamp when sight lapses. This guards against both a report
with no date and the slow retest of sight behind a wall. Sight checks
are 0.2 s apart, 0.05 s on return. A clear ray alone counts only as
an opportunity. Shots are primary weapon discharges. Hits are Hit
events, at the posture and hold read by the event handler.

## Was it quiet?

The count includes both directions of fire, defenders first. Initial
shots stop at withdrawal. Quiet shots start ten seconds after the last
relocation. Men and foes are survivors at the intervention. No pass counts
whole seconds without a bullet event on any defender out of 300 (slot
1 or 3) or 210 (slot 4). Seeing and LOS count seconds with corroborated
sight and with a physical eye line respectively. Ages are seconds since
the squad's youngest sighting at entry and at the intervention. A dash
means no observation. Newer also takes any later personal last-seen
date sampled on a live opponent, without requiring a line. The
one-second personal samples can miss a short sight or a death. The
stricter observer can miss sights through a different opening or
between checks. Neither is a complete record of where heads pointed.

| Fight | Initial shots | Men | Foes | No pass | Quiet shots | Seeing | LOS | Age in | Age out | Newer |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Sofia-1-off | 32 / 80 | 8 | 5 | 300 | 12 / 0 | 0 | 2 | 9.8 | 309.8 | 41.2 |
| Sofia-1-on | 56 / 178 | 6 | 8 | 300 | 6 / 0 | 0 | 0 | 11.1 | 311.1 | 298.0 |
| Sofia-3-off | 48 / 89 | 8 | 4 | 300 | 7 / 0 | 0 | 0 | 10.1 | 310.1 | 106.1 |
| Sofia-3-on | 47 / 99 | 7 | 7 | 300 | 11 / 0 | 0 | 2 | 13.4 | 313.4 | 246.5 |
| Neochori-1-off | 15 / 15 | 7 | 3 | 300 | 114 / 0 | 11 | 71 | 11.3 | 145.0 | 31.2 |
| Neochori-1-on | 38 / 37 | 8 | 1 | 300 | 114 / 0 | 22 | 39 | 0.1 | 198.2 | 198.1 |
| Neochori-3-off | 52 / 31 | 6 | 5 | 300 | 43 / 0 | 12 | 24 | 11.9 | 193.1 | 84.7 |
| Neochori-3-on | 15 / 73 | 6 | 7 | 300 | 36 / 0 | 5 | 8 | 10.2 | 141.9 | 33.4 |
| Kavala-1-off | 17 / 38 | 7 | 1 | 300 | 341 / 0 | 85 | 111 | 0.4 | 77.1 | 59.7 |
| Kavala-1-on | 1 / 20 | 8 | 1 | 300 | 245 / 0 | 105 | 137 | 0.0 | 90.7 | 19.8 |
| Kavala-3-off | 29 / 5 | 8 | 6 | 300 | 0 / 0 | 0 | 0 | 47.8 | 347.8 | 347.8 |
| Kavala-3-on | 34 / 18 | 8 | 6 | 300 | 0 / 0 | 0 | 0 | 45.0 | 345.0 | 345.0 |
| Sofia-4-off | 38 / 134 | 6 | 5 | 210 | 53 / 0 | 3 | 8 | 10.1 | 39.0 | 1.3 |
| Sofia-4-on | 36 / 103 | 6 | 5 | 210 | 125 / 0 | 19 | 63 | 9.2 | 129.5 | 59.7 |
| Neochori-4-off | 30 / 47 | 8 | 3 | 210 | 42 / 0 | 12 | 30 | 21.9 | 83.2 | 83.2 |
| Neochori-4-on | 0 / 0 | 8 | 8 | 210 | 0 / 0 | 0 | 0 | – | – | – |
| Kavala-4-off | 0 / 0 | 8 | 8 | 210 | 0 / 0 | 0 | 210 | – | – | – |
| Kavala-4-on | 0 / 0 | 8 | 8 | 210 | 0 / 0 | 0 | 210 | – | – | – |

All 127 relocations found screens on both rays from all five fixed
points. Median displacement 8.2 m, range 5.9–55.4 m. The defenders
were free to leave those points. In the fifteen scenes with an
opening exchange there were bullet events before the lull, then none.
The attackers fired no recorded primary rounds during it. In
Kavala-1-off the post nevertheless took a hit at 3.5 s and two
simultaneous hits at 134.0 s when man 5 died. The observer did not
identify the source. No pass is a specific event count.

The three pairs without renewed corroborated sight are the two in
Sofia and Kavala-3. Sofia's personal dates and later shots show why
that alone is a weak test of silence. In Kavala-3, both arms had
already killed the only two men they had seen. No defender started the
lull with an accepted living target. Neither arm formed a hold. In the
MOVE scenes only Sofia had initial contact in both arms. Keep the three
no-contact controls for the order but separate the return fights below.

## Where the soldiers were

Pool living soldier-seconds up to the intervention, keeping the shorter
MOVE scenes. Halt means a non-negative halt epoch, including a subsequent
trip in that episode. A trip has an owner request before arrival. Here
means direct admission at the current spot. A claim in travel or cleanup
without a formed hold cannot count as a hold.

| Variable | Alive | COMBAT | Hold | Share | Halt trip | Halt here | Other trip | Other here | Task outside | Moving | Idle |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| off | 17954 | 17954 | 682 | 3.8% | 636 | 0 | 1 | 45 | 500 | 4315 | 12457 |
| on | 17520 | 17520 | 7058 | 40.3% | 4448 | 1365 | 1245 | 0 | 429 | 1190 | 8843 |

Of the on arm's 1,365 Halt seconds begun here, 1,300 were still at the
spot (95%). Of 4,448 after travel, 773 were there (17%). Here includes
five starts by leaders in nine starts. Just two of 32 trips were by
leaders. Travel and staying in place cannot be compared as if assigned
at random. A task could overlap a hold for 19 s off and 86 s on.

| Variable | At spot | Held | Prone | Kneeling | Standing | Screen | ATTACK | Squad stopped | Past cap |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| off | yes | 279 | 34 | 143 | 102 | 179 | 110 | 8 | 0 |
| off | no | 403 | 61 | 105 | 237 | 75 | 402 | 36 | 26 |
| on | yes | 2120 | 783 | 798 | 539 | 1963 | 171 | 175 | 33 |
| on | no | 4938 | 1106 | 1051 | 2781 | 1318 | 4505 | 4470 | 1428 |

At spot requires the owner's `cover_at_hold`. Once a soldier leaves
three metres and the owner records departure, walking back need not
restore it. Past cap includes the wait for the next review. An ATTACK
can run over a buried STOP. The owner keeps the claim until someone is
free to follow, even though the soldier may no longer be there.

| Variable | Idle | Count | Prone | Kneeling | Standing | Estimate | Last sight | Start only | ATTACK |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| off | screen | 4400 | 1018 | 2464 | 918 | 2288 | 864 | 1248 | 823 |
| off | open | 8057 | 4230 | 2208 | 1619 | 5379 | 2258 | 420 | 3041 |
| on | screen | 2133 | 627 | 887 | 619 | 342 | 961 | 830 | 204 |
| on | open | 6710 | 4312 | 1248 | 1150 | 1365 | 2825 | 2520 | 966 |

The photograph described a prone idle soldier by a wall. The narrow
count drops from 1,018 to 627 seconds. Count a motionless man without
a task who has lost his held spot as idle too, and it barely changes,
1,020 against 1,006. The screen can be a building or other hard
obstacle. It need not be a low wall. The six return pairs alone show
more total time behind a screen (27.1% to 35.5%). Across all nine
the proportions are 32.9% and 33.8%. Where a man is pointed and
which estimate is available can differ between the arms.

| Scenes | Variable | Fights | Alive | Held | At spot | Screen | Both | Idle prone screened | Include departed |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| All | off | 9 | 17954 | 682 | 279 | 5904 | 179 | 1018 | 1020 |
| All | on | 9 | 17520 | 7058 | 2120 | 5929 | 1963 | 627 | 1006 |
| Returns | off | 6 | 13334 | 593 | 207 | 3614 | 121 | 686 | 688 |
| Returns | on | 6 | 12900 | 6346 | 1910 | 4577 | 1753 | 410 | 775 |
| No new sight | off | 3 | 7200 | 358 | 79 | 2045 | 57 | 331 | 331 |
| No new sight | on | 3 | 6300 | 3265 | 912 | 2284 | 903 | 16 | 302 |

Both means still at a held spot and screened. Include departed adds
stationary men outside that spot despite a retained hold to the prone
idle count. No new sight uses the three pairs without another
corroborated sight.

<details>
<summary>Each post, both shares over all living soldier-seconds</summary>

| Fight | Alive | Held | Share | At spot | Share | Halt at spot | Idle screened | Idle open |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Sofia-1-off | 2400 | 85 | 3.5% | 47 | 2.0% | 47 | 395 | 870 |
| Sofia-1-on | 1800 | 1500 | 83.3% | 361 | 20.1% | 352 | 0 | 257 |
| Sofia-3-off | 2400 | 273 | 11.4% | 32 | 1.3% | 32 | 469 | 911 |
| Sofia-3-on | 2100 | 1765 | 84.0% | 551 | 26.2% | 551 | 24 | 125 |
| Neochori-1-off | 2100 | 120 | 5.7% | 74 | 3.5% | 65 | 518 | 970 |
| Neochori-1-on | 2400 | 493 | 20.5% | 190 | 7.9% | 160 | 397 | 1171 |
| Neochori-3-off | 1800 | 51 | 2.8% | 18 | 1.0% | 18 | 121 | 1143 |
| Neochori-3-on | 1800 | 1299 | 72.2% | 306 | 17.0% | 298 | 107 | 162 |
| Kavala-1-off | 2234 | 64 | 2.9% | 36 | 1.6% | 35 | 269 | 1058 |
| Kavala-1-on | 2400 | 1289 | 53.7% | 502 | 20.9% | 502 | 75 | 424 |
| Kavala-3-off | 2400 | 0 | 0.0% | 0 | 0.0% | 0 | 686 | 1604 |
| Kavala-3-on | 2400 | 0 | 0.0% | 0 | 0.0% | 0 | 600 | 1800 |
| Sofia-4-off | 1260 | 23 | 1.8% | 14 | 1.1% | 14 | 309 | 326 |
| Sofia-4-on | 1260 | 712 | 56.5% | 210 | 16.7% | 210 | 100 | 251 |
| Neochori-4-off | 1680 | 66 | 3.9% | 58 | 3.5% | 58 | 385 | 755 |
| Neochori-4-on | 1680 | 0 | 0.0% | 0 | 0.0% | 0 | 210 | 1470 |
| Kavala-4-off | 1680 | 0 | 0.0% | 0 | 0.0% | 0 | 1248 | 420 |
| Kavala-4-on | 1680 | 0 | 0.0% | 0 | 0.0% | 0 | 620 | 1050 |

</details>

### Five minutes later

The last one-second sample from each of the twelve return scenes.
Each man counts once.

| Variable | Alive | COMBAT | Hold | Share | Halt trip | Halt here | Other trip | Other here | Task outside | Moving | Idle |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| off | 44 | 44 | 0 | 0.0% | 0 | 0 | 0 | 0 | 0 | 8 | 36 |
| on | 43 | 43 | 19 | 44.2% | 12 | 4 | 3 | 0 | 0 | 4 | 20 |

| Variable | At spot | Held | Prone | Kneeling | Standing | Screen | ATTACK | Squad stopped | Past cap |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| off | yes | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| off | no | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| on | yes | 6 | 2 | 2 | 2 | 6 | 0 | 0 | 0 |
| on | no | 13 | 5 | 2 | 6 | 3 | 12 | 13 | 8 |

| Variable | Idle | Count | Prone | Kneeling | Standing | Estimate | Last sight | Start only | ATTACK |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| off | screen | 11 | 2 | 5 | 4 | 7 | 4 | 0 | 2 |
| off | open | 25 | 13 | 6 | 6 | 15 | 10 | 0 | 5 |
| on | screen | 4 | 2 | 0 | 2 | 0 | 4 | 0 | 0 |
| on | open | 16 | 8 | 5 | 3 | 4 | 12 | 0 | 3 |

The hold identities all agree with the snapshot immediately before
return. One posture per arm changed between the sample and snapshot.
The three pairs without a new corroborated sight finished with 24
survivors off, seven moving and 17 idle. On there were 21, eleven
with a claim (three still at it), one moving outside a claim and nine
idle. All 87 survivors across the six pairs were still in COMBAT.

In Sofia-1-on the leader renewed three times. At 300 s he was behind
a screen high enough to block both eye heights. His four followers
with holds were all under ATTACK outside their recorded positions.
Man 5's cap had passed at 232.3 s while moving. He still had a claim
at the return. The owner released the position for another trip at
322.8 s. This follows the buried STOP and hand-back rules in
[task_rejoin](../../addons/main/lib/task.sqf) and the departure rule
in [the owner](../../addons/main/lib/owner.sqf).

### Posture by minute

The fourth minute includes 30 seconds of the MOVE scenes and the
fifth includes only returns. All view columns count kneeling seconds.
Only knee clear requires the prone ray to fail. Full view uses the
actual eye to the point, which can fail at the next wall.

| Minute | Variable | Held | Prone | Kneeling | Standing | Knee clear | Only knee clear | Full view | At spot |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | off | 588 | 81 | 208 | 299 | 175 | 4 | 12 | 211 |
| 1 | on | 1285 | 101 | 743 | 441 | 364 | 75 | 18 | 516 |
| 2 | off | 40 | 10 | 15 | 15 | 0 | 0 | 0 | 21 |
| 2 | on | 1548 | 415 | 358 | 775 | 193 | 8 | 11 | 454 |
| 3 | off | 54 | 4 | 25 | 25 | 11 | 0 | 0 | 47 |
| 3 | on | 1450 | 466 | 143 | 841 | 103 | 3 | 18 | 407 |
| 4 | off | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 4 | on | 1495 | 485 | 303 | 707 | 238 | 11 | 66 | 407 |
| 5 | off | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 5 | on | 1280 | 422 | 302 | 556 | 256 | 18 | 99 | 336 |

Narrow this to an unexpired Halt hold at the spot, command STOP,
speed below 0.5 m/s, no task, zero recorded mod suppression and ten
seconds since its last round. This is the observable quiet subset.
Engine suppression, stance ownership and the other guards can still
decide a review. Low means only the kneeling eye clears, high means
neither does. Hard is the separate close 0.60 m cover test.

| Variable | Screen | Quiet Halt | Prone | Kneeling | Standing | Hard | Held point | Kneel sees point |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| off | Low | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| off | High | 59 | 10 | 6 | 43 | 59 | 59 | 0 |
| off | Prone clear | 85 | 1 | 63 | 21 | 21 | 85 | 0 |
| on | Low | 75 | 4 | 68 | 3 | 75 | 75 | 0 |
| on | High | 1364 | 680 | 443 | 241 | 1364 | 1364 | 0 |
| on | Prone clear | 388 | 62 | 96 | 230 | 297 | 388 | 0 |

Of the 75 on seconds with this low screen, 68 were kneeling, 47 of
those from one follower in Sofia-1. None of the 68 had a full view.
A kneel can clear the near wall and face another across the street.
The off arm presented no comparable quiet low-screen seconds here.
There is no matched test of the posture change in these counts.

## The lives and the renewals

Count each formed hold touching the lull once, including those begun
earlier. Already due means the current deadline had passed before quiet.
Reach cap and renewing lives count distinct holds with a deadline in
the lull. Deadlines and renewals count every interval. Halt normally
gives the leader 120 seconds and a follower 300. A second landing in
the same episode can inherit an earlier deadline. Check an actual
renewal against both the owner's `renewed` record and the cap changing
on the same hold.

| Variable | Kind | Lives | New | Already due | Reach cap | Deadlines | Renewing lives | Renewals | At end |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| off | halt | 30 | 18 | 0 | 0 | 0 | 0 | 0 | 0 |
| off | other | 3 | 0 | 1 | 1 | 1 | 0 | 0 | 0 |
| on | halt | 41 | 29 | 0 | 11 | 16 | 4 | 9 | 18 |
| on | other | 8 | 1 | 2 | 4 | 4 | 0 | 0 | 4 |

**Nine renewals, all leaders.** Sofia-1 had three in quiet,
Sofia-3 and Neochori-3 two each, Sofia-4 two. In Sofia-1 the held
enemy's last corroborated sight was already 312 s old near the third
deadline. Seven Halt deadlines did not renew in quiet.

| First barrier | Count | Evidence at the deadline |
| --- | --- | --- |
| Moving | 1 | Sofia-1, man 5 above |
| No free hold | 4 | Sofia-1 man 1, Sofia-3 men 3, 4 and 7. All had lost the spot. Three also had ATTACK over STOP |
| No usable estimate | 1 | Neochori-1 leader at 110.6 s. The held target was dead and the last live estimate had disappeared |
| No close screen | 1 | Kavala-1 leader at 273.3 s. The held target had died and the new check failed the close-cover test |

The five followers kept their claims on `squad stopped`. Both leader
refusals ended as `max hold reached`, at 112.1 and 274.6 s. A follower
may remain held beyond the cap without earning another interval. Of
the other Halt exits in the lull, 22 off and 12 on read `threat lost`.
The on exception in [cover_exit_reason](../../addons/main/lib/task.sqf)
protects a holder only while his extra gap to his anchor stays below
five metres and combat cover is allowed. The probe did not log the
gap. It cannot attribute each such exit to a particular guard.

The first refusing condition comes from a read-only copy of the checks
in [halt_renew](../../addons/main/lib/halt.sqf), sampled from 0.15 s
before the deadline. A review can come later, a different release test
can run first, and conditions can change. These are observed barriers
at the deadline. Only the owner gives the actual outcome. An ordinary
hold and a Halt hold with the variable off cannot renew.

<details>
<summary>One line per hold touching the lull</summary>

Seconds relative to the start of quiet. Men numbered from zero, star
for leader when the hold began. Each fight numbers its holds separately.
End can be after the intervention. Censored means still present when the
mission ended. Superseded means the claim disappeared or changed identity
without a logged release. The replacement is the same man's new
movement within 0.15 s. The first cap and each later review belong to
the same identity.

| Fight | Man | Hold | Origin | Began | First cap | Renewed | Due without renewal | End | Reason |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Sofia-1-off | 7 | 3 | halt trip | -21.4 | 278.6 | – | – | 12.1 | leader moved off |
| Sofia-1-off | 3 | 5 | halt trip | -1.1 | 298.9 | – | – | 42.4 | threat lost |
| Sofia-1-off | 1 | 6 | halt trip | 11.3 | 311.3 | – | – | 42.4 | threat lost |
| Sofia-1-on | 5 | 2 | halt trip | -67.6 | 232.3 | – | 232.3 moving | 322.8 | superseded by incoming fire |
| Sofia-1-on | 0* | 3 | halt trip | -66.0 | 54.0 | 55.4, 176.6, 297.6 | – | 331.3 | superseded by position |
| Sofia-1-on | 6 | 7 | incoming fire trip | -43.3 | -13.4 | – | -13.4 ordinary hold | 337.3 | max hold reached |
| Sofia-1-on | 3 | 8 | incoming fire trip | -23.7 | 6.3 | – | 6.3 ordinary hold | 313.0 | superseded by incoming fire |
| Sofia-1-on | 1 | 9 | position (Halt) trip | -7.8 | 230.2 | – | 230.2 no free hold | 325.3 | superseded by incoming fire |
| Sofia-3-off | 4 | 6 | halt trip | -19.4 | 280.5 | – | – | 48.8 | threat lost |
| Sofia-3-off | 3 | 8 | halt trip | -13.8 | 286.2 | – | – | 51.8 | threat lost |
| Sofia-3-off | 1 | 10 | halt trip | -10.2 | 289.8 | – | – | 48.8 | threat lost |
| Sofia-3-off | 7 | 11 | halt trip | 1.3 | 301.3 | – | – | 51.8 | threat lost |
| Sofia-3-off | 2 | 12 | halt trip | 13.6 | 313.6 | – | – | 48.8 | threat lost |
| Sofia-3-off | 6 | 13 | halt trip | 14.7 | 314.7 | – | – | 51.8 | threat lost |
| Sofia-3-on | 4 | 2 | halt trip | -65.7 | 234.3 | – | 234.3 no free hold | 304.4 | superseded by incoming fire |
| Sofia-3-on | 6 | 3 | incoming fire trip | -48.0 | -18.0 | – | -18.0 ordinary hold | 308.3 | superseded by incoming fire |
| Sofia-3-on | 3 | 4 | halt trip | -47.0 | 253.0 | – | 253.0 no free hold | 308.0 | superseded by incoming fire |
| Sofia-3-on | 0* | 5 | halt here | -39.5 | 80.5 | 82.4, 204.0, 325.5 | – | 349.8 | superseded by position |
| Sofia-3-on | 7 | 8 | halt trip | -6.7 | 293.3 | – | 293.3 no free hold | 306.5 | superseded by incoming fire |
| Sofia-3-on | 1 | 9 | halt trip | 31.7 | 331.7 | – | – | 58.1 | STOP replaced by no command |
| Sofia-3-on | 1 | 10 | halt here | 61.1 | 361.1 | – | – | 360.6 | superseded by incoming fire |
| Neochori-1-off | 7 | 5 | incoming fire here | -11.0 | 19.0 | – | 19.0 ordinary hold | 45.3 | max hold reached |
| Neochori-1-off | 3 | 6 | halt trip | -7.3 | 292.7 | – | – | 14.9 | leader moved off |
| Neochori-1-off | 0* | 7 | halt trip | -0.1 | 119.9 | – | – | 45.3 | threat lost |
| Neochori-1-off | 5 | 8 | halt trip | 117.9 | 417.9 | – | – | 123.9 | leader moved off |
| Neochori-1-off | 7 | 9 | halt trip | 140.0 | 440.0 | – | – | 148.2 | threat lost |
| Neochori-1-on | 6 | 3 | incoming fire trip | -13.7 | 16.3 | – | 16.3 ordinary hold | 112.1 | max hold reached |
| Neochori-1-on | 0* | 4 | halt here | -9.4 | 110.6 | – | 110.6 no usable estimate | 112.1 | max hold reached |
| Neochori-1-on | 3 | 5 | halt trip | 0.2 | 300.2 | – | – | 33.3 | STOP replaced by no command |
| Neochori-1-on | 4 | 6 | halt trip | 3.8 | 303.8 | – | – | 112.1 | threat lost |
| Neochori-1-on | 3 | 7 | halt here | 36.3 | 336.3 | – | – | 112.1 | threat lost |
| Neochori-1-on | 1 | 8 | halt trip | 60.4 | 360.3 | – | – | 112.1 | anchor too far |
| Neochori-3-off | 3 | 5 | halt trip | -11.1 | 288.9 | – | – | 5.8 | threat lost |
| Neochori-3-off | 1 | 6 | halt trip | -7.3 | 292.7 | – | – | 5.8 | threat lost |
| Neochori-3-off | 5 | 7 | halt trip | 7.8 | 307.8 | – | – | 39.2 | threat lost |
| Neochori-3-off | 3 | 8 | halt trip | 31.2 | 331.2 | – | – | 39.2 | threat lost |
| Neochori-3-on | 5 | 8 | incoming fire trip | -16.8 | 13.1 | – | 13.1 ordinary hold | 14.9 | max hold reached |
| Neochori-3-on | 6 | 9 | incoming fire trip | -4.2 | 25.7 | – | – | 2.8 | threat lost |
| Neochori-3-on | 3 | 10 | incoming fire trip | 2.7 | 32.7 | – | – | 8.8 | threat lost |
| Neochori-3-on | 1* | 11 | halt here | 17.9 | 137.9 | 139.3, 260.3, 381.4 | – | 400.0 | censored |
| Neochori-3-on | 3 | 12 | halt trip | 44.8 | 344.8 | – | – | 314.6 | superseded by incoming fire |
| Neochori-3-on | 4 | 13 | halt trip | 47.4 | 347.4 | – | 347.4 moving | 400.0 | censored |
| Neochori-3-on | 5 | 14 | halt trip | 51.7 | 351.7 | – | 351.7 moving | 400.0 | censored |
| Neochori-3-on | 6 | 15 | halt trip | 63.7 | 363.7 | – | – | 314.1 | superseded by incoming fire |
| Kavala-1-off | 7 | 2 | incoming fire trip | -30.5 | -0.5 | – | -0.5 ordinary hold | 0.5 | max hold reached |
| Kavala-1-off | 4 | 3 | halt trip | -9.8 | 290.2 | – | – | 3.6 | covered |
| Kavala-1-off | 3 | 4 | incoming fire trip | -8.6 | 21.4 | – | – | 0.5 | threat lost |
| Kavala-1-off | 6 | 5 | halt trip | 21.2 | 321.1 | – | – | 70.7 | threat lost |
| Kavala-1-off | 6 | 6 | halt trip | 119.4 | 419.4 | – | – | 125.4 | threat lost |
| Kavala-1-off | 2 | 7 | halt trip | 120.3 | 420.3 | – | – | 125.4 | threat lost |
| Kavala-1-on | 5 | 2 | halt here | -2.3 | 297.7 | – | – | 22.6 | leader moved off |
| Kavala-1-on | 4 | 3 | halt trip | 0.8 | 300.7 | – | – | 19.2 | leader moved off |
| Kavala-1-on | 2 | 4 | halt trip | 24.9 | 324.9 | – | – | 43.7 | threat lost |
| Kavala-1-on | 6 | 5 | halt trip | 35.9 | 335.9 | – | – | 49.8 | threat lost |
| Kavala-1-on | 4 | 6 | halt trip | 47.8 | 347.8 | – | – | 62.0 | threat lost |
| Kavala-1-on | 5 | 7 | halt trip | 62.6 | 362.6 | – | – | 274.6 | threat lost |
| Kavala-1-on | 6 | 8 | halt trip | 67.9 | 367.9 | – | – | 77.2 | threat lost |
| Kavala-1-on | 4 | 9 | halt trip | 76.2 | 376.2 | – | – | 274.6 | threat lost |
| Kavala-1-on | 6 | 10 | halt trip | 93.1 | 393.1 | – | – | 101.6 | threat lost |
| Kavala-1-on | 6 | 11 | halt trip | 111.7 | 411.6 | – | – | 274.6 | anchor too far |
| Kavala-1-on | 2 | 12 | halt trip | 125.9 | 425.9 | – | – | 153.3 | STOP replaced by no command |
| Kavala-1-on | 7 | 13 | halt trip | 130.3 | 430.3 | – | – | 274.6 | anchor too far |
| Kavala-1-on | 1 | 14 | halt trip | 152.8 | 452.7 | – | – | 274.6 | threat lost |
| Kavala-1-on | 0* | 15 | halt here | 153.3 | 273.3 | – | 273.3 no close screen | 274.6 | max hold reached |
| Kavala-1-on | 3 | 16 | halt trip | 181.2 | 481.2 | – | – | 274.6 | threat lost |
| Kavala-1-on | 2 | 17 | halt trip | 213.5 | 513.5 | – | – | 274.6 | threat lost |
| Kavala-1-on | 0* | 18 | halt trip | 278.5 | 398.5 | 399.0 | – | 400.0 | censored |
| Kavala-1-on | 3 | 19 | halt trip | 280.4 | 580.3 | – | – | 400.0 | censored |
| Kavala-1-on | 6 | 20 | halt here | 298.8 | 598.8 | – | – | 400.0 | censored |
| Sofia-4-off | 2 | 5 | halt trip | -44.2 | 255.8 | – | – | 3.0 | leader moved off |
| Sofia-4-off | 2 | 9 | halt trip | 11.6 | 311.6 | – | – | 18.2 | leader moved off |
| Sofia-4-off | 7 | 10 | halt trip | 158.7 | 458.7 | – | – | 172.5 | STOP replaced by no command |
| Sofia-4-on | 1 | 2 | halt trip | -68.0 | 231.9 | – | – | 212.6 | squad moving |
| Sofia-4-on | 0* | 12 | halt here | -39.4 | 80.6 | 82.3, 203.5 | – | 212.6 | squad moving |
| Sofia-4-on | 4 | 14 | incoming fire trip | -15.6 | 14.4 | – | 14.4 ordinary hold | 212.6 | max hold reached |
| Sofia-4-on | 3 | 15 | halt trip | -14.7 | 285.3 | – | – | 82.3 | anchor too far |
| Neochori-4-off | 6 | 3 | halt trip | -23.5 | 276.5 | – | – | 20.9 | threat lost |
| Neochori-4-off | 4 | 5 | halt trip | 106.3 | 406.3 | – | – | 128.2 | threat lost |
| Neochori-4-off | 1 | 6 | halt trip | 107.9 | 407.8 | – | – | 114.9 | threat lost |
| Neochori-4-off | 3 | 7 | halt trip | 112.1 | 412.0 | – | – | 117.9 | threat lost |
| Neochori-4-off | 2 | 8 | halt trip | 122.3 | 422.3 | – | – | 130.1 | threat lost |
| Neochori-4-off | 1 | 9 | halt trip | 126.0 | 425.9 | – | – | 128.2 | new order |

</details>

## How long a place lasts

Sample the holder's own `targetKnowledge` for his named opponent. A
place is a known nonzero estimate. Apply [anchor_from_knowledge](../../addons/main/lib/geometry.sqf)
with age waived to both arms. Precision and bearing limits still apply.
A holder may also borrow a squad mate's place on renewal. The individual
sample tests the direct answer.

Group the live opponents by seconds since their last corroborated sight
by the squad. Knowledge age instead uses the later of the soldier's
sight and danger dates. A shared estimate can have neither. Error is
what Arma reports. Drift is horizontal distance from the estimate at
the squad's last sighting. Actual miss measures distance to the real
man now, including the scripted withdrawal. Triples give lower quartile,
median and upper quartile among available readings.

| Variable | Sight age | Live | Place | Accepted | Undated | Knowledge age | Error m | Drift m | Actual miss m |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| off | unknown | 93 | 93 | 93 | 8 | 29.9 / 40.7 / 50.9 | 0.1 / 0.1 / 33.3 | – | 25.9 / 38.4 / 38.4 |
| off | 0–30 | 173 | 173 | 173 | 10 | 11.9 / 20.3 / 134.1 | 0.0 / 0.0 / 0.0 | 0.0 / 0.0 / 13.8 | 0.3 / 0.3 / 21.7 |
| off | 30–60 | 111 | 111 | 111 | 0 | 24.8 / 36.0 / 49.3 | 0.0 / 0.0 / 0.0 | 13.8 / 15.7 / 21.8 | 10.7 / 21.7 / 28.6 |
| off | 60–120 | 273 | 273 | 273 | 0 | 33.0 / 42.9 / 52.6 | 0.2 / 0.2 / 0.2 | 16.1 / 16.1 / 16.1 | 9.3 / 9.3 / 13.0 |
| off | 120–180 | 10 | 10 | 10 | 1 | 10.8 / 12.8 / 14.8 | 0.0 / 0.0 / 0.0 | 17.0 / 17.0 / 17.0 | 0.4 / 0.4 / 0.4 |
| off | 180–240 | 5 | 5 | 5 | 0 | 0.0 / 0.0 / 17.8 | 0.0 / 0.0 / 0.0 | 17.0 / 17.0 / 17.0 | 0.4 / 0.4 / 0.4 |
| on | unknown | 805 | 792 | 792 | 112 | 64.7 / 138.0 / 204.9 | 0.0 / 0.0 / 0.0 | – | 1.4 / 1.4 / 15.2 |
| on | 0–30 | 363 | 363 | 363 | 58 | 17.3 / 29.3 / 76.3 | 0.0 / 0.0 / 0.1 | 0.0 / 0.0 / 1.5 | 0.3 / 0.4 / 15.8 |
| on | 30–60 | 419 | 419 | 419 | 30 | 36.3 / 45.2 / 54.6 | 0.0 / 0.1 / 0.2 | 1.4 / 13.9 / 32.4 | 11.8 / 22.6 / 26.3 |
| on | 60–120 | 997 | 997 | 997 | 52 | 71.6 / 88.8 / 104.6 | 0.0 / 0.1 / 0.2 | 1.4 / 4.5 / 23.5 | 7.8 / 17.4 / 31.5 |
| on | 120–180 | 950 | 950 | 950 | 0 | 131.3 / 148.2 / 163.8 | 0.0 / 0.1 / 0.2 | 1.4 / 7.5 / 32.4 | 2.9 / 17.4 / 31.5 |
| on | 180–240 | 888 | 888 | 888 | 0 | 191.3 / 208.3 / 224.2 | 0.0 / 0.1 / 0.2 | 1.4 / 7.5 / 32.4 | 2.9 / 17.4 / 31.5 |
| on | 240–300 | 779 | 779 | 779 | 0 | 251.0 / 268.5 / 284.7 | 0.0 / 0.1 / 0.1 | 1.4 / 7.7 / 52.6 | 0.3 / 15.8 / 26.3 |
| on | 300+ | 304 | 304 | 304 | 0 | 297.8 / 306.7 / 315.6 | 0.0 / 0.1 / 0.1 | 4.5 / 11.8 / 35.9 | 2.9 / 17.4 / 31.5 |

The off arm had 665 live-target samples, all accepted. On, 5,492
of 5,505. The other 17 and 1,553 hold-seconds respectively named
dead opponents. An estimate can remain available for a dead opponent.
Renewal checks the opponent and may seek a replacement.

All thirteen live failures were Neochori-1-on, man 3, hold 7, opponent
7, seconds 99–111. His date was absent even when the estimate was
accepted. The leader's last available reading for that opponent was
120.4 s old at second 98. The leader's own hold named opponent 2,
dead by second 102. At the cap nobody had an accepted *live* place.

A second check prevents a short hold from hiding a later loss. Follow
each initially accepted defender–attacker pair through all 300 samples,
including defenders outside holds. Require a corroborated sight before
the lull, both alive throughout and no new corroborated sight of that
attacker in the lull. A missing place does not remove a pair.

| Variable | Second | Pairs | Known | Place | Accepted | Time since sight | Drift m | Actual miss m |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| off | 1 | 72 | 72 | 72 | 72 | 10.8 / 29.3 / 30.7 | 1.0 / 4.5 / 36.3 | 2.9 / 11.2 / 34.2 |
| off | 60 | 72 | 72 | 72 | 72 | 69.8 / 88.3 / 89.7 | 1.0 / 4.5 / 36.3 | 2.9 / 11.2 / 34.2 |
| off | 120 | 72 | 72 | 72 | 72 | 129.8 / 148.3 / 149.7 | 1.0 / 4.5 / 36.3 | 2.9 / 11.2 / 34.2 |
| off | 180 | 72 | 72 | 72 | 72 | 189.9 / 208.3 / 209.7 | 1.0 / 4.5 / 36.3 | 2.9 / 11.2 / 34.2 |
| off | 240 | 72 | 72 | 72 | 72 | 249.8 / 268.3 / 269.7 | 1.0 / 4.5 / 36.3 | 2.9 / 11.2 / 34.2 |
| off | 300 | 72 | 72 | 72 | 72 | 309.8 / 328.3 / 329.7 | 1.0 / 4.5 / 36.3 | 2.9 / 11.2 / 34.2 |
| on | 1 | 126 | 126 | 126 | 126 | 17.1 / 22.0 / 28.0 | 7.5 / 19.1 / 35.9 | 9.8 / 21.9 / 40.1 |
| on | 60 | 126 | 126 | 126 | 126 | 76.1 / 81.0 / 87.0 | 7.5 / 14.5 / 32.1 | 6.1 / 16.6 / 34.1 |
| on | 120 | 126 | 126 | 126 | 126 | 136.1 / 141.0 / 147.0 | 7.5 / 14.5 / 32.1 | 6.1 / 16.6 / 34.1 |
| on | 180 | 126 | 126 | 126 | 126 | 196.1 / 201.0 / 207.0 | 7.5 / 14.5 / 32.1 | 6.1 / 16.6 / 34.1 |
| on | 240 | 126 | 126 | 126 | 126 | 256.1 / 261.0 / 267.0 | 7.5 / 14.5 / 32.1 | 6.1 / 16.6 / 34.1 |
| on | 300 | 126 | 126 | 126 | 126 | 316.1 / 321.0 / 327.0 | 7.7 / 19.1 / 35.9 | 2.9 / 15.3 / 31.5 |

Those 72 and 126 pairs cover just nine and twenty distinct opponents
within fights. There was no rejection even between the tabulated
times. Exclude every opponent with any new sampled personal date too
and 72 and 101 pairs remain, still with no losses. The oldest surviving
corroborated sight was 351.6 s off and 362.7 s on. At second 300 the
median reported error was at most 0.1 m in either arm, while median
actual misses were 11.2 m and 15.3 m. The scripted displacement matters
here. The error is no guarantee the man is still there.

### A place without a corroborated sight

Follow the same initially accepted pairs without a corroborated
sighting of that opponent, also checking the shorter MOVE scenes.
Even these often have personal dates. Count the first rejection or
loss of knowledge. For such an opponent the observer can omit a row
only when he is unknown and no hold names him. Missing then counts
as lost. Min and max are ages of the last accepted knowledge where
dated, in seconds. No date counts undated last readings among losses.

| Fight | Pairs | Lost | Enemy | First missing second | No date | Min age | Max age |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Sofia-3-on | 7 | 7 | 7 | 135, 136 | 0 | 152.0 | 206.0 |
| Neochori-1-off | 14 | 0 | – | – | 0 | – | – |
| Neochori-1-on | 8 | 8 | 7 | 98, 99 | 5 | 120.2 | 137.8 |
| Neochori-3-off | 18 | 6 | 4 | 198, 199 | 0 | 222.3 | 223.2 |
| Neochori-3-on | 6 | 6 | 5 | 152, 153 | 6 | – | – |
| Kavala-1-on | 8 | 0 | – | – | 0 | – | – |
| Neochori-4-off | 8 | 8 | 4 | 66, 85, 87 | 0 | 101.5 | 125.4 |

Among the return pairs, 27 of 61 such estimates failed. Loss was
simultaneous to within the stagger of the squad samples for each of
four opponents, at 98–199 s into quiet. The eight more in
Neochori-4-off include two earlier rejections with the place still
known, error 52.45 m, where bearing precision also matters. No
single age explains when Arma forgets or when the anchor fails.

## On return

Stand and Line are seconds from return to a possible line from a
hypothetical 1.53 m eye and the actual eye respectively. Sight and
shot lags start at Line. Sight needs a new engine stamp. The first
defender shot may have another cause. Shots count the full 100 s.
Hits count the first 30 s from Line.

| Fight | Stand | Line | Sight lag | Shot lag | Post shots | Column shots | Hits |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Sofia-1-off | 2.9 | 2.9 | 0.3 | 1.3 | 54 | 19 | 3 |
| Sofia-1-on | 0.0 | 0.0 | 5.0 | 5.9 | 52 | 78 | 6 |
| Sofia-3-off | 0.0 | 0.1 | 4.9 | 4.6 | 63 | 10 | 0 |
| Sofia-3-on | 0.0 | 2.3 | 0.3 | 0.6 | 102 | 199 | 9 |
| Neochori-1-off | 0.8 | 1.0 | 0.3 | 0.3 | 26 | 8 | 0 |
| Neochori-1-on | 2.6 | 2.6 | 9.5 | 9.9 | 65 | 2 | 0 |
| Neochori-3-off | 1.2 | 15.1 | 4.3 | 5.1 | 56 | 47 | 3 |
| Neochori-3-on | 1.8 | 1.8 | 0.5 | 1.7 | 74 | 87 | 5 |
| Kavala-1-off | 0.0 | 0.0 | 1.1 | 1.3 | 2 | 0 | 0 |
| Kavala-1-on | 2.0 | 2.0 | 0.2 | 0.3 | 18 | 8 | 0 |
| Kavala-3-off | 16.0 | 13.0 | 29.5 | 2.5 | 124 | 42 | 1 |
| Kavala-3-on | 26.5 | 26.5 | 1.7 | 2.0 | 56 | 24 | 3 |

| Variable | Held | Hits | Prone | Kneeling | Standing |
| --- | --- | --- | --- | --- | --- |
| off | yes | 0 | 0 | 0 | 0 |
| off | no | 7 | 0 | 1 | 6 |
| on | yes | 3 | 0 | 3 | 0 |
| on | no | 20 | 0 | 8 | 12 |

Median sight lag fell from 2.7 to 1.1 s and median shot lag was
1.9 s in each arm. Four sight lags fell, two rose. Kavala-3-off
fired well before a confirmed sight. At Kavala-1-off no attacker
fired on return. This is a small comparison of unequal fights.

Defenders took 7 and 23 Hit events. Only three on were while held.
Collapsing events on the same man at the same timestamp still leaves
7 and 16. Five and seven men were hit and one and six died in the
interval. From the instant of return instead the events number 7
and 18. The adverse difference deserves attention, especially in
Sofia where the on arm faced 15 returning enemies against nine off.
Both sides used the variable. No attribution to the quiet posture
or to the defensive holds is possible from this.

<details>
<summary>Two ways of starting the 30 seconds and the number of men affected</summary>

The last four columns use the actual line.

| Fight | Hits after return | Hits after line | Distinct soldier and time | Men hit | Dead |
| --- | --- | --- | --- | --- | --- |
| Sofia-1-off | 3 | 3 | 3 | 3 | 0 |
| Sofia-1-on | 6 | 6 | 2 | 1 | 1 |
| Sofia-3-off | 0 | 0 | 0 | 0 | 0 |
| Sofia-3-on | 9 | 9 | 8 | 4 | 3 |
| Neochori-1-off | 0 | 0 | 0 | 0 | 0 |
| Neochori-1-on | 0 | 0 | 0 | 0 | 0 |
| Neochori-3-off | 3 | 3 | 3 | 1 | 1 |
| Neochori-3-on | 3 | 5 | 3 | 1 | 1 |
| Kavala-1-off | 0 | 0 | 0 | 0 | 0 |
| Kavala-1-on | 0 | 0 | 0 | 0 | 0 |
| Kavala-3-off | 1 | 1 | 1 | 1 | 0 |
| Kavala-3-on | 0 | 3 | 3 | 1 | 1 |

</details>

## On getting a waypoint

Times from MOVE to the end of the original hold, movement at least
0.5 m/s for half a second (dated to its start), and two metres from
the original spot. These measure movement in any direction. A man
already running can score zero. A dash can also mean that the man
never reached the mark in 90 s. A star marks the leader at MOVE.

| Fight | Man | Command | Hold | End | Moving | 2 m | Held at 10 | State at 10 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Sofia-4-off | 0* | none | – | – | 2.1 | 3.3 | – | MOVE |
| Sofia-4-off | 1 | ATTACK | – | – | 0.0 | 0.8 | – | ATTACK |
| Sofia-4-off | 2 | ATTACK | – | – | 0.0 | 1.2 | – | ATTACK |
| Sofia-4-off | 4 | ATTACK | – | – | 4.0 | 8.2 | – | ATTACK |
| Sofia-4-off | 6 | ATTACK | – | – | 4.7 | 4.9 | – | ATTACK |
| Sofia-4-off | 7 | ATTACK | – | – | 11.4 | 11.8 | – | ATTACK |
| Sofia-4-on | 0* | STOP | 12 | 2.6 | 4.8 | 5.4 | – | MOVE |
| Sofia-4-on | 1 | ATTACK | 2 | 2.6 | 1.5 | 2.1 | – | ATTACK |
| Sofia-4-on | 2 | none | – | – | 2.0 | 2.4 | – | MOVE |
| Sofia-4-on | 3 | none | – | – | 0.0 | 4.7 | – | MOVE |
| Sofia-4-on | 4 | ATTACK | 14 | 2.6 | 0.0 | 0.6 | – | ATTACK |
| Sofia-4-on | 7 | ATTACK | – | – | 0.0 | 0.5 | – | ATTACK |
| Neochori-4-off | 0* | none | – | – | 2.2 | 3.2 | – | MOVE |
| Neochori-4-off | 1 | none | – | – | 6.2 | 7.0 | – | MOVE |
| Neochori-4-off | 2 | none | – | – | 3.2 | 3.6 | – | MOVE |
| Neochori-4-off | 3 | none | – | – | 2.5 | 3.7 | – | MOVE |
| Neochori-4-off | 4 | none | – | – | 3.5 | 3.9 | – | MOVE |
| Neochori-4-off | 5 | ATTACK | – | – | 0.0 | 0.6 | – | ATTACK |
| Neochori-4-off | 6 | ATTACK | – | – | 0.0 | 0.4 | – | ATTACK |
| Neochori-4-off | 7 | none | – | – | 4.6 | 8.4 | – | MOVE |
| Neochori-4-on | 0* | none | – | – | 2.5 | 3.3 | – | MOVE |
| Neochori-4-on | 1 | none | – | – | 6.4 | 7.0 | – | MOVE |
| Neochori-4-on | 2 | none | – | – | 2.2 | 5.2 | – | MOVE |
| Neochori-4-on | 3 | none | – | – | 3.3 | 3.9 | – | MOVE |
| Neochori-4-on | 4 | none | – | – | 2.2 | 4.6 | – | MOVE |
| Neochori-4-on | 5 | none | – | – | 5.8 | 6.8 | – | MOVE |
| Neochori-4-on | 6 | none | – | – | 3.8 | 4.4 | – | MOVE |
| Neochori-4-on | 7 | none | – | – | 2.1 | 5.1 | – | MOVE |
| Kavala-4-off | 0* | none | – | – | 3.4 | 3.8 | – | MOVE |
| Kavala-4-off | 1 | none | – | – | 2.3 | 6.3 | – | MOVE |
| Kavala-4-off | 2 | none | – | – | 2.3 | 3.8 | – | MOVE |
| Kavala-4-off | 3 | none | – | – | 2.4 | 4.2 | – | MOVE |
| Kavala-4-off | 4 | none | – | – | 2.2 | 5.8 | – | MOVE |
| Kavala-4-off | 5 | none | – | – | 2.4 | 3.4 | – | MOVE |
| Kavala-4-off | 6 | none | – | – | 2.0 | 5.6 | – | MOVE |
| Kavala-4-off | 7 | none | – | – | 2.8 | 5.6 | – | MOVE |
| Kavala-4-on | 0* | none | – | – | 3.1 | 3.5 | – | MOVE |
| Kavala-4-on | 1 | none | – | – | 5.8 | 6.4 | – | MOVE |
| Kavala-4-on | 2 | none | – | – | 4.7 | 5.1 | – | MOVE |
| Kavala-4-on | 3 | none | – | – | 2.9 | 3.1 | – | MOVE |
| Kavala-4-on | 4 | none | – | – | 0.8 | 4.0 | – | MOVE |
| Kavala-4-on | 5 | none | – | – | 0.8 | 2.6 | – | MOVE |
| Kavala-4-on | 6 | none | – | – | 8.2 | 8.4 | – | MOVE |
| Kavala-4-on | 7 | none | – | – | 0.6 | 6.4 | – | MOVE |

Only Sofia on tested hand-back of existing holds. Both Halt holds
ended on `squad moving`, the overdue incoming-fire hold on `max hold
reached`. All three ended at 2.58 s. No man in either arm still
held at ten seconds. Median movement start 2.4 s in each arm,
two metres at 3.9 and 4.5 s off and on. One of 22 off began after
ten seconds, Sofia man 7 under ATTACK without a hold. All 22 on
began by 8.3 s. This gives one observed squad release.

## What a look on memory could use

Only the on arm. A window second needs no corroborated current view
and a squad sighting at least 30 but under 180 seconds old. Store
counts seconds with at least one such memory of any enemy after merging
personal and squad entries by enemy and newest date. Known applies
[the reader's filters](../../addons/main/lib/memory.sqf), including the
25 m exclusion for old reports. Both requires the squad window and a
readable memory. A particular memory can be old while the squad has
a fresh sight of someone else.

| Fight | Held | Seeing | Window | Store | Known | Both | At spot | Centre | Rise | Lane | Either | Any man | Named | New named |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Sofia-1-on | 1500 | 0 | 750 | 826 | 826 | 731 | 180 | 108 | 169 | 0 | 169 | 0 | 0 | 0 |
| Sofia-3-on | 1765 | 0 | 882 | 959 | 935 | 852 | 258 | 0 | 0 | 149 | 149 | 0 | 0 | 0 |
| Neochori-1-on | 493 | 98 | 87 | 479 | 314 | 52 | 8 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Neochori-3-on | 1299 | 21 | 1104 | 603 | 603 | 544 | 150 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Kavala-1-on | 1289 | 284 | 468 | 392 | 392 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Kavala-3-on | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Sofia-4-on | 712 | 81 | 300 | 712 | 712 | 300 | 99 | 0 | 33 | 0 | 33 | 0 | 0 | 0 |
| Neochori-4-on | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Kavala-4-on | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| All | 7058 | 484 | 3591 | 3971 | 3782 | 2479 | 695 | 108 | 202 | 149 | 351 | 0 | 0 | 0 |

The columns after Both require the holder to be at his spot. A possible
look there has to improve the view of a point. Test the remembered point
first, then eight bearings at half the proposed error radius. Keep the
first rise from the blind hold's geometry and preference for a kneel,
waiving freshness and leaving out the separate lean. Centre means the
rise worked on the point itself. For the first two cues test the existing
20 m lanes within 30 degrees, the corner offer, screen and duplication
checks. No reservation, turn, animation or frame allowance is taken.
These are openings before utility and permissions.

Any man requires a line to a live enemy's eye or torso within 30 degrees
of the resulting bearing. Named requires the remembered man. New named
also requires that he was hidden from the actual eye. Ground truth enters
only after choosing the geometry. Quiet STOP applies the same observable
subset as the posture table, here across all hold types. Newer dates
recomputes All with the later personal dates as well, using them only
from the time of the sample onward.

| Holds | Seconds | Window | Share | With memory | Rise | Lane | Either | Any man | New named |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| All | 7058 | 3591 | 50.9% | 2479 | 202 | 149 | 351 | 0 | 0 |
| At spot | 2120 | 977 | 46.1% | 695 | 202 | 149 | 351 | 0 | 0 |
| Quiet STOP | 1845 | 921 | 49.9% | 655 | 195 | 147 | 342 | 0 | 0 |
| Newer dates | 7058 | 2596 | 36.8% | 1417 | 147 | 103 | 250 | 0 | 0 |

On the primary clock 484 of 7,058 seconds had someone seeing
an enemy. Of the 3,591 window seconds, 2,479 had a readable old
memory and only 695 of those were at the held spot. There were
202 possible rises and 149 lane seconds. The 351 openings are
9.8% of window time and 4.97% of all hold time. That latter figure
is close to 5% by coincidence. The plan's test uses **window time**,
50.9%, or 36.8% on the second clock. In the three pairs with no
new corroborated sight 1,632 of 3,265 seconds met the window,
318 had openings.

Those 351 seconds came from four holds. Sofia-1 contributed 169 rises,
Sofia-3 a single leader's 149 lane seconds, Sofia-4 another 33 rises.
The two seconds in which a projected opening showed any man across
all ages were Sofia-4, seconds 67 and 68. In both the squad's latest
sighting was under a second old. Neither showed the named enemy.

Number of readable memories aged 30 to 180 per hold-second, by age of
the squad's youngest sighting. The columns from zero to eight count
seconds.

| Youngest s | Held | Seeing | At spot | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Undated | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| Under 30 | 2012 | 484 | 746 | 709 | 475 | 513 | 294 | 21 | 0 | 0 | 0 | 0 |
| 30–60 | 1064 | 0 | 328 | 567 | 97 | 57 | 155 | 188 | 0 | 0 | 0 | 0 |
| 60–120 | 1509 | 0 | 394 | 386 | 27 | 213 | 297 | 586 | 0 | 0 | 0 | 0 |
| 120–180 | 1018 | 0 | 255 | 159 | 189 | 297 | 64 | 309 | 0 | 0 | 0 | 0 |
| 180+ | 1455 | 0 | 397 | 1455 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

Now count each readable memory separately on the spot in the window,
by that memory's own age. Within uses a metre for every two seconds
past 30. Same requires a hard object screening the enemy within three
metres that also lies within three metres of the old spot on one of
eight rays at 0.60 m. This misses narrow objects and terrain without
an object. Both counts the overlap. Gone means alive and neither.
Already open tests the actual eye. The last two columns require a line
to the named enemy from the proposed eye.

| Memory s | Memories | Dead | Within | Same | Both | Gone | Miss m | Already open | Seen by rise | Seen by lane |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 30–60 | 257 | 19 | 73 | 0 | 0 | 165 | 8.5 / 14.5 / 37.1 | 0 | 0 | 0 |
| 60–120 | 941 | 179 | 477 | 0 | 0 | 285 | 14.5 / 22.7 / 37.1 | 0 | 0 | 0 |
| 120–180 | 861 | 180 | 646 | 0 | 0 | 35 | 8.5 / 22.7 / 31.0 | 0 | 0 | 0 |
| All | 2059 | 378 | 1196 | 0 | 0 | 485 | 9.2 / 22.7 / 37.1 | 0 | 0 | 0 |

Of 1,681 living memory observations there were 1,196 inside the
proposed radius, yet no view of the man. Wider radii make older
memories easier to count as within. Repeated readings of one place
do not constitute independent attempts. There were 7,327 readable
enemy entries over all window seconds. Geometry and truth checks cover
the 2,059 at the actual held spot. Departed holders have no opening
there to test. The missing observations leave the distribution of
enemy locations for departed claims unknown.

## What this settles

Use real hold positions and distinguish renewal from a STOP waiting
for hand-back. The admission here and renewal in place both operated
for minutes. Memory often lasted that long. There was ample time to
consider looking, but this withdrawal mostly put the man behind
something else. A decisive test of the look would have him cross back
through a lane during seconds 45–120, with confirmed opening contact
and enough cover at the post to keep a man there. These counts cannot
set the worth of looking or predict its hit rate. No look was ordered.

All 18 missions passed the fixture. The reader matched 35,474 living
samples, 189,194 estimate rows and 2,943 angle observations on one
build. All 82 hold lives touching the lull have owner starts. There
was one extra start and release between polls after a return, at
mission time 400.03 in Neochori-1-on (`anchor too far`). It affects
no quiet count. The observer and analysis are confined to the probe.
No change to the mod or harness.
