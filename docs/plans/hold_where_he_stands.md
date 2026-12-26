# A hold where he stands

[Participation from cover](../decision_roadmap.md#participation-from-cover) · Contributor build, 26 December 2026 · Base `d76b4dbf` · `hold_where_he_stands`

## Decision and scope

In towns the maintainer liked the [corner](corner_routine.md) and the
[look on a report](blind_hold_return.md) and saw too few of either. A man
already screened by the wall can win Stay and never be asked about its end.
Give him the same chance as a man who has just run there. Keep the solver,
the choice, the routine and its time budget. All three changes belong to
Dev: Body, off by default.

## Before the change

In `evasive_cover`, Stay writes the shelter and the duck. Only a Contact
Cover walk can pass its order to `task_hold_here`. That function clears the
walking task and assumes its cleanup has just given an owned STOP. Calling
it on a free soldier would clear another task and leave no claim. Sending
him through the scheduled walk unchanged would let `corner_aim` move the
destination, raise a prone soldier and then fail `cover_launch` within
1.2 m as “already there”. Neither protects his choice to stay.

## A run of zero length

For a fresh Stay, require the run to have been eligible in that comparison
(including the unit setting and search cooldown). A search skipped because
Stay already beat its upper bound counts. The one-second cache only renews
the duck. Check the actual spot for orders, locks, another man and
reservations through cover dispatch. Require free movement as well as task
priority. A Stay in an existing hold leaves its claim, clock and corner
alone. The handoff from a contact walk stays as it was.

Use the cover task's admission and preemption, then finish synchronously,
while the position and order are still known. Share the launch's capture
of formation leader, prior move and editable route, and the arrival's quiet
window and cap. As for a run, without an anchor or a move to return to there
is no hold. Give only the arrival STOP through the movement owner. No
travel stance, target lock, watch, hop or path. The normal move claim owns
the reservation, threat, holdAt, single call to `corner_consider`, release
on a new order and hand-back by `task_rejoin`. An order or eligibility
failure leaves the existing Stay response. Check both switch positions at
a real screen, the claim and hand-back, a repeat and refusals.

## What would count as harm

Written before comparing builds. Count a higher mean number dead per
fight, both sides combined, as an adverse result in that scene. Also flag
fewer attackers surviving even if the total masks it. Give paired variation
so the direction of the sample can be distinguished from reliable harm.
Slower ground with no extra losses is acceptable. Lost orders, an unowned
STOP, a hold renewed by repeated fire, script errors or a change with Body
off would also block acceptance. More holds alone do not prove more use.
Count offers, turns and rounds on broken ground and in both villages, ten
mirrored pairs per scene. Engine tests cannot establish how this looks or
how a human player's orders fare.

## The follower of a stopped squad

`git log -S'squad stopped'` traces the hand-back to `55cd2130`.
Following a squadmate already in STOP can leave the follower in STOP even
after that man moves on. The original probe found 17 stranded men in 32
squad fights. Hence `cover_handback_target` and `task_rejoin` keep the
claim until someone is safe to follow (`test_cover_hold`, H13).
`99b8986e` added the exclusion for a rise and `422afc71` kept a blind man
from choosing a return he could not make. The
[corner record](corner_known_enemies.md#at-a-cover-he-has-just-reached) describes the
case past the cap. The code can also get there **before** the cap, for
example on losing a threat or attempting to resume. The field records the
last reason for retention. It is no proof a routine still has time.

Keep the hand-back, refusal to offer resume, original cap and waiting for
covering fire. Only the routine permission and its trace may disregard
that reason under Body. An expired hold kept solely for cleanup must still
refuse. Check a real retained STOP before and after expiry and a report
at a wall with both switch positions.

## A player's squad

The [player Halt change](player_squad_halt_cover.md) left all other
initiative outside the player's maintenance branch. Removing the check
in `raise_in_cover_free` alone would still end seating in `corner_judge`.
A blind man would get no comparison at all, even when his corner asks for
one through `initiative_try`.

Admit the blind comparison for an owned player-squad STOP from the sweep
and from a corner. Keep general initiative, the separate Halt opt-in, the
limits on auto-targeting and the ban on interrupting a player's Engage.
Only an AI subordinate with player-squad cover enabled can qualify. A
different live assignment must keep its priority even when the assigned
man is out of sight. The existing AI-led blind exception would otherwise
let him look up at someone else. Recheck permission in the seated routine
and on the fire task's normal opening checks. Keep the existing player
release rules, including the original threat clock. No change to how
commands are detected.

Use the leadership substitute from the player-squad tests with a real AI
follower and a real STOP. Exercise the blind comparison through maintenance
and the corner through a turn and interruption. Player radio orders, a
remote leader and Zeus still need play.

## As built

The common functions in [task.sqf](../../addons/main/lib/task.sqf) are
`cover_take_order` (from `cover_launch`) and `cover_start_hold` (from
`task_move_to_cover`). The decision passes its order snapshot into
`task_set` for Stay only. A real run takes its snapshot after cleanup as
before. The zero-length arrival checks the original one again after
cleanup. A new STOP commits the existing ten-second movement cooldown and
25-second outdoor reservation. It counts as Stay, with no fictitious walk
or travel statistics. The [command inventory](../command_ownership.md)
names the issuer and cleanup. No new retained state.

There is a conservative limit on taking a **first** STOP. A follower free
of orders can return to his formation leader. A settled MOVE can supply a
prior point or an editable group route. Unlike a walk, a Stay has no leg
on which to uncover an order hidden by ATTACK, wait for an unsettled MOVE,
or brake under a dead leader. It does not take a new STOP in these cases.
A lone leader without an order has no return, as at ordinary arrival.
An existing hold under ATTACK retains the shipped rules. The risk in
`task_rejoin` of clearing an order given under a later ATTACK is
[already recorded](cover_leg_end.md) and outside this change.

A player's follower enters the existing `blind_try` only. A different
live assigned target vetoes both taking and continuing the look or turn.
No change to a free player's squad, the AI-only ATTACK pulse, the
squad-contact clock or the release decision. The maintenance and
`voluntary.sqf` entries are needed for a report even if he has no
personal target. Reconcile that guard with parallel work on voluntary
movement. There is no new offer, score or search.

## Checks

- [Stay](../../tools/test_harness/bcombat_test.VR/tests/test_evasive_cover.sqf)
  uses a real stone wall. It checks the two switch positions, refusals,
  claim, deadlines, corner record, expiry, release and a personal Move.
- [Retained and player-led corners](../../tools/test_harness/bcombat_test.VR/tests/test_corner_claims.sqf)
  run in the existing lanes. There is no safe follow at first in the
  retained case. In the player cases the test gives Stop, Move, Regroup,
  hold fire, a stance and a target. It waits for a turn in the hold-fire
  lane.
- [The blind hold test](../../tools/test_harness/bcombat_test.VR/tests/test_blind_hold.sqf)
  checks report admission on either switch position, expiry, player cover
  disabled, no claim, hold fire, stance and target. It calls maintenance
  with a substituted leader predicate and report age.

Early fixture failures are kept in the local logs. In `227910cc` the
leader with all AI disabled never took STOP. In `5ceeeb66` the follower
was checked before YELLOW reached him. Waiting for the command and mode
passed in `f0b781ed`. In `8b50348e` AI leaders standing in for the player
gave their own Engage before the test could give its order. With native
attack orders disabled on these fixture groups the lanes passed in
`3195532c`. Both blind tests passed in each joint run. The Stay test
passed in `7e7986b5` and again with the prior Move in `63e9c4ad`.

**Negative control.** Built an export of `d76b4dbf` under the ignored
test output tree with only the three changed fixtures copied in. In
`7f2e389a`, all three failed as intended. The Stay hold had zero fields
instead of nine. The retained man chose Stay, the player's man got no
look and neither took a corner. The untouched trace fixture passed.
Local log `.hemttout/test/base-check.rpt`.

**Candidate.** HEMTT 1.22.0 check and build with `--no-bin` passed, using
the bundled wiki in the sandbox. The harness self-test passed all five
steps. The addon PBO SHA-256 is
`bfc090f86ca856c54313cf25b0cd963f01567f99f9d36626f8d6b8f97214b0b2`.
The three changed tests and the trace test each passed 10/10 on fresh
servers in `10e4eb1b`, with zero harness script diagnostics. The logs
include the Linux engine's allowlisted pre-mission `a3_characters_f`
warning. Local log `.hemttout/test/body-ten.rpt`.

**Suite.** One `python3 tools/run_tests.py --hc -j auto` run
(`3193239c`) finished **138/140**, no skips or harness script diagnostics.
All changed tests and `test_hc_locality` passed. The failures were
`test_screened_stop` S2 (no control run ended open beside the barrier)
and `test_c3_hop_extensions` E1 (stopped 1.04 m from the spot). Each
passed once alone with `--no-build`, in `20e4faa7` and `7e4d1f3b`
respectively. The original failures remain unexplained. Logs under
`.hemttout/test/` are `hold-suite.rpt`, `screened.rpt` and
`extensions.rpt`.

## Comparison

Same checkout and addon on both sides. Only head forces Body on. The two
worlds use fresh 150 s missions at normal speed, with attacker sides
reversed, one trial per mission. Each scene has ten repeats in each
orientation, 20 mission pairs. The commands use the shared queue with
a queue session of the builder's own.

```sh
python3 tools/run_tests.py ab --base . --head . --head-setting bcombat_dev_body=true --repeat 10 --action-records both --action-trace --randomize-order --order-seed 13026 -k bench_teamfight --scenario '=broken_ground_24v24_w,=broken_ground_24v24_e,=village_24v24_w,=village_24v24_e'
python3 tools/run_tests.py ab --base . --head . --head-setting bcombat_dev_body=true --repeat 10 --action-records both --action-trace --randomize-order --order-seed 13026 -k bench_teamfight_altis --world Altis
```

[Routine use](../research/probes/routine_use/README.md) counts a hold
from its HOLD trace, including holds open at the end. The share offered
a corner uses all **completed routine records** as the denominator,
including “not looked”. Count the last three stages (not seated, no turn,
turns) as offers. The reader's printed offer percentage instead divides
by the previous row, those that looked. Holds with no recorded end have
no such verdict. Turns are started turns. Rounds are those the routine
reports when a turn closes. All counts except surviving attackers and
ground cover both sides. Recover roster counts by rounding each mission's
`aAlive` and `dAlive` times 24 before averaging. Ground is `aFwdM`,
metres per original attacker along the ordered axis.

### What happened

VR `ab1-948c9f05b795` and Altis `ab1-160c87ca18a8`, Arma 2.22.154089.
Both manifests give the same mounted mod `45e225cd3997` and the PBO above
on both sides. The benchmark sources are unchanged at `d76b4dbf`.
The common scene changes are WEST and EAST only and the two distance
limits at −1. Both sides recorded at level 2. Each side ran the requested
setting. All 120 missions finished, with no exclusions or script errors.
The standard analyzer checked the original files. VR measured 180 of
196 metrics on both sides, Altis 90 of 98. Every measure below has
20/20 mission pairs. The mean simulation to wall ratio was 1.00 in each
cell. The server cap was 60. Mean FPS was 60.7 to 60.9 in VR and
52.6 to 52.9 on Altis.

| Scene | Body | Holds | Offered / ended | Turns | Rounds | Attackers alive / 24 | Dead / 48 | Ground (m) |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Broken ground | Off | 105.65 | 747/1392 (53.7%) | 23.60 | 37.00 | 17.80 | 25.15 | 53.775 |
| Broken ground | On | 116.35 | 809/1537 (52.6%) | 24.25 | 38.30 | 19.15 | 23.20 | 58.555 |
| VR village | Off | 50.25 | 437/685 (63.8%) | 12.45 | 20.25 | 12.55 | 27.95 | 37.320 |
| VR village | On | 57.90 | 504/794 (63.5%) | 14.25 | 18.95 | 13.50 | 28.65 | 34.305 |
| Altis village | Off | 71.35 | 119/1076 (11.1%) | 4.15 | 8.05 | 18.60 | 11.90 | 44.885 |
| Altis village | On | 74.65 | 126/1132 (11.1%) | 3.25 | 4.50 | 19.25 | 12.60 | 49.820 |

**Both villages cross the harm line.** More attackers survived on
average in every scene. In the villages the defenders lost more than
the attackers gained. The changes in total dead, with 95% paired t
intervals over mission pairs (`tools/panel.py`, on minus off), were
−1.95 [−3.35, −0.55] on broken ground, +0.70 [−0.75, +2.15] in the VR
village and +0.70 [−1.33, +2.73] on Altis. More died in 4, 10 and 10
of the 20 pairs respectively. On Altis the central defending squad fell
from 6.8 to 5.5 survivors of eight. Across the three scenes the changes
in ground were +4.78 [−5.90, +15.46], −3.02 [−14.86, +8.83] and
+4.94 [−0.51, +10.38] m.

**More holds, little change in how often one offered a corner.** Holds
rose in 15, 12 and 13 pairs. Of completed routines that actually searched,
the shares offered were 55.4% → 54.0%, 64.9% → 64.7% and 12.8% →
12.5%. The following counts include actions during holds still open at
the end. These are totals across the 20 fights per side.

| Scene | Holds that set out | Sat down | Began a turn | Turns out | Turns that fired | Hits from turns | Looks on a report |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Broken ground | 348 → 357 | 339 → 348 | 290 → 295 | 402 → 415 | 227 → 231 | 92 → 79 | 55 → 69 |
| VR village | 202 → 251 | 197 → 239 | 165 → 206 | 206 → 230 | 118 → 123 | 36 → 59 | 10 → 23 |
| Altis village | 76 → 62 | 75 → 58 | 54 → 48 | 71 → 52 | 48 → 26 | 22 → 17 | 40 → 46 |

**Sofia on Altis is the weak result.** Of 881 completed searches that
found nothing with Body on, 51% recorded no line past the edge and 39%
no edge. Of 126 offers, 68 never set out. The largest reason in those
68 was being busy or away from cover (38%). Fewer turns fired and corner
rounds fell in 13 of 20 pairs. The change was −3.55 rounds a fight
[−6.54, −0.56], against +1.30 [−8.25, +10.85] on broken ground and
−1.30 [−9.56, +6.96] in the VR village. With Body on the attack made
more ground on Altis but the fraction lagging rose from 0.29 to 0.35.

### Limits and handoff

Hold on acceptance. These fights flag a cost in both villages and show
no consistent gain in corner fire. The intervals describe variation in
this one comparison. Neither village resolves the difference in deaths.
There was no matching A/A run. The trace itself costs time, and the
scenes have AI leaders throughout. The records do not mark Stay arrivals
separately, so the overall difference cannot be credited to any one
step. In play check the extra stationary holds, the return when the
leader moves again and a real player's commands, especially Engage and
a new target during a turn. No human, hosted, JIP or Zeus playtest here.

Read each directory under `.hemttout/test/ab/` with
`python3 tools/analyze_benchmarks.py <run>`,
`python3 tools/teamfight_analysis.py <run>` and
`python3 -I docs/research/probes/routine_use/use.py <run> --side base`
and again with `--side head`. The two local HTML replays generated by
`tools/teamfight_replay.py` validated against the logs for all 60 pairs.

**Beside the task, unchanged.** In `task.sqf`, `task_rejoin` can lose
the order buried under ATTACK described above. If the whole mod goes out
of scope while nobody is safe to follow, the same function can drop the
claim without clearing STOP. In `suppression.sqf`, `peek_clear` forgets
the weak stance when a player takes over. Whether the stance survives
on return to AI is unverified. Both latter cases are in the
[previous review](dev_adoption.md#a-second-outside-reading).

### Follow-up · Did Stay cost the next corner in Sofia?

Set after the first comparison and before reading the probe. **Two fewer
corner rounds per 150 s** (a quarter of the off rate) matter. The paired
95% interval must lie below −2 to establish that cost or above to rule it out.

**Count starts.** The earlier 1,427 → 1,493 are HOLD sequences. Repeated
release decisions can split a retained hold and successive holds can
share a sequence. Joining `cover/holding` to `CLOSE arrived holding` by
soldier and clock gives 1,158 → 1,210 starts (57.9 → 60.5 a fight).
All 96 without travel had a Stay option within 25 ms. The hold clock
confirms 93. Two men died and one fight ended before review. A very
short Stay could escape both samples.

**WIN names the squad.** Offers can repeat. Bound each row separately
by matching wins to holds in that squad and window, one per hold by its
first bid or seat attempt. Count “not seated” endings separately from
attempts. For direct counts, `ab1-bb190325950e` used the same PBO at
`c3e9b79f` with a temporary mission observer logging corner records and
offers by reference, slot and time. Five pairs each way, order seed 13027,
20/20 missions passed. All 78 → 77 wins matched, on 76 → 75 holds. Fired
uses the first-round event even in interrupted turns. Rounds use CLOSE.

| Scene and pairs | Body and start | Holds | Offered | Sat | Began a turn | Fired | Turns out / rounds |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Sofia 20 | Off arrival | 1,158 | 125–133 | 75 | 54 | 42 | 71 / 161 |
| | On arrival | 1,114 | 111–131 | 54 | 43 | 25 | 44 / 85 |
| | On Stay | 96 | 6–23 | 5 | 5 | 1 | 8 / 5 |
| Sofia probe 10 | Off arrival | 585 | 76 | 39 | 30 | 22 | 39 / 83 |
| | On arrival | 543 | 59 | 24 | 23 | 10 | 30 / 53 |
| | On Stay | 61 | 16 | 5 | 5 | 5 | 9 / 29 |
| VR village 20 | On arrival | 687 | 398–434 | 209 | 168 | 90 | 187 / 295 |
| | On Stay | 155 | 95–123 | 40 | 37 | 24 | 43 / 84 |
| Broken ground 20 | On arrival | 1,358 | 645–810 | 309 | 259 | 156 | 349 / 639 |
| | On Stay | 277 | 81–202 | 56 | 47 | 36 | 66 / 127 |

**Same slot and seconds.** In Sofia 17 counterparts were dead, 21 travelling
and 12 holding. Only 27 of 79 living men were within 10 m. During those
Stays the 79 began 24 trips, reached 15 holds, got 0–3 offers and never
sat. In 77 full ten-second windows from Stay (the cooldown), trips fell
18 → 2 with no seats either way. In the probe, one of ten trips during
Stays yielded fire, four rounds from a trip begun 29.8 s later.

Over whole original fights the 81 slots with a Stay went from 29 rounds
to 23, the rest from 132 to 67. In the 19 pairs with a Stay, turns closed
**before the first Stay** already gave 32 rounds off and zero on. The
Body-on fight selects the slots and times. Positions and threats diverge.

**Travel and release in the original Sofia fights.** Count each first
travel leg once. Reactive cover runs fell from 87.9 to 86.9 a fight,
with 6.43–7.45% → 5.75–7.36% leading to a corner offer. Including halt
and voluntary moves gives 99.80 → 98.25, with 6.26–6.66% → 5.65–6.67%.
One Body-on arrival had no leg. Arrival holds fell 57.9 → 55.7, a change
of −2.2 [−9.23, +4.83]. Time runs until release, next trip or hold,
death or recording end. Duty includes resuming an order.

| Body on | Median / mean s | Duty | Cap | Replaced | Threat lost | Died | Other | Still open |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Stay | 12.0 / 14.4 | 37 | 17 | 9 | 6 | 8 | 14 | 5 |
| Arrival | 9.3 / 12.7 | 227 | 94 | 265 | 190 | 23 | 233 | 82 |

**Undecided.** At the off rate, 44 fewer arrivals would cost only six
rounds. Fewer offered arrivals sat in both samples (56–60% → 41–49%,
then 51% → 41%). The probe's Stays made up 29 of 30 missing arrival
rounds. Its total change was −0.10 [−4.33, +4.13] a fight. Pooling all
30 pairs for context gives −2.40 [−4.77, −0.03]. Both intervals cross
−2. There is little direct evidence that Stay displaced a firing corner.
Next, randomise only Stay admission across fresh Sofia pairs, keeping
both other permissions fixed. Mark the first eligible man in each fight
before the decision. Compare his next ten seconds and total corner rounds
per fight. At this spread 160 pairs would give about ±1 round precision.

## The coordinator's gate and decision, 26 December 2026

- **Read:** the whole diff of the mod. The extraction of `bcombat_fnc_cover_take_order` and `bcombat_fnc_cover_start_hold` is a commit of its own (`183dbf17`), the behaviour another (`81ef52c7`).
- **Suite, once, on the branch merged with `master`:** 139 of 140 with a Headless Client, no script error, `test_hc_locality` passed. `test_cover_run_interrupted` failed once there ("first, wound") and passed alone. Seen once, written down, not chased. The builder's own pass had `test_screened_stop` and `test_c3_hop_extensions` fail once each and pass alone.
- **The comparison is not harm.** The record's line of "any higher mean" is crossed by chance in half of all scenes. Dead a fight changed by −1.95 (−3.35 to −0.55), +0.70 (−0.75 to +2.15) and +0.70 (−1.33 to +2.73). No scene shows more dead beyond its interval.
- **Open, and to be watched in the next measure in the towns:** on Altis fewer offered corners were sat down at with the switch on, and rounds from corners fell by 2.40 a fight over 30 pairs (−4.77 to −0.03). The soldiers who stayed are not the ones who lost the rounds (65 of 71 came from men who never took a stay), so the hold where he stands is not shown to take corners away, and what else does is not known.
- **Merged behind `bcombat_dev_body`** under the maintainer's standing word for finished work behind a dev switch. With the switch off nothing changes. Not played.

### Played by the maintainer, 26 December 2026

`master` at `8556bae2` with Dev: Body on, in a town on Altis, his own squad included: it feels good overall, no order of his was ignored, and he noticed no soldier left behind or held where there was no cover. Corners are used a little more than in v1.30 by his impression, not much.
