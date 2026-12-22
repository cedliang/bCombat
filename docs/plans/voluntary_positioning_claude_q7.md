# Unified voluntary positioning

[Moving between positions](../decision_roadmap.md#moving-between-positions) · Independent playable prototype · 22 December 2026 · Base `3266f6e` (`codex/fluidity_cover_playtest`) · Work `codex/voluntary_positioning_claude_q7`

Contributor delivery. The coordinator keeps integration, the roadmap and the workpad. Nothing here is merged or released.

## Decision and scope

**Problem.** The maintainer sees soldiers sit out fights behind blind fences. On the parent a held soldier can move to another opening only if his first landing fell inside the 6–8 m formation circle, only to a low hard object within 10 m of where he stands, at most twice, with a six-second travel limit. A free soldier behind the same fence has no such option at all. Halt, chase and initiative decide in a fixed maintenance order, so an earlier caller can take the task slot before a better position is considered.

**Outcome that would justify the change.** In a blind position with a recent personal sighting and a sheltered route to an opening 25–35 m away, the soldier chooses that position, regains personal sight and fires from screened ground, and moves again when the angle closes. A soldier who already sees and can fire keeps his place. A free soldier in a halted or waypointless squad behind the same fence can make the same choice. Orders, mission locks, fire permissions, player control, Contact Cover's opt-in and the fast reactive responses are unchanged.

**Unchanged.** Incoming-fire, hit and smoke reactions and their priorities; CEH editable routes; native ATTACK handling at hold start; movement fluidity; the 80 m cohesion release; player-led rules; Contact Cover and its default; release rules and their order.

## Evidence before implementation

- **Confirmed in code at `3266f6e`.** `cover_claim_move` (`lib/owner.sqf`) only creates the transfer record ("episode") for a first claim whose destination lies inside `leash_area "hold"`. A new emergency claim from an existing hold deletes it and never recreates it. The search in `position_moves` uses `min(cover radius, 10 m)`, a candidate must lie inside the original circle, at most 16 nearest objects and one protection-scored point per object reach the low-hard filter. `task_move_to_cover` caps transfer travel at `time + 6`. `bcombat_position_limit = 2`. `position_value` charges 0.35 per metre and has no notion of time to benefit. Free soldiers reach `initiative_try` only through the ordinary lull, where a member in formation cannot shift and nothing searches beyond 6 m. A waypointless leader that takes incoming-fire cover gets no hold ("nothing to return to"), so it can never use a transfer.
- **Confirmed in the parent's observation archive** (`cover_chase_observations_3266f6e.zip`, SHA-256 `298beb61…448e`). In 16 small waypointless fights, 69/200 incoming-fire holds had the record; 80 of 177 incoming starts in the follow-up began from an existing hold and 31 fell outside the circle. 58 comparisons, 42 searches, five with any destination, one transfer. A shadow query found a candidate on 10/59 checks inside the original area and 20/59 within 10 m of the soldier. Among held samples, 2 s quiet (112/263) and a usable personal sighting (51/112) were the next largest losses. Half the RED held samples were native ATTACK.
- **Hypothesis.** Most of the inactivity comes from permission and search scope, not from the score. Widening the scope alone would surface candidates; a time-based value is needed so that distant positions compete without letting distance or sheltered metres pay for themselves.

## Proposed change

### One comparison, one scale

A **fighting-position review** reads one perceived situation per opportunity: focus, raw knowledge with source and age, perceived point, suppression, disposition, current eye line and muzzle, stance, the hold or free state, the obligation record and remaining time. Alternatives are scored in the existing marginal engagement points of `opening_choice` and `cover_expiry_choice` (15 for a working opening over the next opportunity):

| Alternative | Value |
| --- | --- |
| Continue here | 15 with a clear eye line to the estimate; a recent personal view with an open muzzle keeps up to 10 points of commitment |
| Recover | `level · (0.4 − 0.2 · bold)` (existing) |
| Rise, lean, right edge | Existing `opening_choice` values |
| Resume duty | Existing resume value |
| Move to a fighting position | Time-based value below |

**Position value as implemented.** A trip is a delayed look that keeps its view. Travel time `t = start + d / 3.2 m/s + 1 s settle`, where `start` is the measured time to get going from the current stance (5 s prone, 1 s crouched, 0 standing; VR: about 5 s from prone, then 3 m/s in COMBAT). Relevance at arrival `q = 1 − (age + t) / 60` (`bcombat_position_relevance`, as long as a Halt hold counts the threat live). Share of the window left `s = 1 − t / 60` (`bcombat_position_window`). Value = `15 · q · s` + recovery − 2 switch − 4·(3 − screened torso points at the firing stance)/3 − 0.6·exposed crossing metres·(1 + level/25) − 1 standing − 3 if the point 0.9 m short loses screen or opening − 14 for reversing within 25 s − 0.04 per metre beyond 10 m − 0.08 per metre of drift beyond 20 m from the obligation origin. Recovery is the price `opening_choice` gives staying put, times the sheltered share of the walk, so it can never exceed staying put. Sheltered metres earn nothing, so distance never pays for itself. The value depends only on the trip and the soldier's state, never on the search radius.

Three choices departed from the first draft after the first live runs:

- **30 s horizon replaced.** With `q` and `s` both over the 30 s fire memory, a 29 m sheltered trip scored about +1 at age 8 and lost to recovery at any suppression. A rise is one look, priced over the memory that permits firing at a remembered point. A position keeps its view after that permission lapses. Knowledge relevance (60 s) is now separate from fire permission, and the fire memory is unchanged.
- **Crossing price raised from 0.32 to 0.6 per exposed metre.** At 0.32 a 12 m walk in full view cost 3.8, less than one standing rise that gives up its whole screen (9). An exposed shortcut then beat a sheltered 30 m route whenever nobody was shooting.
- **Stance start priced in.** The first live free trip stood up from prone for 5 s, walked 29 m at 3 m/s and timed out on the 15.6 s deadline at the barrier. The travel deadline is now `6 + d / 2.2` s within the obligation cap.

**Landing commitment.** The first benchmark showed soldiers landing after a 27 m walk, re-pricing the standing rise over the 30 s memory, and staying blind. The trip already paid for that look. The first review after landing now takes the pose the trip chose, once, if that pose still sees the same point. A closed angle or a moved sighting goes back to the ordinary comparison (`episode "committed"` records which).

Three more defects came out of the second benchmark (`ab1-65cdb70372a5`) and a repeated VR test. They are fixed in `7d70665`, and the third run's prone landings in `05974dd`:

- **Held landings were released on arrival.** Every held trip reached its spot and was released in the same frame with "threat lost". The emergency hold remembers a threat for 10 s (`bcombat_cover_threat_lost_age`). The walk had already aged the soldier's knowledge past that before the look he walked for could run. A landing now keeps the trip's threat current for `bcombat_position_look` (5 s). A committed look gets another 5 s from its start. After that the usual rule applies. A refused look gets no extra time. Free soldiers were not affected because Halt remembers a threat for 60 s.
- **The fire task re-priced the committed look.** The landing chose "Up", but `opening_probe` asked the ordinary `opening_choice` again before raising. With a sighting about 19 s old, that refused. `peek_clear` then put the soldier back on the ground: in about half of V4 runs he went prone at the barrier. A committed plan now carries a flag, and the probe checks only that the planned pose still sees the point. If the planned pose is blind from the actual landing spot, the look takes the lowest pose that sees instead. The third benchmark still showed held YELLOW soldiers going prone: the probe had checked the raw engine estimate and its age, not the sighting the trip was priced on. Since `05974dd` a committed look aims at the plan's point and checks only geometry: the planned pose's muzzle is clear and its eye sees the point, or the lean is permitted and intact. The fourth benchmark then showed soldiers standing at the barrier for only about 1.5 s. An unengaged look ends 2 s after it starts, which was too short for the engine to spot an enemy 80 m away. Since `fab1668` a committed look keeps its pose for `bcombat_position_look` (5 s). That is the same window in which the landing keeps its threat current. Every abort of an ordinary look still applies.
- **The engine route sometimes strays.** In the first YELLOW scenario, two lanes walked 25–40 m south into the open instead of along the wall. That reproduced in both runs, and the trip timed out. The engine planned the route. bCombat issued one `doMove` to the right spot. bCombat cannot see the native route. A trip whose body strays more than `bcombat_position_corridor` (5 m) from the straight line it was priced along now ends at once ("route diverted"). The group keeps that spot out of its next comparison for 15 s, as it already does for a failed `moveTo`. The cause of the detour is not confirmed. It happened only to trips issued about 2 s after the walls were created in the first scenario of a mission, so it may be a fixture artefact of fresh geometry.

**Search pruning.** The optimistic value of an unexposed, fully screened trip falls with distance. Search only out to the distance where that bound still beats the best alternative, capped by the cover horizon (`Cover Object Search Radius`, default 40 m; 0 disables the search). Shortlist up to 6 nearest and 10 most laterally displaced objects, up to three lee points per elongated object, and at most six finalists with ray checks. Record ray and time counts.

### Permission and obligation

- **Record on more holds.** Every outdoor cover hold of a non-player-led AI with a return duty gets the record. An emergency re-claim from a hold keeps the original origin and duty, starts fresh history and limits, and cannot clear the drift bound. Contact Cover holds keep their own rules.
- **Obligation leash replaces the formation circle.** A fixed circle around the origin (formation slot or own position at the first claim): the cover horizon for a waypointless AI-led group, 20 m under an active MOVE or other waypoint. The 80 m cohesion and leader-moved-off releases still apply.
- **More transfers.** Up to four voluntary transfers per record, a travel deadline of `6 + d / 2.2` s within the original cap. At each arrival the leader-gap baseline is the distance to where the anchor stood when the obligation began, so the soldier's own walk never reads as the leader moving off.
- **Free soldiers.** In a halted AI-led squad (Halt's own permission and setting) or a waypointless AI-led leader standing free, a blind soldier with a usable personal fix gets the same review before chase and Halt in the maintenance pass. A position trip starts a cover task with trigger `position` from a free state. Its hold anchors to the formation leader, or to the soldier himself when he leads.
- **Hard gates kept.** Initiative and Reactive Cover settings, Halt Cover for the free review, `can_move_to_cover`, `may_raise_in_cover` (held) or the free equivalent, fire permission, detail range, mission speed and posture locks, `PATH/MOVE/COVER/AUTOCOMBAT/SUPPRESSION` features, player-led exclusion, owner admission at initiative priority and revalidation at launch.
- **Contact Cover off.** Members of a moving formation without a hold receive nothing new. The free review requires a halted squad or a waypointless leader; transfers require an existing hold.

| Situation | Expected result | Reason |
| --- | --- | --- |
| Blind behind a tall wall, fresh personal fix, opening 30 m along a sheltered wall | Moves to the opening, regains sight, fires screened | Positive time value; no other option above zero |
| Same with the fix 25 s old | Stays or recovers | Confidence at arrival near zero |
| Same, already seeing and firing | Continues | Continue 15 beats any trip |
| Sheltered 28 m route versus an exposed 12 m crossing | The higher value; crossing exposure decides | Common exposure and time terms |
| Free soldier in a halted waypointless squad behind the same wall | Same review, same choice | Same situation, same scale |
| Player-led, hold fire, PATH lock, initiative off, cover radius 0 | No trip | Hard permission |
| Waypoint edit during travel | Route edit wins, transfer abandoned | Existing launch and travel checks |

**Ownership.** No new issuer. The executor remains `task_move_to_cover` with trigger `position` at initiative priority, its single movement claim, hop or native travel, STOP and `task_rejoin`. Release, locality loss and scope exit clear the record with the hold (`owner_release`). The free start uses the existing admission. See [command ownership](../command_ownership.md).

**Rejected alternatives.** A per-metre-only score (parent) cannot represent time to benefit. A wider circle around the *current* position would let the leash creep on every landing. Reading the opponent's true position to score openings is forbidden.

## Implementation and verification

| Step | Functions or files | Check and expected outcome |
| --- | --- | --- |
| Value and search | `lib/position.sqf` | Deterministic ranking test: monotone in distance, no shelter refund, stable across search radius, decays with age at arrival |
| Record and leash | `lib/owner.sqf`, `lib/task.sqf` | Record on emergency re-claims and outside the old circle; drift bound fixed at origin |
| Free review | `lib/initiative.sqf`, `lib/maintenance.sqf`, `lib/position.sqf` | Free soldier behind the wall moves; permissions excluded |
| Travel limits | `lib/task.sqf` | Long sheltered trip completes within the cap |
| Landing and route | `lib/task.sqf`, `lib/initiative.sqf`, `lib/owner.sqf` | `test_voluntary_position` V4 (actual sight from the landing), V7 (look keeps the threat, then lets it go), V8 (a forced 8 m detour ends the trip and bans the spot) |
| Scenes | `bench_voluntary_position.sqf` | Far opening, held, blind, sheltered vs exposed, working, angle closing, edit, lost, opposed duel; YELLOW, RED, conservative and disabled |

Revise or abandon if, against the exact parent, the far-opening and free lanes do not gain screened personal sight and fire, the blind and working controls start moving, or the waypointless team fight shows more exposure, idle time or stragglers without more participation.

## Results and handoff

**State.** Playable prototype, automated evidence only. No human playtest has run. Final gameplay code `fab1668`; parent `3266f6e`. The final A/B (`ab1-bc1ce8a6a307`) mounted one fixture mission (SHA-256 `dae37ddc…`) on both builds; head PBO `f6b3c748…`, parent PBO `4ffeca52…`. The playtest ZIP, viewer and evidence archive are outside Git (see the handoff).

**Automated checks on `fab1668`.** HEMTT check and build and the self-test pass. The focused VR set (`test_voluntary_position` V1–V8, opening, initiative, successive cover, reassessment, lean, fire pause) passes twice. The full dedicated server plus HC suite ran 86/87, with `test_hc_locality` passing and no script errors. `test_attack_cover` K1 failed. In isolation it then passed 7 of 10 copies; the parent passed 8 of 10 under the same command, and both failed on K1.

Earlier full runs left two other flaky tests:

- `test_hc_locality` failed its expiry-transfer progress check (49 m in 10 s) in the runs on `5255409` and `05974dd`, and 1 of 4 isolated copies. The parent fails the same check (2 of 4) under the same load.
- `test_fire_bearing` failed once on `05974dd`: no Suppressed event arrived for its spawned round, and its later assertions raised 111 script errors. It passed 4 of 4 in isolation, and this change does not touch that path.

**Benchmark.** `bench_voluntary_position` has nine lanes and four scenarios: YELLOW, RED, a conservative control (parent-like horizons, 0.32 per exposed metre, two trips) and a disabled control (no trips). Each scenario ran three repeats against the parent. The A/A control (`ab1-1a042d9eea3b`, `05974dd` against itself, two repeats) measures noise. All runs were healthy, and the parent made no trip in any lane. Soldier-trials on `fab1668` reaching each stage (three per cell; arrived / useful view from the landing / fired afterwards):

| Lane | RED | YELLOW | Conservative |
| --- | --- | --- | --- |
| far (free, sheltered 27 m) | 2 / 2 / 2 | 3 / 2 / 2 | 1 / 1 / 1 |
| shortcut (sheltered 27 m vs exposed 9–11 m) | 1 / 1 / 1 | 3 / 2 / 2, all sheltered | 2 / 0 / 0 |
| closing (angle closes on landing) | 3 / 1 / 1 | 3 / 0 / 0 | not chosen |
| held (from an incoming-fire hold) | 2 / 1 / 1 | 2 / 1 / 1 | not chosen |
| duel (armed opponent, damage) | 2 / 2 / 2 | 3 / 2 / 2 | not chosen |
| blind, working | no trip | no trip | no trip |
| lost (enemy dies 1 s after the walls appear) | no trip | no trip | 2 issued, abandoned |
| edit (new waypoint at 4.5 s) | 1 issued, abandoned, followed the waypoint | 2, same | 1, same |
| disabled scenario | — | no trip in any lane | — |

Of 38 trip legs, 29 reached a hold, 6 ended on "opening or duty lost" (edit and lost lanes, as intended) and 3 on "route diverted".

The diverted legs:

- All three came in the first scenario of a server, two of them issued about 2 s after the walls appeared.
- The body walked south while the engine's planned destination was the right spot.
- The third was the 14 m exposed spot, chosen after the sheltered one had been banned. It strayed the same way.

Search cost was at most 1–3 ms per review.

On `05974dd` (`ab1-7c94e2eb56e6`, before the 5 s look) YELLOW arrived but rarely saw: far 2 / 0 / 0, closing 2 / 0 / 0, duel 3 / 0 / 0, held not chosen. The frame trace showed why. A landed soldier stood for about 1.5 s and crouched again before the engine spotted the enemy 80 m away. In RED, sight usually came later, when native ATTACK walked him past the barrier's end. The longer committed look is the main difference between the two runs.

**For.**

- Trips were chosen in the far, shortcut, closing, held and duel lanes in both modes. None was chosen in the blind or working lanes, or anywhere in the disabled scenario.
- On the defaults the shortcut lane took the sheltered 27 m route in all six YELLOW and RED trips on `05974dd` and in all three YELLOW first trips on `fab1668`. The conservative control, which prices an exposed metre at 0.32, took the 9–11 m crossing.
- With the 5 s look, YELLOW soldiers who landed regained sight and fired in the far, shortcut and duel lanes (2 of 3 each). On `05974dd` they had in none.
- RED closing lanes made second trips, and the edit lanes obeyed the new waypoint.
- Pooled over the five trip lanes (`fab1668` against the parent):
  - YELLOW blind-idle time fell from 0.80 to 0.59 and exposure from 0.20 to 0.06; hits rose from 7.2 to 8.2.
  - RED blind-idle fell from 0.52 to 0.42; hits rose from 6.5 to 8.3.
- In the field benchmark (`bench_lull` on `05974dd`, waypointless teams, six trials):
  - Idle time fell in YELLOW for both sides (0.42 → 0.33 and 0.57 → 0.47) and on the RED east side (0.43 → 0.30).
  - The longest lull fell in YELLOW (23 → 16 s and 32 → 21 s).
  - West's shots rose in YELLOW (30.6 → 42.6).
- Run `ab1-9147327c1f67` (`5255409`) checked the Halt and hold benchmarks. Halt openings showed less exposure (0.052 → 0.012), more fully screened time (0.885 → 0.928) and more time screened with a usable sighting (0.228 → 0.262). Progress towards the opponent fell by 0.57 m.

**Against.**

- **Small samples.** Fight outcomes in three-trial cells are within A/A noise. The disabled control moved by up to 7 hits between builds without any trip. The trip funnel is established; better fighting is suggestive, not proven.
- **Duel deaths.** Across the four runs RED soldiers who made a duel trip died in 5 of 13 trials, against 1 of 9 on the parent. YELLOW soldiers died in none of 13, against 3 of 9. Soldiers who made a duel trip hit the opponent in 5 of 26 trials, with 1–5 hits each. The parent's soldiers never hit him in 18.
  - One RED death followed a diverted route (crossing exposure 0.49).
  - The others came 15–20 s after landing at the opening the opponent covers.
  - The value prices the walk and the screen at the firing stance. It has no term for an opening the perceived opponent already watches.
- **Standing exposure.** The committed look now stands for up to 5 s instead of about 1.5 s. A second, unseen enemy gets longer to fire. This is not measured.
- **The field outcome is mixed (`05974dd`).**
  - Exposure rose wherever idle time fell (YELLOW 0.56 → 0.69 and 0.45 → 0.56; RED east 0.50 → 0.63).
  - In `vanilla_180m_damage` the bCombat side idled more (0.51 → 0.61), with a longer longest lull (22 → 40 s). It was less exposed (0.43 → 0.34) and lost fewer soldiers (2.67 → 3.17 alive).
  - That scenario has no A/A. Its unchanged vanilla side moved by 45 → 26 shots, so its noise is large.
  - The field benchmark has not been rerun on `fab1668`.
- **Stranded after a short shift (pre-existing, possibly more frequent).** After an emergency hold is released, the ordinary initiative peek shift can end about 1.5 m short of the wall's end. The peek executor then releases without a hand-back, and the soldier stays blind with no command for the rest of the trial. The parent showed this once (RED, `ab1-9147327c1f67`). The head showed it four times, three of them in the disabled control's held lane. The shift code is unchanged. The held review runs with trips disabled on both builds. On the head that review reads the soldier's own dated sighting, so it may alter the initiative state that follows. Not diagnosed.
- **Earlier cover hold release.** In `squad_gap_during_travel` (`5255409`) the cover hold released 1.7 s earlier (7.4 → 5.7 s) with an unchanged rejoin. This probably comes from the leader-gap baseline on inherited records. Not reviewed further.

**Paths left separate in this phase.**

- Halt's protective move for a soldier in the open runs before the free review and is not scored against positions.
- Chase is not a scored rival.
- A rise that wins the free review is left to the ordinary initiative lull.
- Contact Cover holds keep their own rules.
- Buildings are not searched.
- With Contact Cover off, a moving formation without a hold gets nothing new.
- The held review, but not trips, still runs when the trip limit is 0.

**Recommended next.**

- A human playtest of the far, shortcut, covered-opening and ordinary-fight scenes in both modes (see the handoff's PLAYTEST.md).
- A charge for openings the perceived opponent covers.
- A diagnosis of the short-shift stranding.
- The field benchmark on `fab1668` with an A/A.
