# Native ATTACK and individual movement authority

[Research queue](README.md) · [Replay and readers](probes/attack_authority_claude/README.md) · 21 December 2026 · gameplay `ceb886e` (`addons/` identical to `7094277`) · Arma 3 2.22.154089 Stable Linux x64 · CBA 3.20.0.261124 · research contribution, branch `codex/attack_authority_claude`

## Answer

**Yes, by lending the soldier's movement to bCombat for the moments it needs it, not by removing ATTACK.** ATTACK is the engine's engagement driver. Without a waypoint it is the only thing that brings a squad into the fight, and suppressing it cut fire by 44 % and kills on both sides ([section 2](#2-what-attack-contributes)). Its interference with bCombat is narrow and physical. It is already the soldier's command at 27 % of cover claims. A `moveTo` issued beside it reached cover in 8 of 45 claims, and it pulled soldiers out of 24 of 224 holds ([section 3](#3-where-attack-meets-a-bcombat-decision)).

Only one lever ends an established ATTACK: unit combat mode BLUE, for as little as one frame. The soldier keeps his knowledge and fire, and the engine starts a new ATTACK by itself 13–30 s later ([section 4](#4-what-ends-prevents-or-starts-attack)). The experimental lease uses it at bCombat's cover travel, together with a same-frame `doMove`, and over bCombat-owned holds, never in player-led squads. In 54 encounter sites it cut displaced holds from 24 of 224 to 1 of 189 and raised arrival under ATTACK from 46 % to 71 %. No combat difference from the pinned build was resolved ([section 5](#5-encounters-attack-kept-suppressed-or-lent-to-bcombat)). The benchmarks agree on the intended effect.

The lease is ready for playtest on `codex/attack_authority_claude_lease` ([section 6](#6-recommended-direction)), not for `master`:
- The combat cost is not excluded: east killed −0.35 (−0.89 to +0.19).
- Idle time rose slightly in one benchmark.
- The engine's choice between burying and accepting a `doMove` is unexplained, and the branch that yields to a buried Move is untested.
- Multiplayer, Headless Client, Zeus and radio behaviour need human checks.

The lease also changes combat mode, which the charter does not cover. That needs the maintainer's word ([section 7](#7-rules-and-assumptions-to-reconsider)).

## Findings

1. **Where it comes from.** In YELLOW, ATTACK behaves as the leader's assignment to subordinates, gated by `enableAttack`. With it off, no soldier attacked in any arm. In RED, leaders attack on their own, and `enableAttack false` does not stop soldiers who are under fire. On the loaded build, 94 % of onsets followed no bCombat target command, and exchanging fire predicted RED ATTACK site by site. bCombat raises ATTACK only indirectly, by producing firefights ([section 1](#1-where-attack-comes-from)).
2. **What it contributes.** ATTACK supplies engagement without a movement order, fire volume, lethality on both sides, and dispersion. Without a waypoint, suppressing it took loaded YELLOW squads from 200 shots and 1.31 east killed per site to 46 shots and none. Natively, squads went silent. With a MOVE waypoint, the waypoint does the work ([section 2](#2-what-attack-contributes)).
3. **Where it interferes.** Not at the decision or permission stage: all 454 requests launched. Not by starting mid-move either: 0–3 onsets per arm. It interferes in three places ([section 3](#3-where-attack-meets-a-bcombat-decision)):
   - It is already present at 27 % of claims. A walked leg then goes out as `moveTo` beside it, and 8 of the 45 claims that used one arrived.
   - It runs over 46 of 224 holds, for a median 10.3 s, unreleased. That is the cause of all 24 displaced holds.
   - In 46 claims Arma reported the cover point as the destination while the ATTACK moved the soldier elsewhere. The command looked right while the body diverged.
4. **What ends it.** Only unit combat mode BLUE ends an established ATTACK. Group `enableAttack false`, unit YELLOW, GREEN or WHITE, feature locks, `doStop`, `doFollow`, `commandStop`, `doTarget objNull`, `doMove` and `moveTo` all failed within 9 s. A one-frame pulse:
   - ends the ATTACK in the same frame
   - keeps knowledge and the attack target, and fire continues
   - makes any buried command current
   - lets the engine resume ATTACK 13–30 s later ([section 4](#4-what-ends-prevents-or-starts-attack))
5. **Removing or lending it** ([section 5](#5-encounters-attack-kept-suppressed-or-lent-to-bcombat)):
   - Suppressing ATTACK cost 78 shots, 0.57 east killed and 0.94 west killed per site.
   - Releasing only at travel moved the ATTACK into the holds (33 displaced).
   - Releasing over whole moves raised "order replaced" losses to 14 %.
   - Releasing at travel and over holds (the lease) removed displacement, kept the ATTACK share, and resolved no combat difference.
6. **Direction.** Keep ATTACK and adopt the lease as the executor of decisions the utility has already made. Score ATTACK's engagement as an option in the one utility instead of overriding it by rule. Retire the `moveTo`-beside-ATTACK path where the lease applies ([section 6](#6-recommended-direction)).
7. **Not settled** ([sections 8](#8-next-implementation-or-experiment) and [10](#10-limits-and-contrary-evidence)):
   - the lease's combat cost in RED without a waypoint
   - what makes the engine bury a `doMove`
   - the untested buried-Move yield
   - HC locality, Zeus, radio calls and other human checks

## Scope, baseline and method

**Question.** Can bCombat obtain reliable individual tactical movement authority while keeping what native ATTACK contributes? The study separates where ATTACK comes from, what it adds, where it interferes with a bCombat decision, and which engine mechanisms end, prevent or start it. It then compares candidate interventions in damage-enabled encounters.

**Builds.** Gameplay `ceb886e9e97ce8be49ad704b229d7687ddd8e11e` (`origin/codex/cover_reassessment`), verified with `git diff --quiet 7094277 HEAD -- addons`. Mounted PBO `bcombat_main.pbo` SHA-256 `8fd7c1d42aa46dc74c8117f7fb223bb758ee6215247c795cb234f6be9d53fa94`, built by the harness from that commit with HEMTT 1.22.0. Engine binary `arma3server_x64` SHA-256 `b2a98f1e249f5027e889eb3f73cf017f9a2ff3d6c83c0bc1ed0baf5ee6ac78b0`, copied from the seeded test volume. Native arms run without CBA or bCombat. Every loaded arm forces full bCombat detail without a player body (`bcombat_degradation_distance`, `bcombat_danger_max_distance`, `bcombat_player_positions_until` = −1), as the benchmarks do.

**Harness.** The shared research runner ([run.py](probes/run.py)), one dedicated server per mission, no Headless Client, VR terrain, nine sites 3 km apart per mission. Every mission passed the harness verdict with zero RPT script errors. Probe sources, readers and the reproduction guide are in [probes/attack_authority_claude](probes/attack_authority_claude/README.md). Logs stay in the ignored `tmp/attack_authority_claude/` and in the evidence archive ([Evidence](#evidence-and-reproduction)).

**Interventions are experimental controls.** The commission authorised controls outside the production charter: group `enableAttack`, disabling engine AI features, and suppressing autonomous ATTACK. All of them were applied from the mission, on the pinned build, to west soldiers only. The exception is the `proto` arm, which runs the experimental lease build with no mission intervention. Nothing here is approval for equivalent production behaviour. Observers use ground truth (exposure lines, kills, positions). No soldier's decision does.

**The pulse.** The intervention that recurs below sets a soldier's unit combat mode to BLUE for one frame and restores its previous unit combat mode on the next frame (`AA_pulse` in [aa_common.sqf](probes/attack_authority_claude/aa_common.sqf)). It is a diagnostic tool, named here for brevity.

## 1. Where ATTACK comes from

**Fixture** ([aa_incid.sqf](probes/attack_authority_claude/aa_incid.sqf), the `bench_attack` layout). A six-man AI-led west squad (team leader, autorifleman, four riflemen) stands in a line. Seven low barriers and two wall pieces are scattered over the 150 m to a four-man east team, YELLOW, PATH disabled, behind low barriers. Both sides know each other's leader at level 2 at the start. Everyone is invulnerable, so each arm keeps the same actors for 90 s. Nine conditions rotate over the nine sites with the cycle number: west combat mode × `enableAttack` × a MOVE waypoint 300 m north through the east post, plus an AWARE lock (AUTOCOMBAT disabled). Samples every 0.5 s. ATTACK means `currentCommand` in `ATTACK`, `ATTACKFIRE` or `ATTACK AND FIRE`.

<!-- table:incidence -->
| Condition | native | detail | noReveal | excluded | detail:notgt |
| --- | ---: | ---: | ---: | ---: | ---: |
| YELLOW, enableAttack on, no waypoint | 0.48 / 0.00 (4/5, fire 2) | 0.44 / 0.00 (8/8, fire 6) | 0.45 / 0.00 (3/3, fire 2) | 0.32 / 0.00 (4/5, fire 4) | 0.47 / 0.00 (3/3, fire 2) |
| YELLOW, enableAttack on, MOVE waypoint | 0.42 / 0.00 (4/5, fire 5) | 0.47 / 0.00 (7/8, fire 8) | 0.27 / 0.00 (1/3, fire 1) | 0.68 / 0.00 (5/5, fire 5) | 0.51 / 0.00 (3/3, fire 3) |
| YELLOW, enableAttack off, no waypoint | 0.00 / 0.00 (0/5, fire 0) | 0.00 / 0.00 (0/8, fire 1) | 0.00 / 0.00 (0/3, fire 1) | 0.00 / 0.00 (0/5, fire 2) | 0.00 / 0.00 (0/3, fire 1) |
| YELLOW, enableAttack off, MOVE waypoint | 0.00 / 0.00 (0/5, fire 5) | 0.00 / 0.00 (0/8, fire 6) | 0.00 / 0.00 (0/3, fire 2) | 0.00 / 0.00 (0/5, fire 3) | 0.00 / 0.00 (0/3, fire 3) |
| RED, enableAttack on, no waypoint | 0.60 / 0.89 (5/5, fire 4) | 0.63 / 0.81 (8/8, fire 6) | 0.36 / 0.85 (3/3, fire 1) | 0.39 / 0.83 (5/5, fire 4) | 0.56 / 0.54 (2/3, fire 2) |
| RED, enableAttack on, no waypoint, AWARE lock | 0.17 / 0.83 (5/5, fire 5) | 0.61 / 0.68 (8/8, fire 7) | 0.26 / 0.81 (3/3, fire 2) | 0.11 / 0.55 (4/5, fire 4) | 0.68 / 0.90 (3/3, fire 3) |
| RED, enableAttack on, MOVE waypoint | 0.64 / 0.91 (5/5, fire 3) | 0.62 / 0.49 (8/8, fire 6) | 0.30 / 0.21 (2/3, fire 2) | 0.46 / 0.73 (4/5, fire 5) | 0.64 / 0.85 (3/3, fire 2) |
| RED, enableAttack off, no waypoint | 0.00 / 0.00 (0/5, fire 0) | 0.27 / 0.21 (3/8, fire 3) | 0.00 / 0.00 (0/3, fire 0) | 0.00 / 0.00 (0/5, fire 0) | 0.28 / 0.22 (1/3, fire 1) |
| RED, enableAttack off, MOVE waypoint | 0.01 / 0.07 (2/5, fire 4) | 0.28 / 0.21 (7/8, fire 8) | 0.20 / 0.28 (2/3, fire 2) | 0.02 / 0.14 (4/5, fire 4) | 0.25 / 0.23 (3/3, fire 3) |

Cells: subordinate / leader share of samples in ATTACK, (sites with any ATTACK / sites, sites where the west squad fired).
<!-- /table -->

`noReveal` loads bCombat with `bcombat_allow_reveal = false`. bCombat's reveal never raised knowledge in this fixture (zero logged raises in every loaded run), so `noReveal` is in effect a second sample of `detail`. `detail:notgt` lets the fire task's engage step see a zero targeting distance, so it issues no `doTarget`. `excluded` loads bCombat with `bcombat_allowed_sides = [civilian]`: the danger FSM override is present but no soldier is processed.

- **YELLOW: ATTACK behaves as the leader's assignment, gated by `enableAttack`.** With `enableAttack false` no soldier attacked at any YELLOW site in any arm, with or without bCombat. With it on, subordinates attacked and the leader never did.
- **RED: leaders attack on their own, and `enableAttack false` is not a reliable off switch.** Native RED leaders spent 0.8–0.9 of the window in ATTACK with `enableAttack` on. Natively, `false` removed ATTACK while contact stayed quiet (one of six sites, leader only). In the [first fixture](probes/attack_authority_claude/aa_incid_v1.sqf), where a RED east team opened fire at 120 m, native RED squads with `enableAttack false` still attacked at five of six sites (subordinates 0.17–0.45 of samples, leaders 0.26–0.70, `attackEnabled` confirmed false at the end). With bCombat loaded, ATTACK appeared at RED `enableAttack false` sites in the second fixture too.
- **ATTACK does not need COMBAT behaviour.** Under the AWARE lock, behaviour read AWARE in every sample of every arm, and native leaders still spent 0.81 of the window in ATTACK.
- **Most onsets follow no bCombat target command, and fire contact predicts RED ATTACK.** On the loaded build, 304 of 325 ATTACK onsets (94 %) followed none of these on that soldier in the 2 s before ([decomp.py](probes/attack_authority_claude/decomp.py)): a fire-task engage step, a reveal that raised knowledge, a suppressive burst, an initiative hand-back. No engage step turned the soldier's command into ATTACK inside its own call. Removing the engage step's `doTarget` (`detail:notgt`) did not lower ATTACK. The danger FSM override alone (`excluded`) left incidence at the native level. In RED with `enableAttack false` and no waypoint, ATTACK appeared at exactly the sites where the squad exchanged fire: on the loaded build at 4 of 11 such site runs, each with 88–143 west shots and hits taken, and at none of the 13 native, `excluded` and `noReveal` site runs, where nobody fired. Contact, not a bCombat command, starts RED ATTACK. bCombat raises it indirectly, by bringing soldiers into firefights.
- **Single commands in isolation** ([induction probe](probes/attack_authority_claude/aa_mech.sqf), one subordinate, 6 s after reveal, one run each): in RED at 220 m, `doFire` started ATTACK on that soldier within 2 s and `doTarget` after 13 s; `doWatch`, `commandTarget`, `suppressFor`, `reveal` + `doWatch` position did not. `doSuppressiveFire` produced the command `Suppress`. In YELLOW, at 220 m or 90 m, none of them started ATTACK.
- **Prevention before contact** was weakly measured: untreated subordinates attacked at only one of two control sites in that probe. A prior `doStop` on every subordinate kept ATTACK away at all three treated sites. Unit YELLOW, GREEN, WHITE and BLUE, disabling TARGET with AUTOTARGET, AWARE with AUTOCOMBAT off, a `doWatch` position and `moveTo` also showed none, which the low control rate cannot distinguish from chance. `doMove`, `forceSpeed 0`, disabling COVER or FSM, and treating only the leader (YELLOW or TARGET off) did not prevent subordinate ATTACK. TARGET off also cut all fire to zero.

## 2. What ATTACK contributes

ATTACK is how an AI soldier closes on and fights a contact that no order points him at. The evidence comes from the encounters of [section 5](#5-encounters-attack-kept-suppressed-or-lent-to-bcombat), comparing each arm with its own ATTACK-suppressed control (`noatk` pulses any west soldier seen in ATTACK on any frame and sets `enableAttack false`).

- **Engagement without a movement order.** With no waypoint, ATTACK is the only thing that brings a squad into the fight. Natively, suppressing it took YELLOW squads from 49 shots and 0.89 east killed per site to none at all, and RED squads from 31 shots and 1.33 killed to 3 shots and none killed (nine sites each). With bCombat loaded, YELLOW squads without a waypoint went from 200 shots and 1.31 killed to 46 shots and none killed.
- **Fire volume and lethality, on both sides.** Over all conditions, suppression cut loaded west fire by 78 shots per site (95 % interval −129 to −29), hits on the east by 2.3 (−3.7 to −0.9), east killed by 0.57 (−1.07 to −0.07) and west killed by 0.94 (−1.69 to −0.19). Natively it cut fire by 39 shots (−56 to −22). The changes in east killed (−0.44, −1.00 to +0.11) and in west killed (+0.31, −0.42 to +0.97) were not resolved. The soldiers ATTACK sends forward kill and get killed.
- **Dispersion and exposure.** ATTACK spreads the squad: the mean distance from subordinates to the leader fell from 39 m to 19 m with bCombat (from 37 m to 17 m natively) when it was suppressed. Exposure fell too (exposed share −0.05, exposed and stationary −0.03 with bCombat).
- **With a MOVE waypoint the waypoint does the work.** Natively, squads without ATTACK walked through the post and killed as many as with it (RED 3.22 against 2.89, YELLOW 3.00 against 2.89 east killed), while losing more men (RED 4.00 against 3.11, YELLOW 4.33 against 2.67).
- **Not protected observation.** The body hidden from every east eye while the soldier's own eye could see was under 1 % of exposure samples in every arm, natively and with bCombat, and under 3 % of shots came from such a position. This fixture cannot credit protected observation to ATTACK or to bCombat. What it does show is that ATTACK takes soldiers out of bCombat's cover holds ([section 3](#3-where-attack-meets-a-bcombat-decision)).

The engine resumes its attack by itself. After a pulse, ATTACK came back 13–30 s later on the same target with knowledge intact ([section 4](#4-what-ends-prevents-or-starts-attack)). After bCombat released a hold, the soldier was back in ATTACK within 20 s after 63 of the 224 holds on the pinned build.

## 3. Where ATTACK meets a bCombat decision

**Fixture** ([aa_fight.sqf](probes/attack_authority_claude/aa_fight.sqf)). The same layout with damage on both sides and a 300 s window (or until one side is gone at every site). Conditions: west YELLOW or RED, with a MOVE waypoint through the east post or with none. The east team stays YELLOW behind its barriers with PATH disabled. Exposure is the observer's best line from any living east soldier's eyes to the west soldier's eyes and aim point, once a second; `exposed` means the aim point is at least half visible.

Each bCombat cover claim by a west soldier is followed through six stages: chosen (the claim), permitted (launch), command issued (travel method), what Arma reported (`expectedDestination`), what the body did (within 2 m of the claimed point inside 30 s), and the tactical result (the hold that followed: displacement, ATTACK, release). The stage counts on the pinned build (`base`) and the interventions:

<!-- table:stages -->
| Stage | Measure | base | noatk | pulse | commit | lease | proto |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1. Chosen | cover requests | 454 | 471 | 398 | 432 | 380 | 388 |
|  | … with ATTACK as the soldier's command | 121 | 0 | 125 | 0 | 106 | 86 |
| 2. Permitted | launched (claimed) | 454 | 471 | 397 | 421 | 379 | 385 |
| 3. Command issued | `doMove` | 253 | 377 | 315 | 337 | 298 | 301 |
|  | `moveTo` (beside the ATTACK) | 82 | 0 | 0 | 0 | 0 | 1 |
|  | direct hop | 265 | 267 | 224 | 226 | 198 | 215 |
|  | ATTACK ended first | 0 | 1 | 86 | 85 | 78 | 55 |
|  | nothing: a buried order surfaced | 0 | 0 | 0 | 0 | 0 | 0 |
| 4. Arma's report | `expectedDestination` named the point | 308 | 347 | 277 | 306 | 252 | 270 |
|  | … and the soldier did not arrive | 142 | 126 | 102 | 111 | 88 | 114 |
|  | … with ATTACK during the move | 46 | 0 | 8 | 0 | 4 | 7 |
| 5. Body | within 2 m of the point inside 30 s | 259 | 290 | 243 | 257 | 230 | 228 |
|  | ATTACK began during the move | 1 | 0 | 0 | 0 | 3 | 2 |
| 6. Tactical result | holds | 224 | 266 | 203 | 217 | 186 | 189 |
|  | ATTACK at the hold's start | 28 | 0 | 15 | 0 | 1 | 6 |
|  | ATTACK began during the hold | 18 | 0 | 41 | 0 | 0 | 1 |
|  | displaced > 3 m from the point | 24 | 0 | 33 | 0 | 0 | 1 |
|  | … with ATTACK during the hold | 24 | 0 | 33 | 0 | 0 | 1 |
|  | ATTACK within 20 s after the hold | 63 | 0 | 81 | 42 | 40 | 43 |

Why the holds ended (bCombat's release reason; `window` = still holding at the end of the run or 120 s):

| Reason | base | noatk | pulse | commit | lease | proto |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| threat lost | 68 | 97 | 62 | 62 | 65 | 63 |
| max hold reached | 46 | 95 | 49 | 80 | 42 | 50 |
| order resumed | 34 | 33 | 31 | 37 | 24 | 24 |
| covered | 20 | 5 | 10 | 4 | 7 | 6 |
| STOP replaced by MOVE | 10 | 6 | 3 | 11 | 10 | 3 |
| dead | 12 | 8 | 15 | 6 | 8 | 7 |
| anchor too far | 6 | 0 | 7 | 3 | 9 | 10 |
| window | 14 | 14 | 7 | 8 | 4 | 12 |
| other | 14 | 8 | 19 | 6 | 17 | 14 |

Arrivals by how the soldier travelled (arrived / claims; a hop can be followed by a walk):

| Travel | ATTACK at the claim | base | noatk | pulse | commit | lease | proto |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| hop only | yes | 29/40 | – | 34/38 | – | 24/29 | 24/33 |
| hop only | no | 61/79 | 64/94 | 30/44 | 53/84 | 39/52 | 38/51 |
| hop, then a walk | yes | 18/36 | – | 28/39 | – | 19/26 | 18/26 |
| hop, then a walk | no | 77/110 | 129/173 | 72/103 | 108/142 | 63/91 | 68/105 |
| `doMove` | yes | – | – | 19/48 | – | 27/51 | 13/27 |
| `doMove` | no | 66/144 | 97/204 | 60/125 | 96/195 | 58/130 | 67/143 |
| `moveTo` | yes | 8/45 | – | – | – | – | – |
<!-- /table -->

Reading the stages, and the commission's cases:

- **Before a cover request, and at permission.** ATTACK does not block the decision. On the pinned build all 454 requests launched. ATTACK was already the soldier's command at 121 of them (27 %).
- **Command issued.** For a soldier already in ATTACK, the pinned build sends the cover leg as `moveTo` beside the ATTACK (82 legs), because a `doMove` would be buried ([section 4](#4-what-ends-prevents-or-starts-attack)). In the 45 claims that used it, the soldier reached cover 8 times. A direct hop is hardly affected: 29 of 40 hop-only claims made under ATTACK arrived, against 61 of 79 without it. When the ATTACK is ended first (`pulse`, `lease`, `proto`), the walk goes out as a `doMove`. It then arrives as often as a `doMove` without ATTACK: 40–53 % against 46 %. A claim walked by `doMove` alone arrives within 30 s in under half of the cases in every arm, with or without ATTACK, so something besides ATTACK limits walking arrival.
- **Arma's report against the body (physical divergence).** In 142 claims on the pinned build, `expectedDestination` named the cover point but the soldier never arrived. ATTACK ran during the move in 46 of them: Arma reported the right destination while the ATTACK moved the soldier elsewhere. With the ATTACK released first, 4–8 such claims remained.
- **During a move.** ATTACK almost never starts mid-move: 0–3 onsets in each arm's several hundred moves. The interference during a move comes from an ATTACK the soldier already had at the claim.
- **During the hold.** 46 of 224 holds on the pinned build had ATTACK in them (28 from the start, 18 began during the hold). It lasted a median 10.3 s, and bCombat never released it. Every one of the 24 holds displaced by more than 3 m had ATTACK, and no hold without ATTACK was displaced. Releasing only at travel (`pulse`) made the holds worse, with 41 fresh onsets and 33 displaced holds: the engine's next ATTACK simply arrived during the hold. Releasing during the hold as well (`lease`, `proto`) removed this. One and seven holds had ATTACK, and 0 and 1 were displaced. In `proto`, six of the seven were released after a median 1.5 s (longest 4.6 s).
- **Hand-back and what resumes.** The engine took the soldier back into ATTACK within 20 s after 63 of 224 holds on the pinned build, and after 40–43 of about 190 with the lease. When bCombat lets go, what resumes is the ATTACK, not the formation.
- **How holds end.** Without ATTACK (`noatk`, `commit`) holds ran to their maximum far more often (95 and 80 times, against 46). With the lease the mix stays close to the pinned build. "Anchor too far" rose from 6 to 9–10; this is not explained.
- **Opening and return fire.** No engage step of bCombat's fire task turned the soldier's command into ATTACK inside its own call ([section 1](#1-where-attack-comes-from)). In RED, the exchange of fire itself brings the ATTACK.

## 4. What ends, prevents or starts ATTACK

**Fixture** ([aa_mech.sqf](probes/attack_authority_claude/aa_mech.sqf)). A four-man AI-led RED group, leader PATH-disabled, facing one harmless standing contact 90 m away (MOVE and FIREWEAPON disabled). The subject is the first subordinate seen in ATTACK on that contact for one second. Interventions are applied once, then observed for 18–30 s at 0.25 s. Native engine unless marked.

<!-- table:mechanisms -->
| Intervention on an established ATTACK | Runs | Ended within 9 s | ATTACK back (s after) | Shots in next 9 s | Knowledge kept |
| --- | ---: | ---: | --- | --- | ---: |
| `doMove` under ATTACK, then BLUE for one frame (`d_hidden_pulse`) (incl. bCombat) | 4 | 4 | 25.3, 24.3, -, 25.2 | 6, 16, 2, 7 | 4/4 |
| BLUE for one frame with a same-frame `doMove` 40 m away (`d_pulse_doMove_far`) (incl. bCombat) | 4 | 4 | -, 23.7, -, - | 11, 10, 5, 6 | 4/4 |
| BLUE for one frame, group YELLOW at +3 s (`d_pulse_grpYellow`) (incl. bCombat) | 4 | 4 | -, -, -, - | 5, 13, 9, 8 | 4/4 |
| BLUE for one frame, no command (30 s) (`d_pulse_stay`) (incl. bCombat) | 4 | 4 | 21.6, 22.2, 21.2, - | 9, 6, 7, 0 | 4/4 |
| BLUE for one frame with a same-frame `doMove` (`d_pulse_doMove`) (incl. bCombat) | 4 | 3 | 27.4, 29.8, 29.8 | 16, 5, 9, 15 | 4/4 |
| BLUE for one frame at every ATTACK onset for 30 s (`d_pulse_watch`) (incl. bCombat) | 3 (+1 unqualified) | 3 | -, -, - | 5, 4, 17 | 3/3 |
| unit mode BLUE for 9 s (`unit_blue`) | 3 | 3 | -, -, - | 0, 5, 7 | 3/3 |
| BLUE for one frame (`blue_pulse`) | 2 | 2 | -, - | 0, 7 | 2/2 |
| BLUE for one frame and `doFollow` (`blue_pulse_follow`) | 2 | 2 | -, - | 4, 8 | 2/2 |
| `doMove` under ATTACK, then BLUE for one frame (`c_hidden_pulse`) | 2 | 2 | 24.0, 19.1 | 9, 9 | 2/2 |
| unit mode BLUE for 3 s, no command (`c_hold3_stay`) | 2 | 2 | 16.0, 13.1 | 9, 17 | 2/2 |
| BLUE for one frame, `moveTo` at +1 s (`c_pulse_moveTo`) | 2 | 2 | 16.8, 23.7 | 14, 1 | 2/2 |
| BLUE for one frame, no command (30 s) (`c_pulse_stay`) | 2 | 2 | 13.7, 15.5 | 17, 9 | 2/2 |
| join a temporary group and back (`join_temp`) | 2 | 1 | - | 8, 9 | 0/2 |
| AWARE and `disableAI` AUTOCOMBAT (`aware`) | 2 | 0 | – | 15, 1 | 2/2 |
| `doMove` under ATTACK alone (`c_hidden_none`) | 2 | 0 | – | 15, 7 | 2/2 |
| nothing (control, 30 s) (`c_none_stay`) | 2 | 0 | – | 15, 0 | 2/2 |
| `doStop` before contact (`c_prior_none`) | 0 (+2 unqualified) | 0 | – |  | 0/0 |
| `doStop` before contact, then BLUE for one frame (`c_prior_pulse`) | 0 (+2 unqualified) | 0 | – |  | 0/0 |
| unit mode WHITE for one frame (`c_white_pulse`) | 2 | 0 | – | 12, 17 | 2/2 |
| `commandFollow` (`cmd_follow`) | 2 | 0 | – | 13, 5 | 2/2 |
| `commandStop` (`cmd_stop`) | 2 | 0 | – | 15, 4 | 2/2 |
| BLUE for one frame on the leader (`d_leader_pulse`) (incl. bCombat) | 4 | 0 | – | 13, 7, 15, 16 | 4/4 |
| nothing (control, 30 s) (`d_none`) (incl. bCombat) | 4 | 0 | – | 14, 16, 15, 16 | 4/4 |
| group mode YELLOW at +3 s (`d_none_grpYellow`) (incl. bCombat) | 4 | 0 | – | 16, 15, 15, 14 | 4/4 |
| `doFollow` (`follow`) | 3 | 0 | – | 0, 16, 15 | 3/3 |
| `disableAI` FSM (`fsm_off`) | 2 | 0 | – | 0, 14 | 2/2 |
| group `enableAttack false` (`grp_noAttack`) | 3 | 0 | – | 17, 13, 15 | 3/3 |
| `doMove` alone (`none_doMove`) | 3 | 0 | – | 15, 5, 1 | 3/3 |
| `moveTo` alone (`none_moveTo`) | 3 | 0 | – | 8, 3, 6 | 3/3 |
| nothing (control) (`none_none`) | 2 | 0 | – | 12, 16 | 2/2 |
| `doStop` (`stop`) | 3 | 0 | – | 15, 14, 15 | 3/3 |
| `disableAI` TARGET and AUTOTARGET (`target_off`) | 3 | 0 | – | 6, 7, 14 | 3/3 |
| `doTarget objNull` (`tgt_null`) | 2 | 0 | – | 15, 16 | 2/2 |
| unit mode GREEN for 9 s (`unit_green`) | 3 | 0 | – | 0, 0, 0 | 3/3 |
| unit mode YELLOW for 9 s (`unit_yellow`) | 3 | 0 | – | 0, 1, 0 | 3/3 |

Cases named without a `c_` or `d_` prefix, other than `none_none`, also order a `doMove` to a point about 20 m to the side of the soldier 1 s after the intervention (`moveTo` for `none_moveTo`). Their intervention is undone at 9 s and they are observed for 18 s. `c_` and `d_` cases issue no other command unless named and are observed for 30 s. "Ended": under 20 % of the samples from 0.3 s to 9 s in ATTACK. "ATTACK back": seconds from the intervention to the first ATTACK sample from 1.5 s on, for the runs where it ended; `-` = none by the end of the observation. "Knowledge kept": the soldier's knowledge of the contact stayed at 1.5 or more in at least 90 % of the samples over the next 9 s. "Unqualified": the subject never held ATTACK for 1 s.
<!-- /table -->

- **Only BLUE ends an established ATTACK.** BLUE held for 9 s ended it in 3 of 3 runs, and held for 3 s in 2 of 2. A single pulse ended it in the frame of the pulse in every run. In ten single-pulse variants, natively and with bCombat, it stayed off over the next 9 s in 29 of 30 runs. No other intervention ended it within 9 s:
  - group `enableAttack false` (3), unit YELLOW (3) or GREEN (3), a one-frame WHITE (2), group YELLOW (4)
  - disabling TARGET with AUTOTARGET (3), FSM (2), AWARE with AUTOCOMBAT off (2)
  - `doFollow` (3), `doStop` (3), `commandStop` (2), `commandFollow` (2), `doTarget objNull` (2), `doMove` (3), `moveTo` (3)
  - a pulse on the leader (4). It ended the leader's own ATTACK, never the subordinate's, so a subordinate's ATTACK does not hang on the leader's.
- Joining a temporary group ended it once in two runs, at the cost of all knowledge.
- **A pulse keeps the fight.** Knowledge of the contact stayed in every pulse run. The soldier went on firing (0–17 shots in the next 9 s, against 0–16 in the untreated controls, mostly 12–16). His unit combat mode was back by the next frame and was RED again 8 s later in every run. A group YELLOW issued after the pulse was still followed (4/4). The group's `CombatModeChanged` event never fired on a pulse (36 events in these runs, all behaviour changes to COMBAT in the first second).
- **ATTACK comes back by itself.** In 16 of those 29 runs it returned 13.7–29.8 s after the pulse, and after BLUE held for 3 s in 2 of 2. In the rest it had not returned by the end of the observation (18 s, or 30 s for `c_` and `d_` cases), the group had been set YELLOW, or the soldier was walking a 40 m move. Once it returned 2.8 s after a pulse with a same-frame `doMove` and kept the soldier within 0.8 m of where he stood.
- **The pulse brings back the buried command.**
  - A `doMove` issued under an established ATTACK stayed hidden in 17 of 17 native probes: `currentCommand` still read ATTACK. The pulse made it current in the same frame and it ran to its point.
  - A pulse with a `doMove` in the same frame produced MOVE and arrival 11.6–17.1 s later (3/4).
  - A pulse followed by `moveTo` did not move the soldier: `moveTo` acts only alongside a command.
- **Three more engine facts, from the prototype's own test** (`tests/test_attack_lease.sqf` on `codex/attack_authority_claude_lease`, bCombat loaded, VR):
  - A buried `doStop` came back as STOP in the frame of a pulse (every run of case L3).
  - A soldier the pulse leaves with no command takes his group's combat mode from the engine within two frames, whatever was restored. A mission GREEN became WHITE, then RED. With a command in the same frame (bCombat's `doMove`, or a buried STOP coming back) a mission's unit mode stood (case L7, 3/3 runs).
  - In these runs a `doMove` on a soldier in an established ATTACK replaced it at once in 11 of 11 runs, and a `doStop` in 4 of 9, instead of being buried. That contradicts the 17 of 17 native probes. The [movement authority](movement_authority.md#commands-concealed-by-attack) study met the same split: Moves given under ATTACK at 90 m stayed concealed until after the contact was withdrawn (7.5–9.1 s), while two direct Moves at 430 m showed at once. It could not isolate a cause. What decides it was not identified here either. It matters to the prototype ([section 9](#9-compatibility-and-human-checks)).

## 5. Encounters: ATTACK kept, suppressed, or lent to bCombat

Arms, all on west only. `native`: engine without mods. `native_noatk`: the same with `enableAttack false` and a pulse on any west soldier seen in ATTACK on any frame. `base`: the pinned build. `noatk`: the pinned build with the same suppression. `pulse`: bCombat's cover travel first pulses an attacking soldier, so the move is issued as a `doMove`. `commit`: `pulse`, and while bCombat owns a cover move task or a hold, any returning ATTACK is pulsed. `lease`: `pulse`, and pulses during bCombat-owned holds only. These four are applied from the mission. `proto`: the experimental lease build (`c1b45c5`, [section 6](#the-experimental-branch)) with no mission intervention. The east side runs the same build as the west in each arm (native or loaded), so native and loaded outcomes compare two different matchups; compare loaded arms with each other.

<!-- table:encounters -->
| Arm | Sites | ATTACK share | West shots | East killed (of 4) | West killed (of 6) | Exposed share | Advance (m) | Spread from leader (m) | East wiped |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| native | 36 | 0.23 [0.17, 0.30] | 75 [59, 91] | 2.00 [1.53, 2.47] | 1.78 [1.22, 2.36] | 0.04 [0.03, 0.05] | 75 [51, 99] | 37 [32, 43] | 13/36 |
| native_noatk | 36 | 0.00 [0.00, 0.00] | 36 [30, 43] | 1.56 [1.25, 1.81] | 2.08 [1.64, 2.50] | 0.02 [0.02, 0.03] | 84 [72, 96] | 17 [16, 17] | 11/36 |
| base | 54 | 0.36 [0.30, 0.42] | 177 [140, 218] | 1.35 [0.94, 1.76] | 4.22 [3.65, 4.78] | 0.17 [0.14, 0.19] | 60 [45, 74] | 39 [34, 44] | 10/54 |
| noatk | 54 | 0.00 [0.00, 0.00] | 99 [71, 130] | 0.78 [0.48, 1.09] | 3.28 [2.78, 3.78] | 0.12 [0.09, 0.15] | 55 [46, 65] | 19 [18, 21] | 5/54 |
| pulse | 54 | 0.37 [0.31, 0.42] | 137 [113, 163] | 1.02 [0.65, 1.41] | 4.59 [3.98, 5.15] | 0.18 [0.15, 0.21] | 50 [34, 67] | 40 [34, 47] | 8/54 |
| commit | 54 | 0.31 [0.27, 0.36] | 175 [138, 215] | 1.48 [1.09, 1.87] | 3.98 [3.41, 4.54] | 0.17 [0.14, 0.20] | 54 [38, 70] | 35 [31, 41] | 11/54 |
| lease | 54 | 0.33 [0.28, 0.38] | 133 [107, 161] | 1.30 [0.91, 1.70] | 4.09 [3.44, 4.70] | 0.15 [0.13, 0.18] | 50 [34, 67] | 37 [30, 45] | 11/54 |
| proto | 54 | 0.31 [0.25, 0.37] | 150 [116, 184] | 1.00 [0.65, 1.37] | 3.80 [3.22, 4.37] | 0.16 [0.13, 0.18] | 44 [30, 59] | 41 [35, 47] | 8/54 |

Differences from the loaded baseline (arm minus base, same conditions):

| Arm | ATTACK share | West shots | East killed (of 4) | West killed (of 6) | Exposed share | Advance (m) | Spread from leader (m) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| noatk | -0.36 [-0.42, -0.30] | -78 [-129, -29] | -0.57 [-1.07, -0.07] | -0.94 [-1.69, -0.19] | -0.05 [-0.09, -0.00] | -4.47 [-22.31, +12.60] | -19 [-25, -14] |
| pulse | +0.01 [-0.07, +0.09] | -40 [-88, +6] | -0.33 [-0.87, +0.22] | +0.37 [-0.44, +1.17] | +0.01 [-0.03, +0.05] | -9.31 [-31.33, +12.39] | +1.50 [-6.86, +9.89] |
| commit | -0.05 [-0.12, +0.03] | -2.26 [-57.96, +53.57] | +0.13 [-0.44, +0.69] | -0.24 [-1.02, +0.54] | +0.00 [-0.04, +0.04] | -6.05 [-28.01, +15.96] | -3.26 [-10.86, +4.31] |
| lease | -0.03 [-0.11, +0.05] | -44 [-93, +2] | -0.06 [-0.63, +0.50] | -0.13 [-0.96, +0.72] | -0.02 [-0.05, +0.02] | -9.45 [-32.00, +12.97] | -1.84 [-10.76, +7.85] |
| proto | -0.05 [-0.13, +0.03] | -27 [-82, +23] | -0.35 [-0.89, +0.19] | -0.43 [-1.22, +0.41] | -0.01 [-0.05, +0.02] | -15 [-37, +5] | +1.96 [-6.51, +10.76] |
| native_noatk − native | -0.23 [-0.30, -0.17] | -39 [-56, -22] | -0.44 [-1.00, +0.11] | +0.31 [-0.42, +0.97] | -0.02 [-0.03, -0.01] | +8.37 [-17.96, +35.58] | -21 [-26, -15] |

| Arm | Sites | Hits on east | Hits on west | Exposed and still | Observing, body hidden | Shots fired while body hidden | Cover claims | Arrivals at the claimed point |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| native | 36 | 6.03 [4.58, 7.44] | 5.44 [3.69, 7.31] | 0.03 [0.02, 0.04] | 0.00 [0.00, 0.00] | 0.02 [0.01, 0.04] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] |
| native_noatk | 36 | 4.44 [3.50, 5.33] | 6.72 [5.47, 8.14] | 0.01 [0.01, 0.02] | 0.00 [0.00, 0.00] | 0.02 [0.00, 0.03] | 0.00 [0.00, 0.00] | 0.00 [0.00, 0.00] |
| base | 54 | 4.57 [3.43, 5.80] | 12 [11, 14] | 0.12 [0.10, 0.14] | 0.01 [0.00, 0.01] | 0.02 [0.01, 0.02] | 8.41 [7.04, 9.89] | 4.80 [3.78, 5.91] |
| noatk | 54 | 2.31 [1.57, 3.15] | 9.80 [8.33, 11.33] | 0.09 [0.06, 0.11] | 0.01 [0.00, 0.01] | 0.01 [0.01, 0.02] | 8.72 [6.93, 10.63] | 5.37 [4.02, 6.81] |
| pulse | 54 | 3.24 [2.28, 4.26] | 13 [11, 14] | 0.13 [0.11, 0.15] | 0.01 [0.00, 0.01] | 0.02 [0.01, 0.02] | 7.35 [5.98, 8.80] | 4.50 [3.56, 5.50] |
| commit | 54 | 4.20 [3.20, 5.24] | 11 [10, 13] | 0.13 [0.10, 0.15] | 0.01 [0.00, 0.01] | 0.01 [0.01, 0.02] | 7.80 [6.22, 9.52] | 4.76 [3.67, 6.02] |
| lease | 54 | 3.52 [2.50, 4.59] | 12 [10, 13] | 0.11 [0.09, 0.12] | 0.01 [0.00, 0.01] | 0.01 [0.01, 0.02] | 7.02 [5.56, 8.56] | 4.26 [3.15, 5.44] |
| proto | 54 | 3.13 [2.24, 4.09] | 11 [9, 12] | 0.11 [0.09, 0.13] | 0.01 [0.00, 0.01] | 0.01 [0.01, 0.02] | 7.13 [5.87, 8.46] | 4.22 [3.39, 5.04] |

Differences from the loaded baseline (arm minus base, same conditions):

| Arm | Hits on east | Hits on west | Exposed and still | Observing, body hidden | Shots fired while body hidden | Cover claims | Arrivals at the claimed point |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| noatk | -2.26 [-3.67, -0.87] | -2.52 [-4.63, -0.35] | -0.03 [-0.06, -0.00] | +0.00 [-0.00, +0.00] | -0.01 [-0.01, +0.00] | +0.31 [-2.02, +2.70] | +0.57 [-1.19, +2.35] |
| pulse | -1.33 [-2.85, +0.20] | +0.57 [-1.67, +2.74] | +0.01 [-0.02, +0.03] | -0.00 [-0.00, +0.00] | -0.00 [-0.01, +0.01] | -1.06 [-3.06, +0.94] | -0.30 [-1.74, +1.11] |
| commit | -0.37 [-1.94, +1.15] | -0.91 [-3.00, +1.22] | +0.01 [-0.02, +0.04] | -0.00 [-0.00, +0.00] | -0.00 [-0.01, +0.00] | -0.61 [-2.78, +1.61] | -0.04 [-1.61, +1.59] |
| lease | -1.06 [-2.61, +0.50] | -0.63 [-2.89, +1.70] | -0.01 [-0.04, +0.01] | -0.00 [-0.00, +0.00] | -0.00 [-0.01, +0.00] | -1.39 [-3.48, +0.70] | -0.54 [-2.11, +1.06] |
| proto | -1.44 [-2.94, +0.06] | -1.43 [-3.57, +0.72] | -0.01 [-0.03, +0.02] | -0.00 [-0.00, +0.00] | -0.00 [-0.01, +0.01] | -1.28 [-3.20, +0.61] | -0.57 [-1.96, +0.72] |
| native_noatk − native | -1.58 [-3.22, +0.11] | +1.28 [-1.00, +3.50] | -0.01 [-0.02, -0.00] | -0.00 [-0.00, +0.00] | -0.00 [-0.02, +0.02] | +0.00 [+0.00, +0.00] | +0.00 [+0.00, +0.00] |

East killed by condition (mean over sites, n):

| Condition | native | native_noatk | base | noatk | pulse | commit | lease | proto |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| RED MOVE | 2.89 (9) | 3.22 (9) | 1.85 (13) | 1.08 (13) | 1.69 (13) | 1.31 (13) | 1.38 (13) | 1.85 (13) |
| RED none | 1.33 (9) | 0.00 (9) | 1.21 (14) | 0.43 (14) | 0.86 (14) | 1.79 (14) | 1.64 (14) | 0.57 (14) |
| YELLOW MOVE | 2.89 (9) | 3.00 (9) | 1.07 (14) | 1.57 (14) | 1.00 (14) | 1.86 (14) | 1.43 (14) | 0.86 (14) |
| YELLOW none | 0.89 (9) | 0.00 (9) | 1.31 (13) | 0.00 (13) | 0.54 (13) | 0.92 (13) | 0.69 (13) | 0.77 (13) |

West shots by condition (mean over sites, n):

| Condition | native | native_noatk | base | noatk | pulse | commit | lease | proto |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| RED MOVE | 94 (9) | 68 (9) | 133 (13) | 92 (13) | 167 (13) | 173 (13) | 125 (13) | 168 (13) |
| RED none | 31 (9) | 3.33 (9) | 185 (14) | 129 (14) | 149 (14) | 225 (14) | 129 (14) | 80 (14) |
| YELLOW MOVE | 125 (9) | 72 (9) | 189 (14) | 125 (14) | 130 (14) | 139 (14) | 142 (14) | 127 (14) |
| YELLOW none | 49 (9) | 0.00 (9) | 200 (13) | 46 (13) | 103 (13) | 162 (13) | 136 (13) | 230 (13) |

ATTACK share by condition (mean over sites, n):

| Condition | native | native_noatk | base | noatk | pulse | commit | lease | proto |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| RED MOVE | 0.33 (9) | 0.00 (9) | 0.40 (13) | 0.00 (13) | 0.40 (13) | 0.39 (13) | 0.44 (13) | 0.35 (13) |
| RED none | 0.14 (9) | 0.00 (9) | 0.52 (14) | 0.00 (14) | 0.53 (14) | 0.44 (14) | 0.46 (14) | 0.38 (14) |
| YELLOW MOVE | 0.24 (9) | 0.00 (9) | 0.27 (14) | 0.00 (14) | 0.29 (14) | 0.19 (14) | 0.21 (14) | 0.27 (14) |
| YELLOW none | 0.23 (9) | 0.00 (9) | 0.25 (13) | 0.00 (13) | 0.25 (13) | 0.23 (13) | 0.21 (13) | 0.22 (13) |
<!-- /table -->

<!-- table:claims -->
| Arm | Claims | ATTACK at claim | Arrived | Arrived, ATTACK during move | Arrived, no ATTACK | `moveTo` legs | Abandoned: order replaced | Holds | Holds with ATTACK | Displaced > 3 m in hold | … of those with ATTACK |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| base | 454 | 121 | 259 (57%) | 55/120 | 204/334 | 82 | 29 | 224 | 46 | 24 | 24 |
| noatk | 471 | 0 | 290 (62%) | 0/0 | 290/471 | 0 | 36 | 266 | 0 | 0 | 0 |
| pulse | 397 | 125 | 243 (61%) | 58/72 | 185/325 | 0 | 34 | 203 | 56 | 33 | 33 |
| commit | 421 | 0 | 257 (61%) | 0/0 | 257/421 | 0 | 57 | 217 | 0 | 0 | 0 |
| lease | 379 | 106 | 230 (61%) | 45/57 | 185/322 | 0 | 44 | 186 | 1 | 0 | 0 |
| proto | 385 | 86 | 228 (59%) | 40/56 | 188/329 | 1 | 32 | 189 | 7 | 1 | 1 |
<!-- /table -->

<!-- table:authority -->
| Arm | Arrived at the claimed point | Arrived, when ATTACK ran during the move | Abandoned as "order replaced" | Holds with ATTACK in them | Holds displaced > 3 m |
| --- | ---: | ---: | ---: | ---: | ---: |
| base | 0.57 [0.52, 0.62] (n 454) | 0.46 [0.35, 0.56] (n 120) | 0.06 [0.04, 0.09] (n 454) | 0.21 [0.13, 0.30] (n 224) | 0.11 [0.06, 0.17] (n 224) |
| noatk | 0.62 [0.57, 0.66] (n 471) | nan [nan, nan] (n 0) | 0.08 [0.05, 0.11] (n 471) | 0.00 [0.00, 0.00] (n 266) | 0.00 [0.00, 0.00] (n 266) |
| pulse | 0.61 [0.56, 0.67] (n 397) | 0.81 [0.71, 0.90] (n 72) | 0.09 [0.05, 0.13] (n 397) | 0.28 [0.20, 0.35] (n 203) | 0.16 [0.10, 0.23] (n 203) |
| commit | 0.61 [0.56, 0.66] (n 421) | nan [nan, nan] (n 0) | 0.14 [0.09, 0.19] (n 421) | 0.00 [0.00, 0.00] (n 217) | 0.00 [0.00, 0.00] (n 217) |
| lease | 0.61 [0.54, 0.67] (n 379) | 0.79 [0.69, 0.89] (n 57) | 0.12 [0.08, 0.16] (n 379) | 0.01 [0.00, 0.02] (n 186) | 0.00 [0.00, 0.00] (n 186) |
| proto | 0.59 [0.54, 0.65] (n 385) | 0.71 [0.58, 0.84] (n 56) | 0.08 [0.05, 0.12] (n 385) | 0.04 [0.01, 0.07] (n 189) | 0.01 [0.00, 0.02] (n 189) |

Shares with 95% intervals resampling sites within each condition; n is the denominator (claims, claims with ATTACK during the move, or holds).
<!-- /table -->

<!-- table:noise -->
Same-build repeat (base, same cycles; repeat minus original):

- ATTACK share: +0.03 [-0.13, +0.19] (n 18 vs 18)
- west shots: +35.28 [-11.11, +85.11] (n 18 vs 18)
- east killed: +0.28 [-0.56, +1.11] (n 18 vs 18)
- west killed: +0.00 [-1.22, +1.28] (n 18 vs 18)
- exposed share: +0.00 [-0.06, +0.06] (n 18 vs 18)
- advance (m): +12.17 [-27.51, +52.96] (n 18 vs 18)
<!-- /table -->

- **Suppressing ATTACK costs the fight.** Compared with `base`, `noatk` fired 78 fewer shots (−129 to −29) and killed 0.57 fewer east soldiers (−1.07 to −0.07). It also lost 0.94 fewer west soldiers (−1.69 to −0.19), scored 2.3 fewer hits on the east and kept the squad 19 m tighter. It is the only arm with resolved combat differences. Natively, the same suppression silenced squads that had no waypoint ([section 2](#2-what-attack-contributes)).
- **No arm that keeps ATTACK resolves a combat difference.** Every interval for `pulse`, `commit`, `lease` and `proto` includes zero for shots, kills, hits, exposure and advance. A same-build repeat on 18 sites moved shots by +35 (−11 to +84) and east killed by +0.28 (−0.56 to +1.11). Differences of the size seen here are within what a rerun of the same build produces.
- **`proto`'s point estimates lean lower:** east killed −0.35 (−0.89 to +0.19), hits on the east −1.44 (−2.94 to +0.06), advance −15 m (−37 to +5), but also west killed −0.43 and hits on the west −1.43. Fewer hits both ways fits soldiers who stay in their cover instead of being pulled forward. This sample cannot tell that from noise. By condition, the shortfall is in RED without a waypoint (0.57 against 1.21 east killed, 80 against 185 shots), where ATTACK alone drives the engagement. YELLOW without a waypoint went the other way (230 against 200 shots). `lease`, the mission-level version of the same rule, shows east killed −0.06 (−0.63 to +0.50). A larger comparison is the first experiment of [section 8](#8-next-implementation-or-experiment).
- **ATTACK stays.** The ATTACK share is 0.31–0.37 in every arm that keeps it. The lease removes ATTACK only while bCombat moves or holds the soldier.
- **`commit` is not better than the lease.** Releasing every returning ATTACK while bCombat owns a move as well as a hold brought no combat gain. It raised "order replaced" abandonments from 6 % to 14 % of claims (authority table above).

## 6. Recommended direction

**Keep native ATTACK as the engagement driver. When bCombat has decided to move a soldier to cover or hold him there, lend it his movement for that time.** Removing ATTACK costs the fight ([section 2](#2-what-attack-contributes)). Its interference is narrow ([section 3](#3-where-attack-meets-a-bcombat-decision)): an ATTACK the soldier already carries into a cover move, and an ATTACK that pulls him out of a hold. One lever ends that ATTACK and keeps the soldier's knowledge, his fire and the engine's later resumption ([section 4](#4-what-ends-prevents-or-starts-attack)).

1. **A lease, not a removal.** At cover travel, end the ATTACK with a one-frame BLUE. Read the command it uncovers. If a Move or STOP surfaces that is not bCombat's, yield to it. Otherwise issue the cover `doMove` in the same frame. While bCombat owns the hold's STOP, end any new ATTACK in the same way. Never do this in a player-led squad, with the setting off, or outside YELLOW and RED. Never write group combat mode or `enableAttack`. This is what the experimental branch does ([below](#the-experimental-branch)).
2. **Make ATTACK a term in the one utility.** The pinned build lets cover win over ATTACK by rule. The engagement ATTACK offers should be a scored option instead: a perceived enemy to close with and no movement order to do it. It matters most where nothing else engages the squad, in RED and YELLOW without a waypoint. Weigh it against the cover option and against staying. The lease then only executes a choice already made, and a hold that ends hands the soldier back to the engine's ATTACK by design.
3. **Retire the `moveTo`-beside-ATTACK path where the lease applies.** That leg reached cover in 8 of 45 claims. The leased `doMove` reached it as often as a `doMove` without ATTACK. Keep `moveTo` and its drag classifier as the fallback for player-led squads and for the setting off.
4. **Do not pursue these:**
   - group `enableAttack false`: no effect on an established ATTACK, and not reliable in RED
   - BLUE held for longer: it cuts fire while it lasts (0, 5 and 7 shots in 9 s; untreated controls mostly 12–16)
   - disabling TARGET, AUTOTARGET, FSM or AUTOCOMBAT: no effect on an established ATTACK, and TARGET off also stops fire
   - a pulse on the leader only: the subordinate's ATTACK continues
   - joining a temporary group: knowledge is lost
   - suppressing ATTACK while bCombat owns a move as well as a hold (`commit`): no combat gain, and more moves lost to "order replaced"
   - suppressing ATTACK outright (`noatk`)

**Evidence for the lease:**
- Holds displaced by more than 3 m fell from 24 of 224 to 1 of 189.
- Arrival when ATTACK ran during the move rose from 46 % to 71 %.
- In the benchmarks:
  - Cover moves lost to the engine's attack fell to about zero (`attack_red`) or by half (`attack_red_heavy`).
  - Exposure in the ATTACK-over-hold lane fell to under 1 %.
  - Drift from the hold in `bench_hold_posture`'s ATTACK lane fell from up to 22 m to at most 2.2 m.
- Each benchmark result held in both A/B runs and outside a same-build A/A.
- The pulse brings a buried order back before bCombat issues anything. The [movement authority](movement_authority.md#commands-concealed-by-attack) study found that a concealed order can stay invisible for seconds. At the moment of a cover move, the lease reads it and obeys it.

**Evidence against, or unresolved:**
- The combat cost is not excluded. East killed was −0.35 (−0.89 to +0.19) on the point estimate, lowest in RED without a waypoint.
- `attack_red`'s idle share rose from 0.27 to 0.31 in all five repeats.
- Shots in the benchmarks' ATTACK lanes did not rise.
- The engine's choice between burying and accepting a `doMove` is unexplained, so the branch that yields to a buried Move is untested.
- `setUnitCombatMode`'s argument locality, a soldier local to an HC, radio calls and Zeus have not been checked.

### The experimental branch

`codex/attack_authority_claude_lease` (gameplay `54ef7f1`, documentation up to `3a0f7c0`) adds the lease to the pinned build behind the setting **ATTACK Lease (experimental)** (`bcombat_attack_release`, on by default on that branch):
- `bcombat_fnc_attack_release` in `predicates.sqf`
- the release and yield in `bcombat_fnc_cover_travel`
- the hold release from `bcombat_fnc_owner_on_command_changed` and the maintenance tick
- the test `test_attack_lease`

PBO `bcombat_main.pbo` SHA-256 `c82f64299908a9dd890f6362e1cab194b6b6c130e5edadbed2a8da1fdde5a4bb`, `logs/prototype/bcombat_main.pbo` in the evidence archive. Installation and playtest guidance are in `docs/research/attack_lease_playtest.md` on that branch. The encounter arm `proto` ran `c1b45c5`, which differs from `54ef7f1` only in a comment and in tests.

**Verification of the branch:**
- Tier 1 passed: `hemtt check`, `hemtt build --no-bin`.
- Tier 2 passed: `run_tests.py self-test`.
- Tier 3 with an HC passed 83 of 84 tests, with zero script errors and `test_hc_locality` passing. The one failure was `test_attack_cover` K2, which is flaky on the pinned build too: over six repeats it passed 2/6 on the pinned build and 5/6 on the branch.
- `test_attack_lease` passed three of three repeats.

**Benchmarks** (`run_tests.py ab --base ceb886e --head 54ef7f1`; runs `ab1-29939aee484a` with two repeats and `ab1-f2e1cf960bdb` with three; same-build A/A `ab1-ef31a7174293` with three; reviewed with `analyze_benchmarks.py`; all in the archive):

| Benchmark, scenario | Measure | Pinned build | Lease | Same-build A/A |
| --- | --- | ---: | ---: | ---: |
| `bench_attack` `attack_red` | ATTACK share of west samples | 0.82 | 0.69 (5 of 5 repeats lower) | +0.14 |
| | cover moves lost to the attack (share, s per soldier) | 0.15, 2.0 s | 0.00, 0.0 s (4 lower, 1 tie) | +0.06, +0.9 s |
| | idle share | 0.27 | 0.31 (5 of 5 higher) | −0.04 |
| | advance (m) | 34.0 | 29.8 | −9.2 |
| `attack_red_damage` | ATTACK share | 0.85 | 0.63 (5 of 5 lower) | −0.04 |
| | cover moves lost (share, s) | 0.21, 2.5 s | 0.03, 0.3 s (both runs lower) | +0.25, +2.5 s |
| | west alive, east alive | 4.79, 3.38 | 4.83, 3.79 | −0.33, −0.33 |
| `attack_red_heavy` | cover moves lost (share, s) | 0.47, 3.7 s | 0.20, 1.8 s (5 of 5 lower) | +0.02, +1.2 s |
| | west alive | 3.79 | 3.25 | −1.17 |
| `bench_fighting_from_cover` `hold_geometry`, ATTACK lane | ATTACK share, exposed share | 0.84, 0.38–0.54 | 0.00–0.15, under 0.01 | A/A lanes 0.83, 0.49–0.70 |
| | shots | 5–30 | 11–22 | 15–45 |
| `bench_hold_posture` `hold_lanes`, ATTACK lane | largest drift from the hold (m) | 0–22 | 0–2.2 | 0–23 |
| | shots | 21–101 | 14–76 | 22–85 |

Other lanes and scenarios showed no difference that held across both runs and outside the A/A. The one exception is unexplained. `hold_geometry`'s wall-edge lane, with no ATTACK in any run of either build, fell to a single shot in 2 of 5 lease runs. That outcome appeared in none of the 11 runs of the pinned build. The lane is bimodal on the same build (about 60 or about 27 shots), and the lease's code does not run for a soldier who is not in ATTACK. *Verify* with that lane's owner log.

## 7. Rules and assumptions to reconsider

- **"Do not touch combat mode" → a one-frame lease may be acceptable.** The only lever that ends an established ATTACK is unit combat mode BLUE. The lease uses it for one frame and puts the previous unit mode back. It touches neither group combat mode nor `enableAttack`, and a later group combat mode is still followed. Whether that fits mission tangentiality is the maintainer's call. It is the one place where the charter's list (no group `setCombatMode` or `enableAttack`) would need an explicit word.
- **"`enableAttack false` turns ATTACK off" → it does not, in RED.** It gates the YELLOW leader's assignment. Once RED soldiers are under fire, natively and with bCombat, they still attack ([section 1](#1-where-attack-comes-from)). A design that relies on it, or on asking missions to set it, will not hold.
- **"bCombat's own targeting starts ATTACK" → mostly not.** 94 % of onsets followed no bCombat target call, and removing the engage `doTarget` changed nothing. A fix aimed at bCombat's own commands will not remove ATTACK. Fire contact does start it, so it will keep arriving in every firefight bCombat creates.
- **"Under ATTACK the engine buries `doMove`" (the reason the pinned build moves by `moveTo`) → only sometimes.** It held in 17 of 17 native probes. In the prototype's tests with bCombat loaded, a `doMove` replaced an established ATTACK in 11 of 11 runs, and the [movement authority](movement_authority.md#commands-concealed-by-attack) study saw both outcomes. bCombat's ATTACK path should not rest on either result until the condition is known ([section 8](#8-next-implementation-or-experiment)).
- **"Cover beats ATTACK" as a hard rule → ATTACK as a score term.** The pinned build already lets cover go first. ATTACK's value is engagement where nothing else provides it (no waypoint, [section 2](#2-what-attack-contributes)). That is a term for the one utility to weigh, not a fact to override, and so is the cost of leaving a hold. The lease only makes the utility's choice executable. Deciding when cover should win is still the utility's job.
- **"Moving under ATTACK needs `moveTo` plus a drag classifier" → a `doMove` the soldier executes.** Once the ATTACK is leased away, the cover move goes out as an ordinary `doMove`. The `moveTo` fallback, its reasserts and the "dragged off by the attack" give-up then fire only when the lease does not apply (a player-led squad, the setting off, a release that failed).

## 8. Next implementation or experiment

In order of what would most change the decision:

1. **Settle the combat cost.** Run `proto` against `base` on the encounter fixture with at least 108 sites per arm, in two independent batches on a quiet host, with a same-build A/A batch at the same time. Watch east killed and west shots in RED without a waypoint. If the shortfall holds there, the utility must keep the ATTACK in that condition ([section 6](#6-recommended-direction)) before the lease can ship.
2. **Find what decides whether a `doMove` is buried under ATTACK.** It was buried in 17 of 17 native probes and accepted in 11 of 11 loaded test runs. Use one probe, native and loaded, and vary one factor at a time: time in ATTACK, the soldier's formation slot and leader, behaviour, waypoint, distance to the target and to the new point. On the frame of the order, log `currentCommand` and `expectedDestination`. The pinned build's `moveTo` path and the lease's yield branch both depend on the answer.
3. **Test the buried-Move yield.** Once step 2 gives a way to bury a `doMove`, add the missing case to `test_attack_lease`: a mission or player `doMove` buried by the ATTACK must run after a release, and bCombat must issue nothing.
4. **Locality.** Add a lease case to the HC test: a soldier local to the HC, released and restored there. Check the unit combat mode on the server and on the HC, and confirm `setUnitCombatMode`'s argument locality by a probe. The Tier 3 run with an HC passed `test_hc_locality`, but no test released a soldier local to the HC.
5. **ATTACK as a term in the one utility.** Write a plan for scoring the engagement ATTACK offers: a perceived enemy, no movement order to close with it, and the squad's means to fight (the RED no-waypoint case). Score it against the cover option and against staying. The lease then executes whichever wins: it releases only when cover wins, and a hold that ends hands the soldier back to the engine's ATTACK on purpose.
6. **Release latency in holds.** Compare the `CommandChanged` path with the maintenance tick. The prototype's held ATTACK lasted up to 4.6 s, and the event path should make that a frame.
7. **Playtest** the prototype by the guidance on its branch ([section 6](#6-recommended-direction)).

## 9. Compatibility and human checks

The prototype's behaviour against each compatibility concern, with how it was checked. *Human* marks what no automated run here covered.

| Concern | Prototype behaviour | Evidence |
| --- | --- | --- |
| Player Engage | Never released in a player-led squad (`bcombat_fnc_is_player_led`): the pinned build's `moveTo` path runs, and the ATTACK resumes after the move. | Test case L6 with a stubbed player leader. *Human:* Engage on a real player squad. |
| Move, STOP, return to formation | Releases only an AI-led soldier, and only while bCombat moves him to cover or holds his STOP. A Move or STOP that the ATTACK had buried, and that is not bCombat's, is left to run: the travel issues nothing and the cover move ends ("stopped by another order"). The hold's hand-back is the pinned build's `doFollow`. | L5 (buried mission STOP kept), L2 (no STOP left after the hand-back). The buried-Move branch went **untested**: every test `doMove` replaced the ATTACK instead of being buried. |
| Zeus and remote control | A remote-controlled unit is a player unit (`bcombat_fnc_is_ai_unit` is false), so nothing is released. Zeus orders on AI soldiers are ordinary commands and fall under the row above. | Code reading. *Human:* Zeus `doMove`/`doStop` during a fight, and remote control of an attacking subordinate. |
| Mission commands and combat modes | The previous unit combat mode returns on the next frame, unless something else changed it in that frame. The soldier always gets a command in the same frame, so the engine does not reset his mode to the group's. Group combat mode and `enableAttack` are never written. | L7 (mission YELLOW kept; GREEN set in between kept), mechanism runs (later group YELLOW followed 4/4). |
| AI feature locks, fixed posts, special waypoints | The release runs only inside a cover move or hold that bCombat's existing gates (`bcombat_fnc_can_reposition`, waypoint and order checks) already admitted. It adds no new reason to move. | Code reading; existing Tier 3 tests of those gates. |
| Target change or death | Knowledge and the attack target survive the release (every pulse run). The engine plans a new ATTACK when it wants one, 13–30 s later in the probes. | Mechanism runs. |
| Destroyed information | The release drops the engine's attack plan (that is its purpose). It often drops `assignedTarget` for a while too (kept in 0–91 % of the following samples, median about 60 %). A soldier left with no command would lose a mission's unit combat mode, which the same-frame command prevents. | Mechanism runs; L7. *Verify:* whether losing `assignedTarget` changes target choice in a squad fight. |
| Cleanup | No persistent state: a next-frame restore and a per-move `leased` flag, deleted with the move's other fields. | Code reading; L1–L7 leave no STOP and the mode restored. |
| Locality and HC | Releases only a local soldier. If locality moves within the frame, the restore goes to the new owner by `remoteExecCall`. | Tier 3 with an HC passed, including `test_hc_locality` (83 of 84; the failure is the known flaky `test_attack_cover` K2). No test released a soldier local to the HC ([section 8](#8-next-implementation-or-experiment)). *Verify:* `setUnitCombatMode`'s argument locality was not confirmed. |
| Radio and animation side effects | Not measured. | *Human:* listen for combat-mode radio calls ("weapons hold"/"open fire") at each release in a player-led session with AI subordinates in other squads, and for posture flicker. |

## 10. Limits and contrary evidence

- **Small samples.** There were 54 encounter sites per loaded arm and 36 per native arm. The mechanism cases ran 2–4 times each, and prevention before contact had too few untreated attacks to judge. Wide intervals are reported as they are, not as effects.
- **One fixture.** The `bench_attack` layout on VR: open ground, low barriers, no buildings. The east team was YELLOW behind barriers with PATH disabled. Pursuit, disengagement and reacquisition were not measured directly. Only advance, spread and the return of ATTACK stand in for them.
- **Protected observation was absent.** It was under 1 % of samples in every arm, so this fixture can neither credit it to ATTACK nor blame ATTACK for its loss.
- **Matchup.** In each arm the east side ran the same build as the west. Native and loaded outcomes therefore compare different matchups. Only loaded arms are compared with each other.
- **Host load and parallel work.** Batches shared the host with other threads' tests and the maintainer's own server. During the `proto` batch the load average was 10–14 on 12 cores (`load_fight4.log`). `lease` and `proto` ran in different batches from `base`. The benchmark A/A showed same-build swings as large as some A/B differences ([section 6](#6-recommended-direction)).
- **Contrary evidence kept.**
  - In the first fixture, native RED squads with `enableAttack false` attacked at five of six sites.
  - `proto` killed fewer east soldiers than `base` on the point estimate.
  - A doMove was buried in native probes and accepted in loaded tests.
  - `pulse` displaced more holds than the pinned build.
- **A reader bug found and fixed.** The first count of holds ended a hold at the first release with a later timestamp. A release in the same frame was missed ("anchor too far"), and the hold window ran on to 120 s. Before the fix, `base` showed 37 displaced holds and `proto` 18 holds with ATTACK. The figures here are after the fix.
- **Counting.** Stage counts are per claim. A soldier appears once per claim, and a claim can use several travel methods.
- **No human playtest.** Player orders, Zeus, remote control, radio calls and multiplayer were not exercised.

## Evidence and reproduction

| Item | Where |
| --- | --- |
| Research branch | `codex/attack_authority_claude`: this report, the probes and readers ([probes/attack_authority_claude](probes/attack_authority_claude/README.md)). No production code changes: `addons/` and `tools/` equal `ceb886e` |
| Experimental branch | `codex/attack_authority_claude_lease`: `c1b45c5` (lease, run by the `proto` arm), `167abbb` (comment), `54ef7f1` (test fix; benchmarked and playtest build), `cf76058` and `3a0f7c0` (playtest guide and command inventory) |
| Playtest PBO | `logs/prototype/bcombat_main.pbo` in the archive, SHA-256 `c82f64299908a9dd890f6362e1cab194b6b6c130e5edadbed2a8da1fdde5a4bb`, built from `54ef7f1` with HEMTT 1.22.0 and identical to the PBO the A/B harness mounted |
| Pinned build | `bcombat_main.pbo` SHA-256 `8fd7c1d42aa46dc74c8117f7fb223bb758ee6215247c795cb234f6be9d53fa94` (`ceb886e`) |
| Engine | Arma 3 2.22.154089 Stable Linux x64, `arma3server_x64` SHA-256 `b2a98f1e249f5027e889eb3f73cf017f9a2ff3d6c83c0bc1ed0baf5ee6ac78b0`, image `ghcr.io/brettmayson/arma3server/arma3server:latest`, CBA 3.20.0.261124 |
| Raw logs | `tmp/attack_authority_claude/` (ignored): `incid_v1` (12 files), `incid` (12), `incid3` (36), `mech` (42), `pilot` (1), `fight` (44 mission logs, 36 loaded and 8 native, each with its runner output), `fight_aa` (4), `smoke` (6), the job files `jobs_*.txt`, batch logs and the host load log `load_fight4.log` |
| Benchmark runs | `tmp/attack_authority_claude/bench/`: `ab1-29939aee484a`, `ab1-f2e1cf960bdb` (lease against pinned build), `ab1-ef31a7174293` (same-build A/A), each with all four files, and `review_lease_vs_base.md` from `analyze_benchmarks.py` |
| Reader output | `tmp/attack_authority_claude/summaries/`: every report table (`tables.md`), per-site encounter metrics, mechanism rows, incidence by site, onset decomposition |
| Visualisations | `tmp/attack_authority_claude/summary.html`: the authority measures and combat differences by arm, with intervals, tables and a light or dark theme. `encounters.html` (13 MB): a replay of every encounter site, with each soldier's command, trail, cover claims, releases and deaths. Both are self-contained pages |
| Evidence archive | `tmp/attack_authority_claude/attack_authority_claude_evidence.zip`, 18.7 MB, 263 files, SHA-256 `a8f59bf6371ed3455d618307cc44ce85313d7d22cefcd70cfe1f0f5054fd1454`, packed from commit `72879d1`. Everything above sits under `logs/` in it. It holds `INDEX.md` and `SHA256SUMS`; check with `sha256sum -c SHA256SUMS` after unpacking |

To reproduce, follow the [replay guide](probes/attack_authority_claude/README.md). The batches ran with three missions at a time while other threads shared the host ([section 10](#10-limits-and-contrary-evidence)).
