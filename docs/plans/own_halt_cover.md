# A halt of his own

[Participation from cover](../decision_roadmap.md#participation-from-cover) · Contributor build · 26 December 2026 · Base `e6be8ec7` · `own_halt_cover`

## Decision and scope

In the [town count](../research/town_corners.md#voluntary-cover-before-incoming-fire) a soldier already still in the open often failed the common target date before Halt got a turn. A wider leash helped the searches that got that far. It did little for the row as a whole. Test two independent changes under Dev: Cover, off by default. Keep the ordinary leash, prices, travel limits, search delay and cover hand-back. Dev: Body stays off for the comparison.

## Before the change

- The maintenance sweep invokes `initiative_try` for AI-led soldiers. Its `initiative_target` refuses an undated or stale contact before the call of `halt_try`. The latter checks the date again. A change inside the search alone would miss the population of interest.
- A squad sight may date a place the man knows. Use `squad_view_age` on the same enemy. Keep the man's own estimate and its error. Grant no personal sighting and no permission to shoot. Only Halt can use the additional evidence.
- A group halt has two outputs. The settled flag admits the ordinary move. The epoch guards the hold. `cover_exit_reason` compares the epoch alone. A waypoint edit or a break after the leader has settled changes it. A leader who keeps walking can leave the epoch unchanged, but the same hold already has a second way back. After the quiet minimum a growing gap to its anchor (5 m when quiet, otherwise 10 m) calls for return, with the existing check for covering fire. Test this case with an unchanged epoch. Do not create a second release clock.

## Proposed change

Keep the comparison synchronous. For an otherwise refused target only, put Halt against continuing, recovering and any formation advance. Never lend the new date to other actions. For a fresh target let the ordinary comparison include a personal halt. Use the option's existing commit callback to recheck a personal halt where the normal dispatcher requires a settled group. Issue through the same task registry, priority and movement claim. No change to native attack handling, Contact Cover or positioning.

Sample a free soldier's stillness on successive maintenance passes. Require five seconds, no task, no private move or mission stop, a compatible waypoint and the usual order and leash checks. Recheck permissions at dispatch. Keep observation local and forget it on locality loss. Preserve the ordinary squad halt path.

## Test specified before the fights

Four arms on one working-tree build, four 150 s fights per town in Sofia, Neochori and Kavala. Match slots 1, 3, 4 and 6 to the switch-off arm. Slots 1 and 4 have west attacking. The others have east attacking. Twelve paired differences per contrast. Use two-sided 95% paired Student intervals (mean difference ± 2.201 times its standard error). Each fight has equal weight for these intervals. The scene and sides match, the random streams do not. Also report pooled contact time shares. Keep all completed slots.

Use the proposed harm sizes. The earlier within-site spread makes these changes hard to exclude with twelve pairs, but gives no reason to tolerate a larger cost. Judge each enabled arm against off. Harm is established on a measure if the whole interval is beyond its limit. An interval crossing the limit leaves that harm unresolved. An interval wholly on the safe side excludes that size for this comparison. No joint confidence or claim about other maps.

| Attacker progress | Sustained stop share | Deaths on both sides |
| --- | --- | --- |
| 10 m less | 5 percentage points more | 1.5 more per fight |

Check the date and origin separately, the five-second wait, the new and established order vetoes, a real arrival and a return as the leader goes on. Run ten copies of the live case once, then the full suite once on the final code. Preserve the earlier town readers and confirm the new runs actually load the working build.

## Implementation

### The squad's date

`bcombat_halt_squad_date` and `bcombat_halt_own` are script switches in `halt.sqf`. Both default to true behind `bcombat_dev_cover`. `bcombat_halt_own_seconds` is 5. The existing setting alone controls the line.

For a free AI-led soldier, `halt_sweep` uses `initiative_target` at the maintenance call. If it accepts the focus, the original comparison runs in full. If it returns an empty target with a knowledge sample, take the same focus (engine attack target if live and hostile, otherwise the supplied nearest enemy). An ignored, unknown, captive or unplaceable enemy supplies no new move. On an absent or expired date `halt_knowledge` reads `squad_view_age`. This is the view test used by `corner_dated`. A living local member of this group, neither captive nor incapacitated, needs a personal sight time inside 30 seconds and a view to his estimate or a valid sight stamp. The returned age must be inside the same 30 s memory. No fallback to a heard report.

Change only the age of the defensive knowledge array the search just built. Keep the **soldier's own** targetKnowledge place and error, including the ordinary terrain-height correction by `anchor_from_knowledge`. No copy of the witness's point and no refresh of personal sight. The member's existing personal date always wins when valid. The direct opt-in player-group Halt can also use the date, with its old order rules. A player's squad cannot use the personal halt.

At a newly dated contact only shelter competes against the existing Continue, Recover and, on a formation MOVE, Advance. Keep their order and scores from `initiative_try`. Share `voluntary_shelter`, including the discount for no personal sight, `utility_best` and `voluntary_commit`. Do not lend the date to Contact Cover, voluntary positioning, a shot, a peek or a chase. The eligibility checks and slot leash precede the bounded search and every search still costs the usual 12 s.

### A halt of his own

`halt_watch` starts only in the AI-led COMBAT sweep on a free soldier with an enemy or attack focus. `own_halt_free` requires ordinary movement permissions, a living AI leader, no separate order, no speed owner and a MOVE waypoint or no waypoint. The watch starts with his place, group, leader, waypoint and maintenance pass. A skipped sweep, changed duty or drift of half a metre restarts it. Between sweeps a CBA condition invalidates the observation on movement at 0.5 m/s, a task, STOP, leaving COMBAT or losing the unit. It can clear only its own array by identity. It issues nothing. `owner_clear` discards the local observation at handover. The next eligible sweep after five seconds can consider cover. The usual three-second cadence means this often takes at least six seconds.

A normal squad halt takes precedence. Only a personal halt uses the commit callback supported by the common comparison. After the shared task and order check it rechecks personal eligibility, group epoch and destination permission. Use the original 8 m member / 6 m leader leash, 3–10 m trip and normal ATTACK treatment. The attacker's slot is where Arma has him, as in the existing `leash_area`. A mission halt area does not qualify for this extension.

There is **no personal hold timer or new order**. Store the current nonnegative group epoch even when the settled flag is false. The task, its movement claim, the original anchor and the hold's quiet time, cap, threat, order and gap exits are unchanged. A role change or movement between acceptance and arrival still goes through ordinary cover launch, interruption and return. The gap is measured from arrival. This cannot guarantee a particular maximum lag in metres during the trip. An order replacing the owned STOP still releases it through the group's command handler. See [command ownership](../command_ownership.md).

### Measuring it

The [runner](../research/probes/town_corners/run.py) adds `--halt-panel` to the existing 24 against 24 Altis scene. It snapshots the working PBO, schedules the four arms together by town and slot, and reads back both switches, both script flags and the wait at each end. In off both script flags stay true. The observer's copies of the weapon, corner and geometry helpers are unchanged from the earlier count. Their source functions are unchanged at the base. The body switch stays off. No contact setting or radius override.

The [reader](../research/probes/town_corners/own.py) rejects mismatched sites, missing slots, mixed PBOs or a switch mismatch. A first failure is a one-second observation in the same still-open row as the [earlier study](../research/probes/town_corners/README.md#real-attempts-and-journeys). Classify dates before the Halt-specific checks so the columns compare to the earlier funnel. The probe asks the live read-only date and personal readiness predicates, with the fixture's negative detail distance, and projects geometry privately. These are possible choices at a tick. Observe real work separately through the charged clock, the comparison, the personal-commit trace and action OPEN, LEG and CLOSE. A physical start requires half a metre nearer after an admitted leg. A corner offer is a won offer in the action record, a seat is an arrived seating action. Positions taken from a free halt use Halt's trigger too. Separate them by the requested intent.

```sh
D=docs/research/probes/town_corners
O=.hemttout/own-halt/towns
python3 "$D/run.py" fight --halt-panel --slots 1 --out "$O"
python3 "$D/run.py" fight --halt-panel --slots 3 4 6 --out "$O"
python3 "$D/own.py" "$O"
```

## VR evidence

Extend the two existing registered Halt fixtures on their own ground. No test registry or shard changes.

- `test_halt_cover_guards` includes `halt_own.sqf`. Supply an undated target sample at the input to the maintenance comparison and a controlled sight time for the leader. The actual squad, view, anchor and geometry checks run. Verify the point passed to the solver with an offset estimate, stale and still-valid personal dates, another enemy, a captive witness and both switches. The search reaches a comparison and can lose. Check a mission STOP, a personal Move, the player-led veto (substitute the player predicate on this server), HOLD, GUARD and SENTRY. Observe an actual five seconds of stillness. For the separate comparison on the formation slot seed an elapsed observation. A prone-only order leaves a blind position against recovery.
- `test_halt_cover_leader` includes `halt_return.sqf`. A live follower with a standing shot permitted and no credited shot here takes the bag fence, reaches a hold and receives the ordinary follow order as his anchor moves away. Seed the elapsed five seconds at his slot. Keep the squad below settlement with a long settle delay. Change the pinned leader's position by 20 m so the gap grows without an epoch change. This tests the return order. It does not show how far a marching squad can get in front of him. The original leader case still exercises the waypoint change.
- Development logs under `.hemttout/own-halt` include `pilot.rpt`, `geometry.rpt`, `travel.rpt`, `watch.rpt` and `identity.rpt`. Early fixtures conflated an off-slot wait with travel and let the simulated witness inherit the caller's target name. Separate those cases and bind the witness to one enemy. The first combined guards fixture passed 5/10 (`ten.rpt`). In a failed case rerun alone (`diagnose.rpt`) the spot was eligible for shelter but had no eligible firing stance. Continue scored 5.99 against 1.09. Requiring a move regardless would change the decision being tested. Keep the losing case in guards. Give the live trip a separate fixture and a permitted standing pose. Both passed together (`stances.rpt`), then the new live return case passed 10/10 (`return-ten.rpt`). No further repeats.

## Town results

### Contact clock

All arms have twelve fights. Pooled shares in percent. Moving, still open, still close and hold partition the time. Offered is waiting for a seat, seated is waiting for a turn and turning includes turns with fire.

| Arm | Seconds | Moving | Open | Close | Hold | Offered | Seated | Turning | With fire |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| off | 57,250 | 34.79 | 46.88 | 8.08 | 10.25 | 0.45 | 0.19 | 0.37 | 0.18 |
| date | 57,446 | 33.97 | 46.35 | 8.24 | 11.44 | 0.53 | 0.35 | 0.34 | 0.12 |
| own | 56,847 | 33.16 | 47.91 | 7.31 | 11.61 | 0.67 | 0.31 | 0.26 | 0.13 |
| both | 60,129 | 34.48 | 45.88 | 7.76 | 11.89 | 0.70 | 0.23 | 0.27 | 0.12 |

### From search to action

Totals across the twelve fights. The first two counts concern actual charged Halt searches after a still-open tick. The remaining columns include all states. The last four cover every trigger in the fight.

| Arm | Tries | Issued | Halt requests | Starts | Arrived | Halt contact s | Offers | Seats | Turns | Fired |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| off | 337 | 126 | 142 | 103 | 70 | 826 | 48 | 30 | 42 | 19 |
| date | 477 | 186 | 211 | 162 | 112 | 1683 | 43 | 26 | 33 | 12 |
| own | 422 | 141 | 167 | 125 | 92 | 1293 | 53 | 27 | 26 | 13 |
| both | 590 | 218 | 248 | 181 | 131 | 1311 | 60 | 31 | 35 | 13 |

The actual route into each Halt request. Ordinary had a valid date and a squad halt. Date needed a squad sight alone. Own needed a personal halt alone. Both needed both changes. Read the source of the level 30 decision and the personal commit message on the same soldier and mission timestamp. Match OPEN to within 10 ms. Count corner time on the resulting hold only, including unseated, seated and turning seconds.

| Arm | Route | Requests | Starts | Arrived | Hold s | Corner s | Turn s |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| off | ordinary | 142 | 103 | 70 | 826 | 1 | 0 |
| date | ordinary | 144 | 110 | 78 | 1099 | 107 | 60 |
| date | date | 67 | 52 | 34 | 584 | 2 | 0 |
| own | ordinary | 133 | 103 | 74 | 1023 | 12 | 0 |
| own | own | 34 | 22 | 18 | 270 | 0 | 0 |
| both | ordinary | 122 | 84 | 61 | 462 | 21 | 0 |
| both | date | 70 | 56 | 40 | 406 | 0 | 0 |
| both | own | 38 | 28 | 21 | 332 | 0 | 0 |
| both | both | 18 | 13 | 9 | 111 | 0 | 0 |

### First failed check

Percent of all still-open seconds in that arm. A surviving candidate still has to beat the other choices. A missing date can fail before we learn whether the soldier has stopped. The same row can therefore grow when an earlier requirement is eased.

| Check | off | date | own | both |
| --- | ---: | ---: | ---: | ---: |
| Still-open seconds | 26,839 | 26,626 | 27,238 | 27,585 |
| undated | 28.88 | 18.52 | 28.38 | 17.51 |
| task | 19.52 | 20.36 | 19.54 | 21.34 |
| not halted | 17.03 | 20.75 | 11.78 | 14.79 |
| older than memory | 11.01 | 10.48 | 12.88 | 11.84 |
| cooldown | 4.96 | 7.55 | 6.63 | 8.60 |
| no anchor | 4.88 | 5.49 | 6.11 | 7.35 |
| private MOVE | 5.04 | 5.81 | 4.72 | 5.93 |
| outside slot | 1.27 | 1.31 | 2.72 | 3.64 |
| suppressed | 1.60 | 1.42 | 1.80 | 1.84 |
| no target | 1.35 | 2.76 | 0.96 | 0.80 |
| candidate | 1.03 | 1.40 | 1.44 | 1.85 |
| move held | 1.14 | 1.52 | 1.12 | 1.93 |
| recent fire in | 0.74 | 0.69 | 0.47 | 0.62 |
| command | 0.64 | 0.53 | 0.18 | 0.39 |
| under minimum | 0.27 | 0.44 | 0.36 | 0.51 |
| sheltered | 0.19 | 0.39 | 0.30 | 0.56 |
| no spot | 0.27 | 0.41 | 0.37 | 0.37 |
| owner | 0.05 | 0.13 | 0.07 | 0.06 |
| enemy close | 0.10 | 0 | 0.11 | 0.01 |
| behaviour | 0.02 | 0.02 | 0.03 | &lt;0.01 |
| over maximum | &lt;0.01 | &lt;0.01 | 0.03 | 0.03 |
| unknown | 0 | 0.01 | 0.01 | 0.03 |
| vertical motion | 0 | 0 | 0 | &lt;0.01 |

### Fight figures and paired changes

Fight means and 95% intervals. Attackers alive out of 24. Deaths out of 48. Progress and sustained stops are the benchmark measures for the attackers. Stops count from four seconds into a stop below 0.3 m/s.

| Arm | Alive | Dead | Gain m | Stops % |
| --- | ---: | ---: | ---: | ---: |
| off | 19.67 [18.72, 20.62] | 10.00 [8.20, 11.80] | 44.66 [37.09, 52.22] | 31.50 [27.22, 35.78] |
| date | 20.17 [18.37, 21.96] | 9.83 [7.37, 12.30] | 48.83 [39.98, 57.67] | 31.17 [29.07, 33.26] |
| own | 20.83 [19.83, 21.84] | 9.17 [6.85, 11.48] | 49.98 [40.78, 59.17] | 32.17 [29.45, 34.89] |
| both | 20.42 [19.10, 21.73] | 9.67 [6.97, 12.37] | 46.41 [41.00, 51.81] | 31.33 [28.16, 34.51] |

Paired change from off. Percentage changes in the tables below are in points. Each matched fight has equal weight.

| Arm | Alive | Dead | Gain m | Stops |
| --- | ---: | ---: | ---: | ---: |
| date | 0.50 [-1.31, 2.31] | -0.17 [-2.68, 2.34] | 4.17 [-6.09, 14.42] | -0.33 [-5.13, 4.46] |
| own | 1.17 [-0.10, 2.43] | -0.83 [-3.00, 1.33] | 5.32 [-8.46, 19.09] | 0.67 [-2.83, 4.16] |
| both | 0.75 [-1.01, 2.51] | -0.33 [-2.73, 2.06] | 1.75 [-7.04, 10.54] | -0.17 [-4.31, 3.98] |

| Arm | Open | Hold | Halt starts | Halt arrivals | Turns |
| --- | ---: | ---: | ---: | ---: | ---: |
| date | -0.91 [-3.94, 2.11] | 1.11 [-1.42, 3.64] | 4.92 [0.96, 8.87] | 3.50 [0.06, 6.94] | -0.75 [-3.32, 1.82] |
| own | 0.73 [-1.47, 2.93] | 1.49 [-0.73, 3.70] | 1.83 [-2.44, 6.11] | 1.83 [-1.69, 5.35] | -1.33 [-3.42, 0.75] |
| both | -1.45 [-4.68, 1.77] | 1.71 [-1.22, 4.64] | 6.50 [1.13, 11.87] | 5.08 [0.61, 9.56] | -0.58 [-2.29, 1.12] |

Still-open and hold time by site, in percent of contact. Four fights per cell.

| Town | off | date | own | both |
| --- | ---: | ---: | ---: | ---: |
| Sofia | 41.94 / 11.34 | 42.52 / 14.77 | 43.39 / 14.55 | 41.20 / 16.34 |
| Neochori | 48.03 / 12.12 | 50.30 / 10.81 | 51.43 / 10.35 | 49.07 / 11.37 |
| Kavala | 52.24 / 6.32 | 46.70 / 8.01 | 49.56 / 9.10 | 47.98 / 6.99 |

### What the extra holds delivered

**The date supplied most of the evidence for doing more.** Date alone gave 3.50 more Halt arrivals per fight [0.06, 6.94] and 71.4 more contact seconds on Halt holds [10.2, 132.7]. Personal halt alone gave 1.83 more arrivals [−1.69, 5.35] and 38.9 more seconds [−0.6, 78.4]. Both together had the most arrivals, 5.08 more [0.61, 9.56], but just 40.4 more seconds [−23.6, 104.5]. The additional arrival contrast for both against date alone was 1.58 [−3.62, 6.78]. These intervals do not separate the two changes cleanly.

The squad date reduced the first refusal for no date from 28.88% to 18.52% alone and 17.51% with both. Little changed for an expired date. More soldiers could then reach the group halt check. Personal halt alone reduced its share from 17.03% to 11.78%. The next failures included distance from the slot (1.27% off, 3.64% both) and the search cooldown (4.96% off, 8.60% both). The real search rate after a still-open tick went from 0.75 attempts a soldier-minute to 1.08 with the date, 0.93 with personal halt and 1.28 with both.

Across the enabled arms, 155 requests used a squad date and 90 used a personal halt. Eighteen used both. Of the **227 distinct requests**, 171 started and 122 arrived. Their holds contributed **1,703 contact seconds, two sampled seconds with a corner offered and no sampled turn time**. The chief losses on those holds were “no line, no end” (686), away from the held spot (338), squad stopped (214), no edge (136) and an end with the place screened (104). “No end” has the [same limits as the original reconstruction](../research/town_corners.md#table-1-contact-soldier-seconds). A brief turn can fall between samples. The ordinary Halt holds in the date arm account for all 60 sampled Halt turn seconds in that arm. The paired intervals for total turns span zero in all three comparisons. The data support more trips to cover. They do not establish a reduction in still-open time or more fighting from corners.

### Does he return?

Of 48 personal-halt arrivals including those also using a report, 17 have a recorded release for the squad moving (9), the leader moving off (3) or covering fire for the return (5). In 16 of those the benchmark shows the soldier alive from just before release through ten seconds later. Fifteen moved at least 2 m within that window. This measures displacement. It cannot establish arrival at the right formation slot. Six releases were for losing the threat and one for resuming duty. Ten records run into another request or different policy and seven have no subsequent release or request recorded. Do not count these as proven returns.

The other **seven** reached the 80 m cohesion exit. In the closest benchmark sample to each request (within one second), all seven were under an engine ATTACK. Four were already more than 80 m from the squad leader. The group leader can differ from the movement anchor. The normal ATTACK leash centres on the soldier, so a legitimate search can buy a trip with little hold time. The existing return caught these cases. We did not change the attack order. Check the lag on a moving squad in play before relying on the setting.

### Harm and limits

No enabled arm established harm at the specified sizes. Each paired interval excludes a loss of 10 m and a rise of 5 points in sustained stops. Only personal halt alone excludes 1.5 extra deaths. For the date alone and both, the upper ends are 2.34 and 2.06 extra deaths. That cost remains unresolved. The data give no safety guarantee. Even off, two fights of the same town and direction differed by up to 29.3 m, eight stop points and five deaths.

The 48 dedicated-server fights passed, without exclusions. Runs `town-83008e42` and `town-39090a2b` under `.hemttout/own-halt/towns` used PBO SHA-256 `c3d0e532809161a027e199638ff7001311aa56850e01d952555e39c3eb1e9ff0`. Recounted 231,672 contact seconds including 108,288 still open. Achieved 51.7–59.6 frames/s and rounded mission/wall ratio 1.00. The observer peaked at 40 ms in one frame. A sample can land on the other side of a comparison or a change of orders. Soldiers share a fight. The independent unit for the intervals is the pair of fights.

Six missing owner request events used the comparison and charged clock check documented in the [probe](../research/probes/town_corners/README.md#real-attempts-and-journeys). One off-arm soldier's final work-clock sample identified him by an object description after death. The reader matches an earlier unique group label by roster number. No missed owner event was filled from position alone.

**Next check.** Start with the date alone in play, watch returns under attack and check the cover selected at the end of each trip. Test whether choosing a screened spot within reach of an edge can convert those new holds into turns without buying more exposed travel. Keep Dev: Cover off by default. Neither a human playtest nor a release decision is claimed.

## Verification and handoff

- `hemtt check` and `hemtt build --no-bin` passed. HEMTT fell back to its bundled wiki. Harness self-test passed all five steps.
- `python3 tools/run_tests.py --hc -j auto` with a saved log, run `2c93278f`, passed all 140 tests on 12 shards including `test_hc_locality` and both Halt fixtures. Zero failed, skipped or reported script diagnostics. No suite rerun. See `.hemttout/own-halt/suite.rpt`. The harness recognises the usual pre-mission `a3_characters_f` startup message.
- 31 town-reader tests and 13 action-reader tests passed. The earlier four-arm settings count reproduced byte for byte. The final build and all 48 fight headers have the same addon digest. The paired town panel is the behaviour comparison here. No extra stock benchmark fights.
- Mechanical work is confined to the town runner, observations, readers and their tests. The behavioural change is in `halt.sqf`, `maintenance.sqf`, `predicates.sqf` and the locality cleanup in `owner.sqf`. The two VR includes and their call sites test that change. [Ownership note](../command_ownership.md#3-claims-that-outlive-their-task).
- Outside this change, the opening of the decision roadmap says there is no registered dev feature. Both switches are present in `config.sqf` and the release guard recognised both. The earlier owner event loss in `BTF_runObservedFight` also recurred. Neither is repaired here.

## The coordinator's review, gate and decision, 26 December 2026

**Read:** the changes to `halt.sqf`, `maintenance.sqf`, `predicates.sqf` and `owner.sqf`, and this record. The squad's date changes only the age of the soldier's own estimate, for Halt alone; his place for the enemy and its error stay his. A halt of his own goes through the same search, travel limits, task, claim and release as Halt Cover, and `bcombat_fnc_own_halt_free` keeps it from a player's squad, a private move, a mission's stop or forced speed and any waypoint other than none or MOVE. With `bcombat_dev_cover` off neither path is entered.

**Two things noted, not repaired.** `bcombat_fnc_halt_watch` keeps one CBA condition a frame for every soldier it watches, for as long as he stands; it is cheap, but it is a per-soldier waiter and should become part of the maintenance pass if the feature stays. The report branch of `bcombat_fnc_halt_try` writes out the alternatives of `initiative_try` a second time, and the two can drift.

**Gate.** `master` was merged into the branch after the watching corner and the kneel repair. The whole suite with a Headless Client, once, on that tip: 142 of 142, `test_hc_locality` passed, no script error. Build check clean.

**Reading of the town figures.** The build does what it was asked: about five more Halt arrivals a fight, and the share of contact time in a hold from 10.3% to 11.9%. It does not move the large figure: time still and in the open is 46.9% without it and 45.9% with both parts. No harm of the stated sizes is established, and a cost of up to two deaths a fight is not excluded for the date. **The more useful finding is what the new holds are worth: 1,703 seconds of hold with almost no corner offered,** because the place Halt Cover picks has no end to fight from, or no line past it. Dev: Body was off in these fights, so neither the lane nor the lifted "squad stopped" bar had a part.

**Decision.** Merged into `master` behind `Dev: Cover`, off, under the standing word for dev merges. It is a first step and is not asked of the maintainer to play alone. Next in this stream, in this order: the same panel with both dev switches on, which is how it would be played; then the choice of a place that has an end to fight from within reach, which is what these holds lack.

## Cover for as long as the squad is in combat: design, 26 December 2026

**Seen in play by the maintainer** (Dev: Body on, open country near Neochori, two screenshots with the overlay): a squad that has been in combat at one place for more than five minutes lies behind a low stone wall. Three men are within a metre or two of it, along its first third, all prone. Their labels read COMBAT, YELLOW, no command, task idle, suppression 0. One has an attack target of Arma's at 74 m and lies still. His words: "these soldiers are just idle!", and "if they were in the open, they could be prone to be smaller targets. but if they have cover, they probably should use it so they can have more visibility?"

**Why they are idle and prone, from the code at `77ab2191`.** Every way to cover asks for a threat that is fresh, a quiet spell outlasts all of them while Arma keeps the squad in COMBAT for minutes, and a man with no hold has no posture of the mod's:

- A hold taken under fire ends as "threat lost" once he has neither seen an enemy nor been endangered by one for 10 s, a halt hold after 60 s (`bcombat_cover_threat_lost_age`, `bcombat_halt_threat_memory` in `bcombat_fnc_cover_exit_reason`), unless a squad mate has contact.
- Halt Cover sends him to cover again only against an enemy he saw or was endangered by in the last 30 s (`bcombat_halt_threat_fresh`), or with Dev: Cover one his squad saw in the last 30 s. A halt hold ends at 300 s in any case (`bcombat_halt_hold_max`).
- **A soldier who has hard cover within 3 m between him and the enemy's place counts as in cover, and the search returns nothing for him** (`bcombat_fnc_unit_in_cover`). That is right as far as it goes: he need not move. But it also means **no hold begins**, and with no hold nothing of the mod's applies to him: no posture, no look on a report, no corner, no look on memory. He is Arma's, and Arma lays an idle soldier in COMBAT down.
- **In a hold he would lie there too.** The rule for a man who stays is the highest posture his cover hides (`bcombat_fnc_stance_set`), and behind a wall lower than a kneeling man that is prone. It was made for a man under fire. An earlier count had holders prone with no line 59% of the time ([posture in low cover](../workpad/workplan.md), not built).
- A member takes cover within 8 m of his formation slot and walks at most 10 m (`bcombat_halt_radius`, `bcombat_halt_max_travel`), so a squad whose slots lie together uses one stretch of a long wall.

**The change, behind `bcombat_dev_cover`, one script variable (`bcombat_halt_combat`):** while the squad is halted and his behaviour is COMBAT, a soldier's place is at cover, and when nobody is shooting at him he uses it to see.

1. **Admission.** Halt Cover no longer asks for a fresh date. It asks that he can place an enemy at all: his own knowledge at any age Arma keeps it, else his squad's. The direction is what matters. The other rules of admission stay: the squad halted (or a halt of his own), not player-led unless the setting allows, no task, not moving, not under fire, orders and the leash.
2. **A hold where he is.** If he already has cover within reach, a halt hold begins where he stands, as [the hold where he stands](hold_where_he_stands.md) does for a man under fire. From then on he is a holder like any other.
3. **The hold lasts.** A halt hold does not end as "threat lost" while he is in COMBAT and the squad's halt stands; "combat over" and "squad moving" end it as now. At its cap it is renewed where he is if he would be admitted again, and he does not walk out to his slot and back.
4. **Posture when it is quiet.** A holder who has had no round near him for a while (first value 10 s) and is not suppressed takes the **lowest posture from which he sees over his cover** toward the place he holds against: behind a low wall he kneels, where today he lies. A round near him puts him back to the highest posture his cover hides, by the rule that exists. A stance set by a mission stands. He does not rise where the cover hides a standing man only (that is the corner's and the look's business), and not in the open.
5. **Along the wall, measured before it is changed.** In a scene like the one played (four men halted in COMBAT by one wall of 15 m, the enemy seen once and then hidden for two minutes): how far apart they end up and which rule decided it. If it is the slot, the radius and the travel for a halt in COMBAT with no fire grow to 15 m, as the maintainer allowed on 26 December ("up to even 20m?").

**What it must not do.** Hold a squad that has been ordered on (the halt's epoch and the leader's gap release him as now). Move or hold a soldier of a player's squad without the setting. Change anything under hold fire (he hides, as now, and does not rise to look). Send him against a place nobody in the squad ever had. Keep a man kneeling who is being shot at.

**Tests.** The scene above as a VR test: with the variable on, after two quiet minutes all four are in a hold at the wall, kneeling where a kneel sees over it, and still there at six minutes; a burst near one of them lays him down and he kneels again after the quiet time; when the leader gets a waypoint they leave within the usual time. With it off, the behaviour of today. In the towns: the panel's base against this, with the time still in the open and in a hold, hits taken in a hold per 100 s by posture, and the three harm lines.

**Why it comes before the look on memory.** [That design](look_on_memory.md) needs holds that last through a quiet spell, and a posture from which a look is cheap. Today neither exists.
