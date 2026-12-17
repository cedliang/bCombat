# Recognising a productive position

[Free halt](../decision_roadmap.md#p4a) · [Ordinary rise](../decision_roadmap.md#p5a) · [Leaving cover](../decision_roadmap.md#leaving-cover) · [Replay](probes/position_value/README.md) · 17 December 2026 · v1.27.1 `3eaebab`

## What the soldier can tell

**A fresh personal fix and a clear view from the actual eye to the perceived point recognised a working opening that the nominal stance test missed.** This separated eight working and eight blind positions at ordinary Halt searches. Treat a positive result as evidence for keeping a protected position. A negative result leaves open whether the soldier can still respond. Seven of eight AUTO soldiers had a blocked eye ray at the search despite recent responses from shelter.

Keep three questions separate in the common decision.

1. **What protects me now?** Use directional obstruction from the soldier's side of the line. The existing 0.60 m test can return a distance beyond its proximity limit. That can establish a possible screen at a free halt. Check animated torso points when partial exposure could change the choice. Retain close protection for arrival and the existing eligibility checks.
2. **What can I do from here?** Combine the personal sight clock with a view check from the current eye to the permitted estimate. A recent local shot during such a view can strengthen the case during a brief loss. Give a protected pause value for recovery under pressure. Keep sight, permission to fire, opportunity to respond and physical exposure separate.
3. **What changed?** Recheck the bearing, line, actual pose, pressure and duty at the next decision. A fresh report, a shot, an assignment or elapsed quiet time alone cannot keep an old opening current. Neither this evidence nor a high score confers movement authority. Continuing at a free halt issues no command. Continuing an existing hold requires valid ownership.

Confidence is highest for the distinction between these particular positions. Duration of usefulness, survival and the value of delaying an order remain uncertain. No utility weights, alternative posture system, new permission or production change were tested.

## At the actual decision

The [maintenance study](maintenance_decisions.md#a-second-move-with-no-new-protection) found a second trip after a completed Move. A [recount](probes/position_value/prior.py) of the earlier [participation study](cover_participation.md#what-the-ordinary-halt-move-bought) confirmed 59.16 vs 5.65 mean seconds of protected observation with Halt off vs on. At nine matched opposed searches the nominal stance check found no opening despite earlier use. Those missions ran on `e98f9f6`. They motivated this narrower test.

[Ordinary Halt](../../addons/main/lib/halt.sqf) searches when eligible, with a proximity veto and no competing estimate for continuing. I observed that search on the released build and kept a second arm with only Halt disabled. The latter leaves initiative, native changes and reactive cover available. Neither arm mandates staying. Each had eight fresh VR missions, with one actor per role in each mission. The clock starts after eight seconds of natural acquisition. The working concrete edge was present from spawn. The inner wall and low barrier appeared at zero to give a blind soldier a real contact history. See the [matched acquisition control](#where-the-shortcuts-fail).

**The read.** [One `targetKnowledge` sample](probes/position_value/read.sqf) feeds [`sight_fix` and the permitted anchor](../../addons/main/lib/geometry.sqf). A fix requires the engine’s personal flag, a positive sight stamp no more than one second old, a hostile unignored contact and the existing precision check. VIEW runs from the animated eye to that estimate. The [nominal engagement check](../../addons/main/lib/cover.sqf) tests available stance heights at the base position. Hard rays use FIRE from the soldier's side toward the estimate, ignoring people as protection. I logged distances at 0.60 and 1.35 m, the animated pelvis, spine2, spine3 and each shoulder. The 8 m local cut covers the test walls while excluding a remote shutter. It is a measurement choice.

**The observer.** A screen means the named wall was first from the actual opponent's eye to all three torso points. Joint time requires that screen, a personal fix within 2 m of the actual horizontal position, and current VIEW above 0.5 to the actual eye or aim point. A screened response is a primary shot issued behind that screen and subsequently linked to a registration on the opponent. It can occur without confirmed sight. [Observer truth](probes/cover_participation/observer.sqf), including those links, never enters the soldier's read. Damage was off.

### Eight first Halt searches per row

Every soldier below had a fix. None passed the close-cover test. All 40 searches led to a Halt move and hold. The exposure row reports nominal geometry even though BLUE prohibited firing. Columns count actors. The last column gives the range of the actual destination score, including travel and any measured path and engagement terms.

| Start | Local low / high | Torso ×3 | Nominal here | Eye clear | Recent fire | Recent shot with fix and clear eye | Prior screened response | Destination score |
| --- | --- | ---: | --- | ---: | ---: | ---: | ---: | --- |
| Working edge, MIDDLE | 8 / 8 | 8 | None | 8 | 8 | 8 | 8 | 42.82–42.83 |
| Inner wall, MIDDLE | 8 / 8 | 8 | None | 0 | 4 | 0 | 0 | 42.97 |
| Same edge, AUTO | 8 / 8 | 8 | None | 1 | 8 | 4 | 8 | 42.83–42.84 |
| Exposed by stone, BLUE | 0 / 0 | 0 | Middle | 8 | 0 | 0 | 0 | 47.78–47.80 |
| Low barrier, AUTO | 8 / 0 | 8 | Up | 0 | 3 | 0 | 0 | 44.77–44.78 |

Recent means within three seconds. The [general fire clock](../../addons/main/lib/event_handlers.sqf) has no target or origin. For the more specific history, the primary issue had to be within 0.30 m of the current position with the same nearest contact, a fix and a clear eye ray then. This is an offline test of locally obtainable information. The released mod does not maintain that history. A nearest contact need not be the intended target. The radius can contain distinct openings. History was deliberately allowed to outlive a change of pose or bearing so we could see when it failed.

**What history adds.** In the AUTO row the clear-view shot history recovered three additional cases beyond the one current clear eye. It still missed four actors. At 4 s in the corresponding free AUTO trials, two soldiers had a clear eye ray and four had that recent history. All eight went on to issue screened responses from the same place within six seconds, 48 events in total. Affirmative evidence helps, but requiring it would discard usable positions.

**One search pair.** In `pv3c1e23fe59-on-1` actors 0 and 1 were both searched at 2.749 s. Both walls intercepted the low and high rays about 5.85 m away, outside the usual 3 m limit. Both had three protected torso points. The edge left a shoulder exposed. Six recent primary events had a clear personal view and three linked. The inner soldier had neither a clear line nor a linked response. Both destinations were hard, full and blind. The edge goal scored 55 − 5.25 travel − 10.08 direction + 3.15 for the path, about 42.82 including a small vertical cost. No corresponding price existed for staying.

## How long did the benefit last?

All assignments through contact removal near 44 s. Read each pair **Halt off / on**. Durations are means. Responses are totals at issue time.

| Start | Screen s | Both shoulders too s | Joint s | Longest gap s | Screened responses |
| --- | ---: | ---: | ---: | ---: | ---: |
| Working edge | 38.90 / 44.02 | 0 / 31.84 | 30.81 / 7.10 | 6.36 / 32.14 | 254 / 62 |
| Inner wall | 40.44 / 44.02 | 15.93 / 44.02 | 0.60 / 0 | 18.35 / 44.02 | 61 / 0 |
| Exposed BLUE | 0 / 40.06 | 0 / 40.06 | 0 / 0 | 0 / 40.06 | 0 / 0 |
| Opposed edge | 43.93 / 42.35 | 22.65 / 33.28 | 16.29 / 3.61 | 23.03 / 35.53 | 118 / 41 |
| Opposed AUTO | 35.71 / 43.83 | 17.86 / 37.56 | 4.76 / 3.21 | 20.22 / 38.59 | 116 / 57 |

A gap has neither confirmed observation nor a linked response, regardless of protection. BLUE could watch from exposure while correctly silent. At the working edge, seven of eight pairs gained joint time with Halt off. Differences ranged from −7.89 to +41.00 s. In rotation 8 the free soldier displaced 0.43 m, had just 3.12 s screened and linked 37 shots from exposure. All 62 screened links with Halt on occurred within 0.30 m of the start. Behind the inner wall **none** of the 61 screened links with Halt off was within that radius. Seven actors shifted about 1.03 m and one travelled over 42 m. Their later activity gives no credit to the original blind spot.

### Pressure and recovery

Return fire was permitted at 12–34 s only in the two opposed lanes. The MIDDLE comparison then gave 8.97 / 0.32 joint seconds and 53 / 2 screened responses. Opposing primary events were 79 / 43, incoming registrations 2 / 4. AUTO gave 0.42 / 0 joint seconds and 14 / 0 screened responses, with **114 / 1** opposing primary events and **12 / 0** incoming registrations. These are different exchanges. More outgoing activity can come with more danger. Exposure and registrations cannot establish survival.

All eight free MIDDLE actors and seven free AUTO actors requested reactive cover. In the 16 free pressure assignments, four reached a sampled suppression level of at least 25. For roughly six seconds from their first peak all four remained stationary, screened and without confirmed sight or a linked response. Suppression fell six points each. In `pv3c1e23fe59-off-7` actor 4 went from 62 to 56 between 30.509 and 36.420 s. Peak alignment is retrospective. A soldier could read current pressure and its change. The peak and duration ahead are unavailable. Continued shelter can support recovery even while participation is unconfirmed. The comparison cannot establish whether moving again would have been better.

### A view that closes

I sampled the same roles at fixed times and followed each for up to six seconds, stopping at the first observed departure beyond 0.30 m. At 11.5 s all eight free working-edge soldiers and all eight free soldiers awaiting a bearing change had the same contact, fresh fixes and open eye rays. Seven and eight respectively had a three-point screen. Seven vs two issued a screened response in the next interval. Seven vs zero had at least two joint seconds from **newer** sightings.

At 12 s the second lane’s contact jumped left. At 12.5 s all eight still had fixes, assigned targets and clear-view shots in the previous three seconds. The perceived direction had changed and every eye ray now hit an obstruction. No further screened response in the next six seconds. Across the remaining encounter, including a jump right at 34 s, 122 linked shots followed from exposure or partial protection. A raw estimate can follow a scripted displacement immediately. This isolates a bearing change visible in the estimate. It does not establish natural tracking through cover.

**A hidden change was harder.** Sixteen PATH-locked edge controls had a second wall near the opponent from 12 to 34 s. At 12.5 s all 16 had fresh fixes and recent clear-view shots. At 20 s all 16 still had fixes. At both reads every current eye ray to the estimate was blocked. No linked responses during closure. The near wall still screened all three points when the observer restricted its test to the final 8 m. From the opponent's end the remote wall could obscure that fact.

At 28 s eight opponents moved behind the inner wall. At 34.5 s **all 16** estimates again had a clear eye ray and about 0.036 m reported error. Sight age was 7.43–9.25 s, with no fresh fix. Actual horizontal errors were 0.08–0.15 m for the stationary contacts and 18.57–18.64 m after displacement. True lines were clear for eight and zero respectively. Neither group renewed corroborated sight or linked a shot by removal. The soldier could anticipate a possible opening at the old bearing. It could not know which opponent was still there.

### Assignment and ATTACK

At 20 s all 16 screened group members had both knowledge flags, about 0.036 m reported error and no positive sight or danger time. Their group witness had a personal fix in every mission. These hold-fire and PATH-locked members establish the report distinction only.

Across the main 144 assignments there were **zero native attack commands** in 63,360 contact polls, 3,045 primary issues or 55 Halt searches. I checked [the command family](../../addons/main/lib/predicates.sqf) including ATTACK, ATTACKFIRE and ATTACK AND FIRE. Yet `getAttackTarget` matched the opponent at 59,845 polls and all 55 search observations, including every blind one. Each actor had just one distinct nonempty nearest contact ID during the encounter. `assignedTarget` matched at all eight active and AUTO edge searches and none of the eight inner ones. It also matched all 16 shutter cases at 20 s despite complete obstruction. Identity can tie evidence to a contact without proving a view or a live order.

A tactical pause in support of an ongoing ATTACK remains untested here. The separate [squad study](cover_departures.md#attack-is-an-objective) observed that overlap and physical departures while STOP was still owned. In a trace with a genuine command, retain the higher-level obligation, distinguish the underlying STOP and compare the perceived target before and after the pause. A new assignment or bearing can invalidate an earlier opening. Check actual progress and obedience on a replacement order. [ATTACK can conceal another order](../plans/perceived_evidence/release.md#attack-can-hide-a-later-order).

## Where the shortcuts fail

**Matched acquisition.** Four additional missions reversed and rotated nine stationary marks with PATH locked. All had the same unobstructed acquisition period before the concrete wall appeared. At 4 s all 36 had a fix. Follow the next six seconds. Each mark represents four actors. Eye and torso columns count actors at the read. Responses and links count events during follow-up. Left and right refer to negative and positive X in the fixture.

| X, m | Clear shoulder line toward estimate | Eye clear | Torso ×3 | Linked responses | Screened links |
| --- | --- | ---: | ---: | ---: | ---: |
| ±2.70, four per side | Neither | 0 each | 4 each | 0 each | 0 each |
| −2.76 | Left | 0 | 4 | 0 | 0 |
| +2.76 | Right | 0 | 4 | 16 | 16 |
| −2.83 | Left | 0 | 2 | 0 | 0 |
| +2.83 | Right | 4 | 4 | 27 | 27 |
| +2.83 AUTO | Right | 0 | 4 | 24 | 24 |
| −2.91 | Left | 0 | 0 | 0 | 0 |
| +2.91 | Right | 4 | 0 | 23 | 0 |

The right +2.76 actors all responded despite no recent personal clear-view poll and zero joint seconds in follow-up. At −2.76 every actor had exposed the other shoulder and recently fired. None linked. A shoulder ray measures exposure. It does not certify muzzle clearance or sight. This exploratory asymmetry comes from one soldier model, weapon and wall.

**Cheap first read.** At the 55 real searches the 0.60 m local obstruction agreed with three-point observer screening in all 47 protected and eight exposed cases. In the mirrored test at 4 s, 32/36 had both low and high rays blocked. Only 26 of those had three torso points screened. Four right +2.91 actors lost spine3 and two left −2.83 lost spine2. Checking the animated points caught all six disagreements. These rays share geometry with the physical observer and cannot measure penetration, protection across another direction or the reliability of a stale bearing.

**Where to spend work.** At an eligible search the current low ray and the raw sight evidence can support a cheap first pass. A single VIEW from the actual eye differentiated the main MIDDLE cases. Spend extra body rays where an edge or pose could change the comparison. The instrumented read casts seven hard rays and one VIEW before any nominal stance queries. The experiment gives no reason to run that whole set on every bullet.

**Ordinary rise.** Every AUTO low-barrier actor had nominal Up at the initial search with Halt on. With Halt off all eight also had that possibility at 4 s. None of the free controls rose via the peek marker or linked a shot during contact. All eight ordinary detours produced an actual standing peek at 12.52–12.72 s and later a crouch without the marker. All eight responded. All 50 linked issues were under a movement claim with two torso points screened. None kept all three. A geometric possibility at the start did not predict delivery from there. Keep the [existing task](../../addons/main/lib/task.sqf) and measure actual execution separately. Its peek logic also reads `aimPos`. The independent perception test used only the estimate.

## Verification and handoff

[Replay and output definitions](probes/position_value/README.md) · `codex/position_value` · Arma 3 2.22.154089 Stable, Linux x64 dedicated, CBA 3.20.0.261124. Two successful pilots excluded. All 16 paired missions at probe `10aade0` and four mirrored controls at `fbe4b2b` passed. There were 55 Halt searches in total, including two close-cover vetoes after a reactive move. Of 53 admitted Halt trips, 52 reached a Halt hold. Fire preempted the remaining trip in `pv3c1e23fe59-on-3`, actor 5, before a later reactive hold. Same v1.27.1 binary throughout. HEMTT check and build, self-test, 55 analyzer tests and eight position-reader tests passed. The historical peek test rejected changed task source on v1.27.1. All 24 prior reader tests passed on their original pin. See the replay notes for calibration, timing and verification limits.

The scripted Move at 49 s gave all 112 PATH-enabled main actors a matching plan and at least 3 m progress. By 68 s, 100 visited within 1.5 m. Ten misses were in the changing-bearing case, one opposed and one inner. No final claim remained. These are automated observations on small, separated VR lanes. No damage-enabled play, human orders, live ATTACK pause, locality transfer or broader policy claim. The coordinator owns full HC and integration checks.

**Next comparison.** At a genuinely free Halt, compare the ordinary destination against leaving a working opening available to the soldier. Keep exposure, recovery, expected delay and the risk of losing activity visible on both sides. Preserve urgent reactions, mission permissions and release checks. Require examples where continuing retains participation and where moving from exposure or to a usable rise still wins.
