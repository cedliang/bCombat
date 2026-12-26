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

### Implementation and test plan

Starting at `9ef1cd84`. Use the same place and precision checks, relaxing
only the age for Halt. Never give the other options a younger sighting.
Compare shelter here like shelter a walk away. Use the existing immediate
arrival, with the halt epoch and without spending the reactive cooldown.
The cap is checked before the threat review in `task_rejoin`. Renew only
after all the usual exits have had their turn. Keep the same claim, gap
and minimum. A quiet idle hold has no running suppression clock. Its
ordinary review must therefore ask the existing stance resolver too.
Check the wall before deciding on the leash.

**Before the town fights.** One build, Body and Cover on throughout.
Change only `bcombat_halt_combat`. Pair slots 1, 3, 4 and 6 in Sofia,
Neochori and Kavala, 150 seconds each. Seek fewer contact seconds
still in the open, more in holds, more Halt hold seconds, more use
of the knee over low cover, more looks and turns from Halt holds.
Measure actual posture and hits during holds including quiet seconds.
Keep the contact definition and two-metre screen of the town count.

Use paired differences by fight with two-sided 95% Student intervals.
Harm means 10 m less attacker progress, five points more sustained
stops, 1.5 more dead on both sides together, or more than half again
as many hits per 100 Halt hold seconds. For the last compare pooled
rates, using the pair as the unit of uncertainty. Count any continuing
Halt hold more than five seconds after the squad moves on as a failure
to investigate. Distinguish a waypoint or halt break from a gap on
a personal halt. A limit inside the interval stays unresolved. The
short fights cannot establish what happens over minutes without fire.

Take the pooled rate difference twice, once against the ordinary
clock and once against 1.5 times that clock's rate. Use the standard
error from leaving out one pair at a time, with the same 11 degrees
of freedom. If any omission leaves no exposure, report that the
rate is unresolved. A handful of hits gives only a rough interval.

Read the live hold by identity about ten times a second. Time on
the knee means actual crouch. Count Hit events by actual stance.
For departure, watch a change of waypoint or epoch and the leader
breaking a halt, excluding his own cover work. Also time an anchor
gap growing by at least 5 m, including on personal halts. Count
continuous spells, join a break to its ensuing epoch change, and
inspect those over five seconds even under fire. A spell still open
at the end gives only a lower bound. Count the starts of ordinary
opening tasks and corner turns separately, and actual entries into
the corner's `look` state.

**Wall before the town measure.** Five adjoining bag fence sections,
about 15 m. Four soldiers at 0, 3, −3 and 6 m along it. A sight at
200 m, then a screen at the far end. In the first run the close
hit was 1.25 m for each man. The leader stood on his slot and the
others 2 m from theirs. Their radii were 6 and 8 m. All four were
already inside the three-metre rule. No reservation conflicted and
no trip was priced. At 36 s their span was 9 m. The slot did not pack
them together, so leave the radii and travel limit as they stand.

### What changed

`bcombat_halt_combat` defaults to true behind Dev: Cover. No new setting.
The old path stands with either off. Hold fire or a mission fire lock
keeps the old admissions and clocks. A player's squad still needs both
player cover permissions.

**The date.** Leave `initiative_target` and the clocks of fire, Contact
and voluntary positioning alone. A valid ordinary target still gets the
full comparison. On a rejection, `halt_sweep` can now use the existing
shelter-only comparison even without a squad date. Maintenance asks it
also when the soldier lacks a focus. In that case try the nearest enemy
known to a living, local, conscious, non-captive squad member, then
the soldier's target list. This fallback goes to Halt alone.

`halt_knowledge` keeps the actual date, error and place. First ask
whether the man's own reading, including what Arma reports to him
from his group, gives a usable estimate. Failing that, try the squad's
readings for the same enemy. No ignored or captive target. No personal
sighting is written. `halt_try` waives its 30 s cutoff and the age part
of the direct commit's “threat changed” check. The ordinary geometry
helper has a further 60 s limit. Only the defensive Halt calls may
waive that too. Missing places, excessive error and the distance limits
still refuse. For a report with no date, value the projected shot as
expired. Neither travel nor the cost of the search is discounted.

**Already there.** The solver's close-cover result gives a hard
shelter option with no trip or projected shot. The free AI comparison
can still prefer recovery, a working shot or another eligible action.
At issue, check the epoch and the group or personal halt, occupancy,
reservation, destination and order. The direct path for a player's
squad keeps its stricter order checks. Give `task_set` the snapshot,
the Halt trigger and epoch. Like Stay, it calls `cover_take_order`,
stops once with the move claim, and calls `cover_start_hold`. An
idle halted leader has himself to follow. Leave the reactive move
cooldown untouched. There is no second clock or travel script.

**The 74 m attacker.** An attack target alone does not say what his
order was. With no command he can take the hold. A stationary engine
ATTACK can still qualify the halt, centre the leash on him and admit
a real trip. The immediate stop still refuses an ATTACK over a hidden
order. There is no travel leg to uncover it. No pulse or attack
handling changed. The screenshot cannot tell which case applied.

**The cap.** Keep the threat while the halt stands. If the leader's
gap has already grown 5 m when the threat goes stale, keep the old
quiet release without waiting for covering fire. Orders, combat
ending, squad movement, the ordinary growing gap and hard exits still
apply. To renew at the cap, require a settled squad in the same epoch,
an undisturbed owned STOP at the hold, a free soldier and an in-bounds
place still screening him from a placeable threat. A leader cannot
renew on an unfinished march. A personal halt alone is insufficient
at the cap. Refresh the cap in the same array and the episode limits.
Keep the anchor gap, earliest release and positioning history. No
fresh corner or attack review.

**The knee.** The existing duck comes from the choice to stay on
incoming fire. Its short override wins in `stance_set`. A quiet
holder does not necessarily have a running suppression clock, and
`cover_rises` asks for a personal sight and a full firing line.
The wall needs only the local eye line at 0.38 and 1.05 m towards
the perceived point carried into the hold. Use the short hard rays
out to 3 m. No posture in open ground or a rise to standing. When
the prone eye is screened and the kneeling eye clears, require ten
seconds since the incoming window, zero suppression (including the
engine's), and fire permitted to kneel. Otherwise hide. A near round
runs the existing suppression resolver immediately.

An idle hold asks the same resolver on its ordinary review. It yields
to a task, corner, look or mission stance. Suppression owns all the
refreshes while active. Its end can pass the weak stance straight to
the idle review. Claim replacement and release give a matching request
back through the existing weak cleanup. Locality drops both fields
with the claim. See [command ownership](../command_ownership.md#3-claims-that-outlive-their-task).

### Wall checks

The [fixture](../../tools/test_harness/bcombat_test.VR/tests/halt_combat.sqf)
runs in `test_halt_cover_rules`. Shorten only the admission and loss
ages and the caps to one tenth (3, 6, 12 and 30 s). No speed-up.
Use a line formation, with engine attacks and unrelated initiative
off. Reveal once, put the far screen up, and move the enemy 6 m
behind it to force a visibility retest. The initial position and
stance locks are released in the frame of admission. Three men go
through the maintenance comparison, one through direct dispatch.
A separate sample checks a 90 s date and a missing personal place.
Substitute the player-led predicate to check the veto on this server.

In the focused pass the same four holds stood at 12.14 and 36.20 s,
all kneeling. All four had renewed. Their feet were 0.14 m from their
starting spots. Feed three close passes to the incoming handler. The
member went prone after 0.60 s and knelt again at 11.99 s, at level
zero. Isolate hold fire from threat expiry by allowing 120 s of memory
for this last check. A silent member and one ordered down were prone.
A MOVE waypoint released all four within 2.80 s. The leader walked
on and the mission's Down survived. This exercises the two cap
crossings. It cannot say whether Arma retains a particular place for
six real minutes.

The first fixture conflated hold fire with the short threat clock
and compared the engine's “Down” case-sensitively. The next left
the starting pose open to danger reactions. The final setup pins it
only until the decision. The initial failures are in `wall.rpt` and
`stance.rpt`, the pass in `gates.rpt`, under `.hemttout/combat`.

### Three towns

All 24 fights passed. Both flags and the variable were read at both
ends. All used addon digest
`5a8e055de88bd2516a90adc201bb9c999916266074dab144f2ab27c6c1d24d72`.
Server rates were 56.5 to 60.0 frames a second. No exclusions.
[Runner](../research/probes/town_corners/run.py),
[observer](../research/probes/town_corners/combat.sqf) and
[reader](../research/probes/town_corners/combat.py).

```sh
D=docs/research/probes/town_corners
O=.hemttout/combat/towns
python3 "$D/run.py" fight --combat-panel --slots 1 3 4 6 --out "$O"
python3 "$D/combat.py" "$O"
```

#### Where he spent the fight

Means per fight, paired change on less off with 95% intervals.
Shares are percentages and changes in shares are percentage points.
Contact means the squad saw someone in 30 s or a round passed this
man in 15 s. Still open is below 0.5 m/s outside a hold without a
confirmed two-metre screen. The first two rows concern all soldiers
in contact. The others concern Halt holds throughout the fight.

| Measure | Off | On | Change |
| --- | ---: | ---: | ---: |
| Contact still open % | 46.43 | 42.52 | −3.91 [−6.51, −1.32] |
| Contact in any hold % | 10.73 | 20.04 | +9.31 [6.29, 12.34] |
| Halt holds | 7.83 | 17.50 | +9.67 [6.75, 12.59] |
| Halt hold soldier-seconds | 132.25 | 479.52 | +347.26 [225.74, 468.78] |
| Prone seconds | 34.33 | 115.67 | +81.34 [46.53, 116.15] |
| Kneeling seconds | 71.68 | 246.58 | +174.90 [108.14, 241.66] |
| Standing seconds | 26.24 | 117.27 | +91.02 [48.75, 133.30] |
| Prone % | 24.42 | 24.82 | +0.40 [−9.41, 10.21] |
| Kneeling % | 55.81 | 51.94 | −3.87 [−12.17, 4.43] |
| Ordinary opening starts | 0.17 | 0.75 | +0.58 [−0.11, 1.27] |
| Corner turns | 1.08 | 2.75 | +1.67 [0.30, 3.03] |
| Lane looks reached | 0.92 | 1.33 | +0.42 [−0.90, 1.73] |

Pooling the 58,303 and 57,211 contact seconds gives 46.31% and
42.26% still open, 11.30% and 20.26% in holds. Of 94 and 210
observed Halt holds, 94 and 182 followed Halt trips. The other 28
with the change were one transfer and 27 holds where he stood.
For those 27 the same soldier won Halt at the time of the logged
stop without an arrival from a trip. The observer can miss holds
that end between samples. The action records show 113 and 201 Halt
trips ending in a hold, including very short stops.

**More holds and turns, less time still open.** A 150 s fight cannot
show what a squad does after several quiet minutes. There were more kneeling seconds, but
the share spent kneeling did not clearly rise. The 2 and 9 ordinary
openings are tasks started. Of 13 and 33 corner turns (against enemies
or to lanes), 11 and 16 reached a lane look. The extra turns are
clearer than either kind of extra look.

**A hold is an order.** It can outlast the soldier's stay at its spot.
The owner logged a departure during 8 of the 12 long delays below
and 24 of the 37 with the change. Subtracting the recorded stretches
after departure removes 352 and 1,553 soldier-seconds. This leaves
103.0 and 350.1 s per fight, a gain of 247.1 [152.6, 341.7].
An owner event can be missed. This check cannot certify exact time
physically screened.

#### Harm

| Measure | Off | On | Paired change | Reading |
| --- | ---: | ---: | ---: | --- |
| Attacker progress, m | 51.71 | 48.90 | −2.81 [−8.65, 3.04] | 10 m loss excluded |
| Sustained stops % | 30.92 | 30.92 | 0.00 [−3.51, 3.51] | Five points excluded |
| Attackers alive of 24 | 19.58 | 20.58 | +1.00 [−0.92, 2.92] | Uncertain |
| Dead of 48 | 10.75 | 10.00 | −0.75 [−3.36, 1.86] | 1.5 more unresolved |
| Halt hits per 100 s | 0.126 | 0.104 | −0.022 [−0.258, 0.215] | Half again unresolved |
| Holds with any delay over 5 s | 0.92 | 2.92 | +2.00 [0.62, 3.38] | More flagged holds |
| Spells over 5 s after a halt break or leader start | 0.25 | 0.58 | +0.33 [−0.40, 1.07] | Delays present, change unresolved |
| Spells over 5 s beginning with a growing gap | 0.75 | 2.50 | +1.75 [0.60, 2.90] | More flagged gaps |

Pooled hit counts and rates by the stance when hit. All Halt time
counts, including turns, travel under a buried STOP and quiet spells.

| Posture | Off seconds | Hits | Per 100 s | On seconds | Hits | Per 100 s |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Prone | 412 | 0 | 0 | 1,388 | 2 | 0.144 |
| Kneeling | 860 | 1 | 0.116 | 2,959 | 3 | 0.101 |
| Standing | 315 | 1 | 0.318 | 1,407 | 1 | 0.071 |
| All | 1,587 | 2 | 0.126 | 5,754 | 6 | 0.104 |

The rate on less 1.5 times the rate off was −0.085 [−0.407, 0.237].
Eight hits cannot settle this risk or compare the safety of postures.

**The five-second line was crossed.** There were 55 and 114 spells
under observation. Of these, 12 and 37 ran over five seconds in
11 and 35 distinct holds. One and six long spells were still open
at the end. Nine and 30 started with the anchor gap. This can grow
because the soldier left his place, even when the leader stood still.
In the owner records, a dead leader or no safe leader to follow
appeared during 11 and 30 of the long spells. In Neochori, slot 1,
soldier 37 had already left his spot when his gap grew at 54.24 s.
The claim lasted another 93.6 s until the cohesion limit.

Three and five began with a changed epoch. Zero and two began with
a live leader starting away. In Neochori, slot 6, soldier 23 stayed
in the corner task 5.83 s past the break, including 4.19 s after the
epoch change was observed. In Kavala, slot 6, soldier 6 stayed
6.02 s, including 0.56 s after the epoch change. Both followed
ordinary trips of 5 and 4 m. Both ended for squad movement. No
renewal was logged in these fights. A live task, the wait for cover,
and a leader who cannot yet take a follower back can span a review.
The build keeps those rules. The wider count is a real warning about
how often they apply. These fights do not establish that hand-back
on a given order has slowed. Check those returns in play.

### Verification on this branch

- Build check and unbinarized build passed. The first check noted a
  constant conditional in the renewal guard, since replaced by a
  selection. Self-test passed all five stages. The wall and enemy
  sites passed the ground check at 33 m radius against the 134
  tests with reported positions.
- Focused `test_halt_cover_rules` passed. It passed again in the
  suite, with a span of 9.03 m, prone after 0.90 s, kneeling again
  after 11.91 s and release after 1.40 s. The order returned and the
  leader moved. The other Halt and player-squad fixtures passed.
- The single full suite passed 140 of 142. Locality passed, no
  skips or script errors. In `test_cover_run_interrupted` the first
  wounded man lost the replacing move. In `test_attack_cover` the
  stalled ATTACK in K3 was admitted to a 5 m Halt trip and timed
  out under `moveTo` after 18 s. Each passed once alone with zero
  script errors. See `suite.rpt`, `test_cover_run_interrupted.rpt`
  and `test_attack_cover.rpt` under `.hemttout/combat`. Neither
  failure was pursued beyond that.
- The 38 existing town reader checks passed. Also checked the new
  reader with synthetic changes of stance, a hit, a gap followed by
  an epoch change, censoring and missing or duplicate records.
  All 24 town headers matched the suite build, each with 900 squad
  samples. No claim of a player-led playtest or six real minutes.
- Only the weak stance request and restore were factored out of
  existing suppression sites. No command was added. The new calls,
  eligibility, hold state and timing are behavioural. No change to
  the cover solver, corner search or attack control.

### The coordinator's review of cover in combat, 26 December 2026

**Merged to `master` behind `bcombat_dev_cover`** (`5d914aa4`), under the standing word for finished work behind a dev switch. Built in 38 minutes of a 90-minute budget.

**Read.** The whole mod diff. With the dev switch off every new branch is closed: the admission, the hold in place, the renewal and the posture each ask `bcombat_fnc_halt_combat_allowed` or the `haltPoint` field that only it sets, and the changed signatures default to the old behaviour (the hold-in-place path of Dev: Body passes −1 where the halt epoch now goes, as before; the adoption of a Contact hold now names the quiet window and threat it used to inherit). The mechanical part, the weak stance request and its restore as two functions, is a commit of its own. Knowledge: the place is the soldier's own estimate or a squad mate's (`targetKnowledge`, `findNearestEnemy`, `targets`), of any age for shelter only; fire, Contact and voluntary positioning keep their clocks. A squad on hold fire keeps the old rules altogether.

**Gate.** One suite pass by the builder after its last edit, on the code that `master` then had (no change under `addons/` or `tools/` since): 140 of 142, `test_hc_locality` passed, no script errors. `test_cover_run_interrupted` and `test_attack_cover` failed and each passed alone once; both run with the dev switch off, where this build changes nothing by the reading above, so they are written down as seen once and not pursued. `hemtt check` clean and the reader tests run by the coordinator on the merged tip.

**What it does, in the builder's figures.** In 24 town fights of 150 s, both dev switches on, only `bcombat_halt_combat` changed: contact time still in the open 46.4% to 42.5% (−3.9 points [−6.5, −1.3]), contact time in a hold 10.7% to 20.0% (+9.3 [6.3, 12.3]), Halt holds per fight 7.8 to 17.5, corner turns 1.1 to 2.8 (+1.7 [0.3, 3.0]). No harm line was crossed: ground gained −2.8 m [−8.7, 3.0], sustained stops unchanged, dead −0.75 [−3.4, 1.9]. Eight hits in all Halt time cannot rank the postures. At the wall in VR four soldiers hold where they stand, kneel, stay through two renewals, go prone 0.6 to 0.9 s after rounds pass, kneel again after 12 s and leave 1.4 to 2.8 s after a waypoint.

**The warning, sized.** Holds that last more than five seconds after the gap to the leader starts to grow rose from 0.9 to 2.9 a fight. There are also more than twice as many holds (94 and 210), so most of the rise is more holds under the same rule. In 30 of the 37 long spells the squad's leader was dead or there was no safe leader to follow, which is Arma's time without a leader ([study](../research/leaderless_squad.md)) and not a hold kept against an order. A living leader walked off twice and the follower came 5.8 and 6.0 s later, both from ordinary trips, neither renewed. So nothing shows a soldier held back from an order by the new rules; what it shows is that more soldiers are in a hold when the old delays apply. **To watch in play:** whether soldiers come along when the squad moves on.

**Not shown by any of this:** minutes of quiet. The fights are 150 s and the VR clocks are shortened; whether Arma keeps a placeable estimate of an enemy for five real minutes, which the renewal needs, is open. The scene the maintainer photographed is the test: a squad idle in COMBAT beside a wall.

**Left as it is:** the spread along the wall (the four stood within 1.25 m of it and the slot did not pack them, so the radii stay); the soldier lying still under an attack order at 74 m (an attack over a hidden order is still refused a first STOP, and the screenshot cannot say which case it was).

### At real length: the coordinator's reading of the count, 26 December 2026

[The count](../research/quiet_spell.md) (Codex's first session, 43 of 100 minutes, no mod code): 18 town fights with 300 real seconds without a round near the observed squad, cover in combat off and on, six pairs where the enemy comes back and three where the squad gets a waypoint.

**What holds up.**
- **Arma keeps the place.** For all 198 pairs of defender and enemy with an earlier confirmed sighting the estimate was accepted through all 300 s, the oldest sight 363 s old. The open question of the build is answered for that case. Estimates with no confirmed sighting behind them often vanish (27 of 61).
- **A hold begun where he stands is kept:** 1,300 of 1,365 such hold-seconds were at the spot (95%).
- **Renewal works:** nine renewals, all by leaders (their cap is 120 s; a follower's 300 s falls at the end of the lull).
- **The squad leaves when ordered:** 2.4 s in the median from the waypoint to movement in both arms, nobody held after 10 s.
- **The kneel is taken where it applies** (68 of 75 quiet halt seconds where only the kneel cleared the screen), and it applies seldom.

**What does not.**
- **A hold reached by a trip is mostly not where the soldier is.** Of 4,448 such hold-seconds 773 were at the spot (17%). Of all 4,938 hold-seconds away from the spot, 4,505 were under Arma's attack order: the squad's leader, in Arma, sends a follower at a remembered enemy, an ordinary hold pauses that once and then lets him go (`bcombat_fnc_cover_attack_check`), and he walks off. **The build then keeps the hold on record because the squad is stopped**, where the old rule would have ended it as "threat lost": 403 hold-seconds away from the spot with the variable off, 4,938 with it on. Four renewals were refused for "no free hold" by men in that state, and one claim outlived its cap by 90 s. So "40% of the lull in a hold" overstates it: **at a held spot, 1.6% of living soldier-seconds with the variable off and 12.1% with it on; after five minutes none of 44 and six of 43.**
- **Most idle time has no usable place.** Of 6,710 idle seconds in the open with the variable on, 1,365 had an accepted estimate; the rest had a last sight or the first contact only. The admission asks for a place Arma still gives with a small enough error; the soldier's own memory of where he last saw an enemy (`lib/memory.sqf`) is not asked.
- **More men were hit when the enemy came back** with the variable on: 23 hit events against 7 in the first 30 s, seven men against five, six dead against one; three of the 23 while in a hold. The returning side was stronger in the on fights (15 against 9 in Sofia) and both sides ran the variable, so nothing is attributed. It is a warning to carry into the next measure.

**Two things follow, and both wait for the maintainer's word on the first.**
1. **Whether a holder in a quiet spell stays at his cover against Arma's attack order.** The corner routine already answers that order for a seated soldier (work plan, decision 5: the hold may break the attack "for a soldier seated by a routine, and for no longer than the hold's own rules keep him"). The count says that without the same for a quiet halt hold the build keeps few soldiers at cover. Proposed: while nobody in his squad has an enemy in view, a holder at his spot breaks the attack order as the corner does and stays; once an enemy is in view the ordinary rule applies, and closing with the enemy in RED stays a decision of the mod's own.
2. **Repair inside the build, whatever is decided on 1:** a hold whose soldier has left the spot ends at once, so that the record and the man agree and he can be admitted again where he stops.

A third, smaller: admission by the remembered place where Arma's estimate has gone.

## Staying at cover through a quiet spell, 27 December 2026

### Decision and test before the fights

At `a4e8fa33` one cover watcher looks for an ATTACK and retires when
its first opportunity ends. The ordinary pause borrows speed. The
seated corner already has a different answer, a pulse of the soldier's
combat mode. For a Halt hold with combat cover and `bcombat_halt_keep`
on, let the same watcher use the corner's pulse in quiet. Require the
same squad, halt, waypoint and owner, a free body at the hold, an
unexpired interval and no view in the squad for ten seconds. The
seated corner keeps priority. Give way without a movement command
when a different order surfaces. A sight returns the watcher to the
ordinary rule, with at most one ordinary pause.

With combat cover on in either arm, retire a departed hold on the
first observation. There is a constraint on release. Following a stopped
leader can strand a soldier, and following under ATTACK can wipe out
a mission's buried Move ([hand-back](../command_ownership.md), sections
4.8 and 4.9). Leave only the obligation to clear our STOP if a safe
hand-back is not yet possible. Never renew a lost position. Check real
ATTACK, a buried Move, squad sight, hold fire, player leadership,
departure and a waypoint in VR.

One addon, both dev switches and combat cover on. Compare keep off and
on in the [lull](../research/quiet_spell.md), six return pairs and
three MOVE pairs. Intended are more living seconds at a held spot
(12.1% in the count), more survivors there at five minutes (six of
43), fewer hold-seconds away (4,938) and few pulses per holder-minute.
Count the quiet watcher's pulses only. Compare matched towns and
slots and keep failed contact in the tables.

Harm is over one second more in median MOVE to movement, anyone still
held at ten seconds, over half as many again Hit events or deaths
of defenders in the first 30 seconds after return, over two seconds
added from a possible eye line to the squad's first sight, or over
20 pulses per holder-minute. Also count the first 30 seconds from
the line for comparison with the earlier warning. Show strength,
posture and hold at impact. Use paired resampling of fights within
each scene type for uncertainty, keeping the soldiers of a squad
together. Separate an observed crossing from an interval beyond the
line. A small set of fights cannot establish safety.

### Build and the limits of its decisions

- `bcombat_halt_keep` defaults to true. The effective switch also needs
  Dev Cover, combat cover and the existing permission to hold. The
  original attack watcher carries its ordinary pause state, a flag
  when that chance is spent and the time it last pulsed. It follows
  the same hold across a renewal. The seated corner still handles
  its own ATTACK. A task, a prior personal move, a waypoint, a duty
  or epoch change, five extra metres to the anchor, the cap or a
  pending return prevent the quiet pulse. The ordinary pause's and
  the corner's guards both have to pass. A player leader or a lock
  vetoes the pulse. No change to closing in RED.
- Only on an otherwise eligible attack, check the living squad eyes.
  Recent position and focus stamps in this squad last through loss
  of the line for `bcombat_halt_quiet_seconds` (10 s). Also veto on the
  blind holder's current view of any known enemy. A personal date in the last ten seconds
  vetoes even without the line now. A sound can set the date, so
  this can spare an attack after hearing a shot. No new store. The check uses no enemy position from the
  world. It cannot know of every brief sight between observations.
- `cover_attack_check` logs `pulsed` and uses `attack_pulse` at most
  twice per mission second. Only the individual mode goes to BLUE
  and back inside the call. If another order surfaces, CommandChanged
  or the watcher's check on the same claim ends it without a command.
  There is no group mode write, speed cap or new command site.
- Both arms end a departed combat Halt, reason `left halt cover`.
  The owner discards the spot, hold, stance, episode, epoch and
  reservation. During an unresolved ATTACK or with nobody safe to
  follow, the move claim still protects hand-back of the old STOP.
  Only the original anchor, destination and prior order are needed
  for that return. The soldier can walk under ATTACK. He gets no new
  discretionary movement while this obligation remains. On an exposed
  replacement he keeps that order. On STOP he returns through the
  ordinary hand-back when permitted. This distinction matters for
  reading the drop in hold time away from the spot.
- `bcombat_halt_memory` defaults to true in both arms. Only when the
  own and squad estimates fail the shelter check, admission can use
  a sighting accepted by `memory_known` under Dev Body. For an old
  bearing the cover search needs an endpoint, so the Halt reader
  traces it to the recorded place of the same observer, enemy and
  date. It uses no invented range. It rechecks the memory at commit.
  Neither target knowledge nor the other memory readers acquire
  this point. No use in renewal or permission for fire. A forgotten
  or ignored target still fails the memory reader. An absent enemy
  identity cannot start a search. This will not recover every idle
  second without an estimate. The comparison isolates keep and cannot
  price the memory fallback or the departure repair separately.

### The wall

The new test runs separately from the four-man wall because together
they exceeded two minutes. Four pairs of soldiers face one harmless
rifleman. Each follower gets the real cover claim, STOP and hold at
the low wall. He sees the enemy once before a block hides him. Each
pair is free to get a native attack when its turn comes. No shortened
hold or quiet clocks in this test.

In the final isolated check the off follower left and lost the hold at
3.02 m, no pulse. His return cleared the STOP when the attack ended.
With keep, one pulse, the original hold and 0.03 m displacement after
30.07 s. A different follower went within 3.79 m of the mission Move
19 m away, issued under ATTACK. A screened holder whose leader saw
the rifleman had no pulse. A waypoint ended the kept hold in 2.83 s.
By 6.29 s the leader was over nine metres from the follower's start
and the follower over two. That is a displacement check, later than
first movement. The player case substitutes the player-led predicate.
Hold fire, player leadership, targeting lock, expiry and the switch
off were permission checks. No human player took part.

The original four-man wall also passed with the extra memory case.
With an unusable estimate and the other reports isolated, a 45 s
old squad sighting admitted shelter. The other readers got only
a bearing. No admission without Body or with memory off. The four
original holds spanned 8.97 m. The burst laid the man down in 0.53 s,
he knelt again at 11.90 s and the waypoint released all four in
2.56 s. As before, this wall shortens the hold caps.

### A missed sight between observations

The first build (addon digest `6fa0dad865ea`) used a personal date
without a recorded stamp only while the line stayed open. Three of
66 pulses in its 18 scenes came too soon. At quiet second 135.8 in
Sofia-1, man 5 pulsed 0.74 s after man 3 saw enemy 7. The line had
shut, and a personal date was still there. In Neochori-3 men 2 and
7 pulsed at 241.6 s, 8.35 s after man 6 saw enemy 5. The opponent was
no longer in view in either case, but ten seconds had not passed.

The correction above uses that date as a veto even if no sight stamp
was saved. The wall test now shuts the squad mate's line between
the sight and the check and withholds both focus stamps. The
comparison for the corrected build uses fresh pairs, under the same
harm lines. Keep the failed build separate. It gave 17.2% against
50.4% at the spot, six of 45 against 26 of 45 after five minutes,
1,091 against 167 seconds away and 0.42 pulses per holder-minute on.
Movement began at 3.5 and 3.6 s in the median. Nobody held at ten.
Four pairs had sight lags in both fights, 3.9 and 0.5 s in the median.
There were 17 against 23 hits and three against seven deaths in the
first 30 s, 27 against 34 returning opponents. The mortality warning
stands, though the interval for on less 1.5 times off was −4 to +9
deaths. No death came during a hold.

### Towns on the corrected build

Addon digest
`12805993cbd0232681c1ff5886b9f02eb2922f46cb8d20d14597d7f62e8cd95a`.
All 18 scenes completed on the same build as the isolated checks.
Use [the replay](../research/probes/quiet_spell/README.md) with
`--keep`. Both dev switches, combat cover and memory on throughout.
Only `bcombat_halt_keep` differs. Both sides get the switch. The
observer follows the cover log every frame and the eight places in
the defending roster at staggered one-second intervals. No changes
to the opposition, timing or spawns from [the count](../research/quiet_spell.md).
Mission time matched elapsed time to three decimals, 62.0–62.2 frames
a second on average. No nearby bullet event in any of 4,860 quiet
seconds. Defenders could still see and shoot. The on column never
made opening contact in either Kavala return. Keep both pairs.

**Where they stood.** Across the nine pairs the share of living
seconds at a held spot rose from 22.0% to 30.3%, above the earlier
12.1% in both arms. The difference has a wide interval. The MOVE
scenes account for the increase. In the six return pairs alone the
share fell by 4.7 points. Two of the on squads had no enemy to hold
against in the lull. In Sofia and Neochori's four return pairs,
1,841 of 8,400 seconds off and 3,021 of 8,700 on were at the spot
(21.9% and 34.7%). That split is after seeing the data. The primary
comparison keeps all six.

| Fight | Live | Held | At spot | Share | Away | Past cap | Hidden order | Pulses | Per hold min | At 300 s |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Sofia-1-off | 2100 | 892 | 292 | 13.9% | 600 | 601 | 1188 | 0 | 0.0 | 1/7 |
| Sofia-1-on | 1800 | 791 | 608 | 33.8% | 183 | 166 | 293 | 2 | 0.2 | 2/6 |
| Sofia-3-off | 2100 | 325 | 319 | 15.2% | 6 | 1 | 1299 | 0 | 0.0 | 1/7 |
| Sofia-3-on | 2400 | 510 | 510 | 21.2% | 0 | 2 | 1199 | 5 | 0.6 | 2/8 |
| Neochori-1-off | 2100 | 624 | 326 | 15.5% | 298 | 286 | 17 | 0 | 0.0 | 1/7 |
| Neochori-1-on | 2400 | 967 | 967 | 40.3% | 0 | 0 | 581 | 4 | 0.2 | 5/8 |
| Neochori-3-off | 2100 | 905 | 904 | 43.0% | 1 | 4 | 292 | 0 | 0.0 | 2/7 |
| Neochori-3-on | 2100 | 1236 | 936 | 44.6% | 300 | 580 | 255 | 0 | 0.0 | 3/7 |
| Kavala-1-off | 2400 | 1131 | 1131 | 47.1% | 0 | 4 | 874 | 0 | 0.0 | 4/8 |
| Kavala-1-on | 2400 | 0 | 0 | 0.0% | 0 | 0 | 0 | 0 | – | 0/8 |
| Kavala-3-off | 2400 | 602 | 602 | 25.1% | 0 | 1 | 431 | 0 | 0.0 | 1/8 |
| Kavala-3-on | 2400 | 0 | 0 | 0.0% | 0 | 0 | 0 | 0 | – | 0/8 |
| Sofia-4-off | 1470 | 346 | 335 | 22.8% | 11 | 11 | 697 | 0 | 0.0 | – |
| Sofia-4-on | 1260 | 775 | 775 | 61.5% | 0 | 2 | 83 | 12 | 0.9 | – |
| Neochori-4-off | 1680 | 42 | 42 | 2.5% | 0 | 0 | 405 | 0 | 0.0 | – |
| Neochori-4-on | 1680 | 767 | 767 | 45.7% | 0 | 203 | 189 | 6 | 0.5 | – |
| Kavala-4-off | 1680 | 23 | 23 | 1.4% | 0 | 0 | 607 | 0 | 0.0 | – |
| Kavala-4-on | 1260 | 805 | 805 | 63.9% | 0 | 2 | 0 | 6 | 0.4 | – |
| off | 18030 | 4890 | 3974 | 22.0% | 916 | 908 | 5810 | 0 | 0.0 | 10/44 |
| on | 17700 | 5851 | 5368 | 30.3% | 483 | 955 | 2600 | 35 | 0.4 | 12/45 |

Live, held, at spot, away, past cap and hidden order are living
soldier-seconds. At spot requires an active hold and the owner's
three-metre check. Hidden order counts time *outside* a hold with
a pending return last marked `order hidden`. No pulse or renewed
hold is possible there. This can last minutes and delays a fresh
admission. At 300 s counts men at a held spot among survivors.
The off and on arms had 10 of 44 and 12 of 45. Nine in each arm
also had a close hard screen toward their point. Of the 12 on,
eight lay prone, one knelt and three stood. Drop holds with a
retained reason or past the deadline and eight and eleven remain.

**Halt itself.** The table below restricts the seconds to holds
carrying a halt epoch. Trip and original spot separate arrival from
a hold begun where the soldier stood. The other 910 seconds away
off and all 483 away on were ordinary holds after incoming fire
or a hit. Their rules are unchanged. The six Halt seconds away off
were six single samples before the watcher observed departure.
Ending those records alone cannot put a soldier at his cover.

| Keep | Halt s | At trip spot | At original spot | At spot screened | Away | Departures | Renewals | Holds pulsed | Recent |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| off | 3919 | 2424 | 1489 | 3371 | 6 | 30 | 10 | 0 | 0 |
| on | 4831 | 3249 | 1582 | 4019 | 0 | 9 | 9 | 15 | 2 |

There were 35 pulses on 15 holds, 32 after trips. The shortest
gap observed on one hold was 7.1 s. Even the busiest hold had only
1.73 pulses per minute of its time in the lull. The aggregate rate of 0.36 per
holder-minute (0.43 per Halt minute) is below the line of 20.
Recent checks pulses against the observer's last ten seconds of
corroborated sight. Both exceptions were in Neochori-4-on, at
118.9 s and 119.2 s. Man 7 saw enemy 4, who died 0.11 s later and
was no longer a live target when men 1 and 4 pulsed. The last
view was 0.86 and 1.17 s before those pulses. The soldier's veto
can outlive the enemy if a focus stamp survives. It does not
guarantee ten seconds from seeing a man who has since died. There
was no pulse within ten seconds of a confirmed sight of an opponent
still alive at the pulse in this sample.

**On return.** Post and foes count survivors on each side at the
intervention. Age is time since the last corroborated squad sight.
Line is time from return to a possible line from the actual eye.
Sight and shot lags start at that line. A dash means no observation.
The first counts start at return, the last two at the line, each for
30 s. Rows without a returning enemy contribute zero to the scheduled
return comparison. One post with a line never fired.

| Return | Post | Foes | Age | Line | Sight lag | Shot lag | Hits | Men hit | Dead | Line hits | Line dead |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Sofia-1-off | 7 | 6 | 172.8 | 3.0 | 1.5 | 0.1 | 1 | 1 | 0 | 1 | 0 |
| Sofia-1-on | 6 | 6 | 288.4 | 2.9 | 0.5 | 0.5 | 2 | 1 | 1 | 2 | 1 |
| Sofia-3-off | 7 | 6 | 275.6 | 2.9 | 1.3 | 2.9 | 0 | 0 | 0 | 0 | 0 |
| Sofia-3-on | 8 | 8 | 310.2 | 1.4 | 5.7 | 5.9 | 0 | 0 | 0 | 0 | 0 |
| Neochori-1-off | 7 | 6 | 17.2 | 0.8 | 0.0 | 6.3 | 15 | 3 | 3 | 15 | 3 |
| Neochori-1-on | 8 | 5 | 235.8 | 0.0 | 0.1 | 6.5 | 10 | 3 | 1 | 10 | 1 |
| Neochori-3-off | 7 | 1 | 25.4 | 1.4 | 93.3 | – | 0 | 0 | 0 | 0 | 0 |
| Neochori-3-on | 7 | 7 | 280.2 | 0.0 | 0.1 | 0.2 | 6 | 2 | 2 | 6 | 2 |
| Kavala-1-off | 8 | 4 | 280.3 | 0.0 | 0.7 | 7.7 | 3 | 1 | 1 | 3 | 1 |
| Kavala-1-on | 8 | 8 | – | 0.0 | 6.6 | 7.9 | 0 | 0 | 0 | 0 | 0 |
| Kavala-3-off | 8 | 0 | 39.2 | – | – | – | 0 | 0 | 0 | – | – |
| Kavala-3-on | 8 | 8 | – | 0.0 | 9.0 | 9.4 | 1 | 1 | 1 | 1 | 1 |

| Keep | From | Count | Total | Held prone | Kneeling | Standing | Out prone | Kneeling | Standing |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| off | return | hits | 19 | 0 | 0 | 0 | 5 | 7 | 7 |
| off | return | dead | 4 | 0 | 0 | 0 | 1 | 1 | 2 |
| off | line | hits | 19 | 0 | 0 | 0 | 5 | 7 | 7 |
| off | line | dead | 4 | 0 | 0 | 0 | 1 | 1 | 2 |
| on | return | hits | 19 | 1 | 0 | 0 | 0 | 1 | 17 |
| on | return | dead | 5 | 1 | 0 | 0 | 0 | 1 | 3 |
| on | line | hits | 19 | 1 | 0 | 0 | 0 | 1 | 17 |
| on | line | dead | 5 | 1 | 0 | 0 | 0 | 1 | 3 |

Held and out each have prone, kneeling and standing columns. Use
the killing Hit, otherwise the last frame's hold and posture at
Killed. Hit events number 19 both ways (13 and 14 distinct soldier
and time pairs), on five and seven men respectively. Four and five
died. Neither observed increase exceeded half. The intervals allow
harm on both. On faced 42 men returning against 23 off. One on
death was prone in a hold at 11.6 s in Kavala-3, where nobody had
held before the return. Seventeen on Hit events were standing
outside a hold. No posture ranking follows without exposure time.

Only five pairs had a sight lag on both sides. The matched medians
fell from 1.29 to 0.50 s. The interval includes delays over two
seconds, with a 93.3 s wait in Neochori-3-off. All available lags
instead give medians of 1.29 and 3.08 s.

**Leaving.** As in the count, movement starts at 0.5 m/s sustained
for half a second, dated to its start, in any direction. Only the
soldiers who moved enter the ordinary median.

| MOVE | Men | Held | Last release s | Moved | Median s | Held at 10 s |
| --- | --- | --- | --- | --- | --- | --- |
| Sofia-4-off | 7 | 1 | 2.2 | 7 | 0.0 | 0 |
| Sofia-4-on | 6 | 3 | 3.0 | 6 | 4.0 | 0 |
| Neochori-4-off | 8 | 0 | – | 8 | 0.0 | 0 |
| Neochori-4-on | 8 | 4 | 2.6 | 7 | 5.0 | 0 |
| Kavala-4-off | 8 | 0 | – | 5 | 2.6 | 0 |
| Kavala-4-on | 6 | 5 | 0.1 | 6 | 2.7 | 0 |

The median increased by 4.09 s. This crosses the one-second warning
on the point estimate. The paired interval starts at +0.62 s and
extends past the warning. Eleven of 23 off and three of 20 on were
already moving when the order came. Restricting the comparison to
stationary starters still gives +1.49 s. Three off in Kavala and one
on in Neochori never met the movement test in 90 s. None was in a
hold at MOVE. Counting them at 90 s gives +2.37 s overall.

All thirteen actual holders released within 3.01 s and began moving
within 6.91 s. Only one was off. Nobody was held at ten seconds.
Eleven off and three on still had an order hidden under ATTACK then,
all already moving. No quiet pulse came after MOVE. These fights
show a slower start across the roster. They do not establish that
the extra delay comes from handing back the STOP. Watch the first
few seconds after a waypoint in play.

**Paired intervals.** Middle 95% of resampled differences, enumerating
whole pairs with replacement within the six returns and three MOVEs.
A pair needs measured sight lags in both arms to enter the sight
comparison. Omit resamples with no denominator for a rate
or median. The last column tests the half-again line without dividing
by zero. Positive would exceed it. The point estimates use unrounded
values. Three MOVE pairs give little precision.

| Outcome | Off | On | Change [95%] | On less 1.5 × off [95%] |
| --- | --- | --- | --- | --- |
| At spot, points | 22.0 | 30.3 | +8.29 [-8.35, +23.80] | – |
| At spot, returns, points | 27.1 | 22.4 | -4.70 [-26.18, +15.64] | – |
| At spot, MOVE, points | 8.3 | 55.9 | +47.60 [+39.39, +57.77] | – |
| At 300 s, men | 10.0 | 12.0 | +2.00 [-10.00, +13.00] | – |
| Away, s | 916.0 | 483.0 | -433.00 [-1560.00, +592.00] | – |
| Pulses per hold minute | 0.0 | 0.4 | +0.36 [+0.21, +0.61] | – |
| MOVE, median s | 0.0 | 4.1 | +4.09 [+0.62, +4.95] | – |
| MOVE, stationary starts | 2.6 | 4.1 | +1.49 [-0.35, +2.81] | – |
| MOVE, nonstarters at 90 s | 1.8 | 4.1 | +2.37 [-0.60, +5.02] | – |
| MOVE, held at order | 3.5 | 4.0 | +0.48 [-0.79, +2.16] | – |
| Sight lag, 5 pairs, median s | 1.3 | 0.5 | -0.79 [-93.26, +5.93] | – |
| Hit events | 19.0 | 19.0 | +0.00 [-16.00, +16.00] | -9.50 [-40.00, +15.00] |
| Dead | 4.0 | 5.0 | +1.00 [-6.00, +7.00] | -1.00 [-10.50, +7.00] |

The position count is more faithful. There is evidence of keeping
cover in the waypoint scenes, with a movement warning. The other
six pairs do not settle the gain and neither comparison establishes
safety when the enemy comes back. Keep this behind the dev switch.

### Checks and hand-back

- Static check, unbinarized build and all six offline checks passed
  on the final code. Eleven reader checks passed. The town fixture
  digests matched for all 18 corrected missions and the reader
  checked 35,730 living samples.
- The first attack fixture exposed an empty target entry. Exiting
  a search predicate with a boolean in that case broke the index
  comparison and the test timed out. Corrected the filter. The
  combined wall then passed. The two separate tests passed alone
  before and after the sight correction, without script errors.
- Full suite once on the corrected addon, 143 of 144 passed, none
  skipped, no counted script errors, locality passed. The two wall
  tests passed. `test_walk_arrival` missed the distance check in
  lane two at 2.02 m, then passed its one isolated check (1.03 m).
  Logs in `.hemttout/keep/` are `suite.rpt`, `walk.rpt`, `guard.rpt`
  and `guard-memory.rpt`. No changes to cover travel.
- The new attack scene needs fresh ground. The ground reader's
  history route fails on a missing `host` argument. Used a saved
  suite log. It found no room for a new 750 m site across all
  missions. The chosen points with a 40 m margin clear the ten
  other tests sharing their fixed mission. The suite-wide map flags
  six neighbours in other missions. Check again if repartitioning.
  The new test is listed among the wide-ground cases.
- The shard plan is generated. In the runtime diff the corner
  callback's rescheduling is shared with the quiet watch. Its
  additional arguments carry behaviour. No separate move-only
  refactor. No change to the corner, solver or travel.

### The coordinator's review of the stay at cover, 26 December 2026

**Merged to `master` behind `bcombat_dev_cover`** under the standing word for finished work behind a dev switch. Built in 69 minutes of 110, all three parts.

**Read.** The whole mod diff (`halt.sqf`, `owner.sqf`, `task.sqf`). The stay is a second answer of the hold's one attack watcher, on the corner routine's terms and its pulse, at most twice a second, only while the squad has had nobody in view for ten seconds, and an order found under the attack releases the hold. A halt hold whose soldier has left ends as "left halt cover"; only the pending hand-back is kept, without a spot, a reservation or a clock. The memory gives a direction for Halt admission only. With `bcombat_dev_cover` off every new branch is closed: the watcher's added parameters default to the old chain, and the hand-back field is set only by the gated path.

**Gate.** `master` merged into the branch (the shard plan written again for both new tests), `hemtt check` and the self-test clean, and the suite once on the merged tip by the coordinator: 145 of 145, `test_hc_locality` passed, no script errors. The builder's own suite had failed `test_walk_arrival` once and passed it alone.

**Reading of the figures** (the builder's; 18 lull fights on the corrected build, both dev switches, cover in combat and the memory on in both arms):

- **The repair is the clear gain.** Halt hold-seconds away from the spot: 6 and 0, against 4,938 in the count. At a held spot 22.0% of living soldier-seconds without the stay and 30.3% with it, against 12.1% in the count: the record and the man now agree, and a soldier who has been walked off is admitted again where he stops.
- **The stay itself is not shown to add to that.** +8.3 points [−8.4, +23.8] over all scenes; in the six scenes with the enemy returning 27.1% to 22.4% (−4.7 [−26.2, +15.6]). It is seldom needed: 35 pulses on 15 holds, 0.36 a holder-minute, the busiest hold 1.7. That is nowhere near a fight with the engine, and it also says Arma's attack order comes less often to a holder whose squad sees nobody than the count suggested once departed holds no longer linger on record.
- **Leaving on a waypoint.** Median 0.02 s to movement without the stay and 4.11 s with it (+4.09 [+0.62, +4.95]), over the line of one second on the point estimate. Composition accounts for much: without the stay 11 of 23 were already moving under Arma's attack when the waypoint came, with it 3 of 20. Among those standing still +1.49 s [−0.35, +2.81]. Every holder was released within 3.0 s and moving within 6.9 s; nobody was held after 10 s. A soldier at cover starts later than one who is already walking in the open; whether that reads as slow is for play.
- **The return.** 19 hits and 4 dead without the stay, 19 and 5 with it, against 23 and 42 returning enemies. Of the 19 hits with the stay, 17 were on standing soldiers outside a hold. The earlier warning is neither confirmed nor cleared.

**Kept on, to be played.** The decision was the maintainer's on the count's evidence, the stay costs little where it acts, and the fights of the measure are too unequal to rank the arms. **To watch in play:** a squad in a quiet spell ordered on: do the men at cover come along promptly.

## Order and cleanup review, 27 December 2026

At `016e02a2` the quiet wall and attack cases reproduced four faults.
All four corrections use the existing owners. [Command inventory](../command_ownership.md).

- **Give back the march.** The leader's own STOP can make the squad
  look settled. The renewal check for an unfinished MOVE, SAD or DESTROY
  now also bars an immediate Halt here and restores the ordinary quiet
  release after a trip. In [the wall test](../../tools/test_harness/bcombat_test.VR/tests/halt_combat.sqf)
  C5 supplies each waypoint reading without changing the group's epoch.
  Before, all three admitted the stop and returned no exit. After, each
  refuses the stop and returns `threat lost`. The free leader and the
  follower keep their holds.
- **A STOP awaiting hand-back.** In [the attack test](../../tools/test_harness/bcombat_test.VR/tests/halt_keep.sqf)
  Q7 the old choice returned the departed anchor still under a real
  ATTACK, and the leader given the same pending claim. The hand-back
  and unstuck scan now share the veto on an owned STOP. The walking
  leader and self-return still pass. Only Dev Cover's `cover_leave_halt`
  removes the hold while retaining this claim. The check follows the
  claim even if the setting changes before the hand-back.
- **Return the weak stance.** C6 saw the old kneel resurface after
  mission DOWN. A strong MIDDLE matching the previous tag also left
  a refused Down on record and it surfaced on AUTO. The review now
  checks the readback. Rejection and release withdraw the weak request
  through suppression's existing cleanup. Both now leave AUTO when
  the mission lets go. A live suppression or peek still takes precedence.
- **Death ends the watch.** Q8 captured the next callback on the same
  spent hold before and after death. Both ran before the change. With
  Dev Cover the watch now checks life before any branch can reschedule.
  Only the living control runs again.

Both wall fixtures failed on the original addon and passed 10/10
each on the repair. The marching cases isolate the waypoint reading,
not the time taken to resume walking. Q7 tests selection rather than
forcing a follower to inherit a STOP.

The [area repair](wall_route.md#a-change-of-area-27-december-2026)
shares this build. Static checks, build and harness self-test passed.
The full suite passed 145/146 including locality and all three changed
tests, with no skips or script errors. The crouched 135° turn in
`test_moving_start` exceeded the 0.30 m limit (printed as 0.30 m).
It passed once alone at 0.04 m. See `.hemttout/review/suite.rpt`
and `.hemttout/review/moving-alone.rpt`.

### The coordinator's review of the repairs, 26 December 2026

**Merged under the standing word.** Each repair sits behind the dev switch its code was already behind; the one line outside a switch is the description of the building radius setting.

- **Where they came from:** three outside reviews of the day's merges, [checked claim by claim](../workpad/proposals/day_reviews_check_codex.md). Five of twenty claims were true or true in a narrower form, caused by the day's work and likely to be met in play. The rest is queued in the [work plan](../workpad/workplan.md#queued-not-started).
- **Read:** the whole change. Every repair makes the mod yield sooner: to a waypoint, to a mission's area, to a mission's stance, to a death. None adds a command.
- **Gate:** `master` merged in (the look on memory had arrived meanwhile), `hemtt check` clean, self-test passed, the suite once on the merged tip: 146 of 147, no script errors, the locality test passed. `test_look_memory` failed its cases of a first look and a look that goes on, in a shard with a frame of 343 ms, and passed alone once on the same tip. It is a test of the look on memory, merged the same day, and passed in both suites before this one. Written down as sensitive to load, not repeated.
- **No fights.** A leader who goes on with his march sooner can change ground gained. That is the mod yielding to the mission's waypoint, which needs no comparison to be right; it is one more thing the next town panel of the cover line will show.
