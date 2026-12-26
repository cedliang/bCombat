# Perceived knowledge only: Codex's check of Gemini's audit

**Unreviewed proposal.** Written by Codex (Astra 6.3, xhigh) on 26 December 2026, reading `master` at `ae57b049` without running anything. Nobody has checked it against the code or a run. Treat every statement as a claim to be tested, and its file and line numbers as of that commit. Filed for the builder who takes the work up. [Index](README.md)

**The question put to it:** Every row and finding of [Gemini's audit](knowledge_audit_gemini.md), decided by reading the code: is the read there, is it reachable for an enemy the soldier has not perceived, and what does he gain by it. Then the leaks worth repairing with what each repair could cost in play, the claims to set aside, where the soldier knows less than a player, and leaks the audit missed.

---

## Summary

**67 claims checked — 17 LEAK, 27 NARROWER, 5 JUSTIFIED, 12 FAIR, 6 WRONG.** These are claims, including repeated findings, rather than 44 independent leaks.

Gemini found three particularly convincing faults. A hidden soldier can change the direction of a grenade thrown at him, his actual position affects reactions to incoming fire, and his movements can determine whether an opponent rises from behind cover.

The report overstates how readily these become shots, instantaneous turns and abandoned holds. Several proposed demonstrations would fail to establish what they claim.

**List A, in priority order**

1. Frag grenades use hidden movement, position and bearing through release.
2. Return fire, support fire and running fire tasks can acquire enemies outside the soldier's view.
3. Incoming fire gives away the shooter's actual geometry and equipment.
4. Gunshot investigation can send scouts to the exact source.
5. An unheld soldier tests a firing posture against the enemy's actual position.
6. Cover selection and movement can detect undiscovered occupants.
7. Unseen deaths can end commitments and change movement.
8. Secondary decisions use live enemy range, visibility and identity.

The strongest existing experimental evidence is for grenade eligibility. The potentially widest effect is incoming fire. Their relative frequency in ordinary play remains unmeasured.

---

## Scope and basis of judgement

I read both repository guides first, loaded the testing skill, and checked the report against the checkout at **`ae57b049`**, which matches local `master`. The addon code has no differences from Gemini's stated revision `bcd22aca`.

This was a read-only source review. No files changed. No build, test, Docker or Arma execution. I read the relevant functions, callers, settings and research records. Unrelated implementation sections, the complete test suite and raw experimental logs were **not read**.

For counting, I used the 34 table rows, six chains, seven denied cues, three work-plan criticisms, eight friendly/neutral rows, four dead-body items and five final findings. The investigation runner-up repeats table row 18.

In the tables below, SQF filenames are relative to **`addons/main/lib/`**. Function names omit the common `bcombat_fnc_` prefix. The numbers in the first column identify the corresponding report entries.

### What counts as perception

Four distinctions change a substantial part of the audit.

- **Knowledge precision is not personal sight.** `geometry.sqf:12–43`, `get_target_knowledge`, `knowledge_from_raw` and `knprec`. Either knowledge flag qualifies. Age uses the later sight or danger timestamp. `knprec` has no age check. An unknown actor returns 1000.
- **An anchor is weaker still as evidence of recency.** `geometry.sqf:70–101`, `get_threat_anchor` and `anchor_from_knowledge`, accept age −1 as well as ages through 60 seconds. Error below 15 passes directly. Larger errors must be below 75, at least 25 m away and below 45% of range.
- **A VIEW ray proves an opportunity to see.** `geometry.sqf:46–65`, `visibility`, `is_visible` and `is_visible_head`, test physical lines without a facing test. The ordinary helper tries eye-to-eye, then aim-to-aim inside 150 m if needed. The threshold is 0.5.
- **Map geometry is legitimate.** A soldier can evaluate a hypothetical firing position against a perceived point, including terrain and structures he has never visited. A live, unperceived opponent standing there is a different matter. An identity supplied by an event is also legitimate for attribution and bookkeeping without necessarily justifying an action against that actor.

I used `AGENTS.md:37,115` and `addons/main/AGENTS.md:74` as the governing rules.

### Engine evidence that matters

| Record | What it establishes |
|---|---|
| `docs/research/engine_knowledge.md:38–74,78–101` | A screened squadmate can receive an accurate position without a sight timestamp. Scripted reveal supplies flags without either timestamp. Hidden movement can leave estimates 31–45 m wrong after nine seconds despite reported error around 0.015. Early hidden teleports sometimes change the estimate immediately. |
| `docs/research/holds_and_places.md:217–239` | Squad sharing, delayed flags, nearby fire associated with sight timestamps without VIEW, several seconds of renewal after sight loss, and eventual flag expiry around six minutes. The firing experiment explicitly could not distinguish hearing from nearby rounds. |
| `docs/research/sight_retest.md:11–49` | Beyond 50 m, the tested sight refresh depends on elapsed time and displacement. A clear ray can precede actual sight by many seconds. Movement and enemy fire can bring the next test forward. |
| `docs/research/probes/body_floor/g/probe.sqf:61–69,112–130`, `run.py:28–35`, `cells.tsv:191–197` | Particularly useful independent evidence. The 180° live lanes required initially unknown enemies and VIEW above 0.5. All 18 bCombat lanes at 60 fps qualified. Median time to personal sight was 4.639 s and to first shot 5.065 s. These were point-watch experiments, not the reactions audited here. |
| `docs/checkpoint_roadmap_2026_12.md:366–383` | Projectile velocity at a pass, reversed bearing accuracy, ricochets, the noisy range model, and the single observation of a hit without a `Suppressed` event. |
| `docs/research/event_delivery.md:279–284,341–364` | An initial sight time of exactly zero can mean unknown. A danger cause or an attributed killer can arrive without personal knowledge. |
| `docs/plans/perceived_evidence.md:406–410` | Previous controlled experiments already demonstrated hidden frag eligibility changing with actual range, and deliberately retained the rough bearing as a protective modelling exception. |

These records justify treating an open rear ray as a real possibility. They do not establish the frequency of any particular leak in this checkout.

## 2. The 34 table rows

### Throwables and incoming fire

| # | Verdict | File, function and assessment |
|---|---|---|
| 1 | **LEAK** | `maintenance.sqf:154–174,280–294`, `try_combat_actions`, `maintenance_tick`; `grenades.sqf:112–147`, `handle_grenade`; `predicates.sqf:462–465`, `is_on_foot`. AI-led COMBAT maintenance first tests actual range to the nearest enemy, default under 45 m, before the candidate's knowledge check. Candidates need known, age 0–<12 s and error <5. A pure undated squad report fails. A previously sighted or endangered contact can qualify while hidden. Actual mounting, death, speed ≥3 m/s and hard occlusion then decide eligibility. Can completely prevent or enable a throw. |
| 2 | **LEAK** | `grenades.sqf:5–64,137–142`, `grenade_throwable`, `throw_envelope`. Same upstream knowledge. Actual distance, feet and eye coordinates govern the 6–45 m default envelope, height difference <5 m, ATL height <0.5 m, friendly clearance and obstruction tests. The terrain and friendly checks are legitimate purposes. The hidden enemy supplies their centre and endpoint. A change of floor or position can veto the throw. |
| 3 | **LEAK** | `grenades.sqf:104–109`, `queue_throw`; `task.sqf:3265–3358`, `task_throw`; `event_handlers.sqf:20–49`, `eh_fired`. The frag passes an object. Range is sampled when the scheduled task starts, with aiming-error adjustment. `doWatch` receives the object and `setDir` takes its current bearing immediately before `forceWeaponFire`. Ownership, ignore and fire permission are rechecked. Perception is not. The resulting command can turn toward a newly occupied hidden position. Range is not continually updated throughout the wait. |
| 4 | **JUSTIFIED** | `suppression.sqf:525–532,615–621`, `bullet_incoming`, `bullet_react`; `utility.sqf:450–465`, `cover_smoke_option`; `grenades.sqf:154–186,191–242`, `smoke_fix`, `smoke_exposure`, `smoke_permitted`, `smoke_proposal`, `smoke_check`. Requires visible incoming-fire evidence, an independent knowledge anchor, personal flag, sight timestamp ≤1 s, hostile reported side, error <25 and the relative precision check. Perceived range must exceed 50 m, actual range defaults to 75–250 m. The estimate must remain within 2 m, with VIEW to it and no hard screen. Execution rechecks exposure and uses the frozen perceived aim. Residual concern over the sight clock is discussed in chain 6. |
| 5 | **FAIR** | `event_handlers.sqf:155–188`, `eh_suppressed`; `suppression.sqf:492–514`, `bullet_incoming`; `geometry.sqf:230–302`, `fire_bearing_record`, `get_fire_bearing`; `utility.sqf:249–277`, `cover_anchor`. This is the explicit invariant-5 exception. A measured pass, usable projectile and velocity ≥50 m/s produce a reversed, noisy bearing, with range 0.7–1.0 times the measured distance, capped at 2–300 m. It expires after 10 s and has a precision gate. The shooter key stabilises noise and matches the cue. The supplied `_dangerPos` is unused. The range model may be generous for quiet fire, but no cited experiment establishes that a player could derive no range cue in those cases. |
| 6 | **LEAK** | `suppression.sqf:24–65,492–548,550–577`, `calc_bullet_penalty`, `bullet_incoming`; `geometry.sqf:377–385`, `classify_cover`. The pass establishes incoming fire. It does not establish the firing man's current location. Actual range, angle, height difference, hard and soft screening and weapon accessory are read before placement. Cover multiplies penalty by 0.55, 0.85 or 1.0. Flanking and elevation change it further. Range also changes stance deadlines. These affect suppression, skill composition and cover choice, not merely diagnostics. |
| 7 | **NARROWER** | `hearing.sqf:18–43`, `danger`; `suppression.sqf:545–576`, `bullet_incoming`; `event_handlers.sqf:132–137`, `eh_hit`; `fsm.sqf:156–172`, `fsm_trigger`. The true <250 m gate is real. It matters on this route when penalty exceeds 5, the enemy is non-null, the group is local and AI-led, and escalation is permitted. SAFE ambush has a separate path. The danger queue can escalate without this range test. It can change the group's behaviour order or stir time. It does not determine the group's entire combat response. |
| 8 | **NARROWER** | `suppression.sqf:502–508,602–626`, `bullet_incoming`, `bullet_react`. `alive _shooter` encloses evasive cover and the victim's return-fire attempt. Suppression reaction and helper checks are outside it. A dead shooter must already have passed `is_enemy`, which reads current side. `event_handlers.sqf:115` explicitly notes a dead man can be civilian. Whether a dead hostile reaches this particular branch through an ordinary in-flight round is unverified. The potential loss is the victim's cover reaction to that pass. |
| 9 | **LEAK** | `suppression.sqf:127–165,183–207,287,343–421,617–622`, `evasive_cover`, `react_return_fire`, `bullet_react`. The victim first needs a cover outcome allowing follow-up, an unsilenced shooter, weapon range, skill, readiness and cooldown. Direct fire needs VIEW and `knprec <2`, without sight age, and waives the 104° limit at exactly zero speed. The alternative uses actual range 50–300 m, angle <75° or zero speed and precision <10. Only the subsequent `suppress` enforces 12 s. Can turn, request direct fire or interrupt another action for a burst. |
| 10 | **LEAK** | `suppression.sqf:424–485,625–626`, `react_watch_six`. The victim needs `knprec <2`. The helper needs no knowledge of its own. It must be local, eligible, able to fire, sufficiently unsuppressed, within default 250 m of the victim and 500 m of the shooter and weapon range, and pass cooldowns and rolls. Speed <1 m/s waives the 60° limit. An open ray can therefore cause a supporting fire task against a rear target the helper has never seen. |
| 11 | **NARROWER** | `suppression.sqf:647–764,1619–1759`, `suppression_step`, `stance_set`; `geometry.sqf:61–65`, `is_visible_head`. The head ray is live and ungated by knowledge. The dive requires a bullet/hit event, a selected Down stance, rifle, animation availability and no cover movement, hop or throw. The weak stance command still occurs if the ray fails. The roll requires the other stance branch, an already prone, slow, free soldier, a 3% default roll and no identified protection. The gain is animation timing or a lateral roll, never target acquisition. |
| 12 | **LEAK** | `event_handlers.sqf:111–152`, `eh_hit`; `suppression.sqf:127–164`, `evasive_cover`. A living eligible victim taking damage >0.01 gets the attributed enemy. Cover needs an anchor or usable earlier bearing. Direct priority-11 fire needs an empty/stay/press cover outcome, hostility, precision <2, VIEW, ammunition, fire permission, suppression <50 and line safety. No facing, sight-age, silencer or weapon-range gate. The hit justifies reacting, but cannot identify a rear target's current place so precisely. The fatal branch has a smaller separate effect. |

### Suppression, hearing and danger

| # | Verdict | File, function and assessment |
|---|---|---|
| 13 | **NARROWER** | `suppression.sqf:818–920,1074–1081`, `suppression_recovery_factor`, `suppression_recover`, `suppression_pfh_tick`. A retained shooter ≤15 s old **also needs a valid anchor**. An unplaced shooter alone cannot cause the live VIEW check. The nearest threat likewise needs an anchor. Nearby cover metadata ≤20 s old is a separate fallback. Hard cover returns 1.35 before VIEW. Otherwise actual visibility can change recovery from 1.0 to 0.75 per recovery step. An unseen death can change which threat is considered. |
| 14 | **LEAK** | `suppression.sqf:1643–1730`, `stance_set`. Only in the early suppression window, on low ground, after movement, peek and other stance overrides. `findNearestEnemy` supplies a known handle, but actual distance below 50 m selects Middle before resolving the anchor. A concealed crossing of that boundary can prevent going prone. |
| 15 | **NARROWER** | `suppression.sqf:1485–1567`, `suppress`. Requires a known contact aged 0–<12 s, no conflicting assignment and firing permissions. A clear live ray changes the endpoint to actual `aimPos`, and an unassigned soldier can receive `doTarget` or a live position watch. This is most exposed on standalone return fire. The ordinary fire task generally calls `suppress` after finding the enemy invisible. A matching assignment suppresses the new target/watch command. Crew protection is a separate safety check. |
| 16 | **NARROWER** | `suppression.sqf:1239–1269,1354–1468`, `lof_watch_stop`, `lof_pfh_tick`; `task.sqf:1160–1178`, `task_fire_cleanup`. Line safety defaults off. The post-task direct watch requires a previously issued direct order and a continuing inhibit. Live visibility can affect whether firing is disabled or restored. The six-second deadline is checked on the permitted-fire branch, so it is not an absolute lifetime under hold fire. No new post-task aim or sidestep is ordered by that branch. |
| 17 | **NARROWER** | `event_handlers.sqf:68–105`, `eh_fired`; `hearing.sqf:75–103,158–191`, `gunfire_gain`, `gunfire_raise`, `soundalert`. Emission position, radius and loudness model sound propagation. The separate use of actual friendship to give full versus half alertness and to select hostile leader reactions gives away identity when the listener has no identifying evidence. That can change alertness, escalation and investigation. |
| 18 | **LEAK** | `hearing.sqf:106–150,194–241`, `hearing_leader`, `investigate`; `movement.sqf:162–187`, `unit_can_inspect_pos`; `predicates.sqf:287–292,735–755`, `search_source_allowed`, `can_search`. A hearing-enabled hostile leader with precision ≥2, no direct VIEW, source 25–250 m away, a free investigation clock and no conflicting nearest/assigned enemy can send up to two eligible scouts. The exact sound point passes the leash first. Precision 2–5 uses it directly. Above 5, failed scatter leaves it intact. `owner.sqf:717–730,780–795`, `search_move`, `owner_move_order`, actually issue the move. This is exact emission location, not continuous tracking of the moving shooter. |
| 19 | **NARROWER** | `fsm.sqf:176–250,283–304,325–345`, `process_danger_queue`. `_dangerPos` is an engine-supplied event coordinate, used for event range and explosion intensity. Its provenance for enemy-near events is unverified. The 500 m list is consulted only for a first cause-0 contact with a nonnegative sight time and no active suppression window. Other live entries can suppress that contact's alert, confirmation and selection. The explicit `alive` filter is a potential hidden-death dependency if the entry remains listed. Actual versus perceived list-radius semantics remain unverified. |
| 20 | **JUSTIFIED** | `fsm.sqf:234–250,349–416`, `process_danger_queue`, `danger_handle_queue`. A selected engine cue, a forward angle, VIEW >0.5 and weapon gates precede dispatch. Causes 0 and 3 need angle <75° and precision <2. Cause 0 additionally passed a nonnegative sight timestamp, without a freshness limit. Cause 8 needs <104° and also precision <2 at ≥50 m. Cause 3 lacks personal timestamp proof, but combines an engine cue, a precise contact and a frontal opening a player could use. No demonstrated hidden-position firing through an opaque wall here. |
| 21 | **JUSTIFIED** | `fsm.sqf:283–285`, `process_danger_queue`; `geometry.sqf:422–437`, `reveal`. Only causes 0/3/8. Both knowledge flags must still be false, with a positive sight timestamp ≤1 s old, hostile reported side, error 0–<2, live hostile non-captive actor, VIEW, angle <104° and range below 150 m scaled by lighting. The silencer veto is separately over-strict. The write accelerates registration during a measured flag delay. |
| 22 | **JUSTIFIED** | `geometry.sqf:116–140,188–228`, `precise_fix`, `sight_fix`, `observe_focus`; `maintenance.sqf:216–218`, `maintenance_tick`. A same-focus, AI-led, order-free soldier needs a newer personal timestamp ≤1 s old, known hostile estimate and VIEW. Stores the **reported point**. Gemini's ≤2 m statement is wrong here. The bound is `max(2 m, 20% of range)`. The stricter cap belongs to `position_observe:151–157`. Hearing and stale-clock limitations remain. |
| 23 | **NARROWER** | `geometry.sqf:487–525,532–625,723–795,797–867,873–886`, `lof_resolve_endpoint`, `lof_eval`, `lof_can_sidestep_unit`, `lof_find_sidestep_pos`, `lof_can_dispatch`. Direct object checks use live aim. Point checks do not. The sidestep additionally needs both opt-in settings, low suppression, movement permission, no conflicting hold and exactly one slow squadmate within 3 m. Can select a 2 or 2.5 m move when a caller's sight evidence is weak. The protection check itself is a safety exception. |

### Fire tasks, cover and movement

| # | Verdict | File, function and assessment |
|---|---|---|
| 24 | **LEAK** | `task.sqf:498–620,1154–1156,1873–1876,1912–1916`, `task_fire_update_peek`, `task_fire_refresh`, `task_fire`. Ordinary, unheld fire uses live `aimPos` for the raised eye ray at both 579 and 601. Entry needs a valid anchor, loaded weapon, permission, moderate suppression and a locally blocked lower muzzle. No current sight is required. Rechecks normally occur every 0.5 s. Hidden movement can change whether he rises, how high, or when he drops. |
| 25 | **NARROWER** | `task.sqf:1835–1858`, `task_fire`. Only non-opening mode 1, with a different living hostile assignment, no ignore or protected-target veto, open VIEW, and the line-safety comparison. It cannot redirect a normal mode-2 hit or victim return. It can redirect helper, danger or initiative fire onto an assigned actor the soldier has not personally reacquired. |
| 26 | **LEAK** | `task.sqf:869–1115,1117–1158,1868–1978`, `fire_pause_kind`, `task_fire_engage`, `task_fire_refresh`, `task_fire`. Ordinary engagement and reacquisition use live VIEW. The loop samples at one-second intervals, sooner when an unseen peek reaches its posture. A transition can issue `glanceAt`, `doWatch` and `doTarget`, and change pause duration. Actual range is read even while invisible and can decide reactive mode-1 suppression and later release. Voluntary bursts instead revalidate perceived distance. No explicit `doFire` is issued. |
| 27 | **JUSTIFIED** | `task.sqf:414–469`, `opening_probe`, `opening_view`; `cover.sqf:184–203`, `opening_age`, `cover_rises`; `blind_hold.sqf:330–340`, `blind_sighted`. Requires the chosen posture, facing within 90° of the remembered point, clear VIEW to that point and the actor, and a position match. Own-memory looks require a personal estimate under 30 s old with error ≤2 and match within 2 m. Report looks allow 8 m but require own sight ≤1 s initially, ≤6 s while continuing. This is a plausible player-directed look. Arma's delayed retest alone does not make it unfair. |
| 28 | **LEAK** | `initiative.sqf:54–66,220–249,294–316`, `initiative_target`, `initiative_offer`; `voluntary.sqf:135–140,153–171,212–220`, `voluntary_commit`, `initiative_try`; `task.sqf:3483–3639`, `task_peek`. The free shift starts from a known contact under 30 s, a perceived point, a feasible firing spot and a winning utility choice. That evidence is not renewed for live acquisition. During the walk, up to 6 s, and the optional 3 s watch, VIEW alone can end the shift and request fire. Order and ownership checks still apply. The held edge walk takes a separate branch at 3491–3517. |
| 29 | **NARROWER** | `maintenance.sqf:7–36,104–140,290–294`, `unstuck_unit`, `chase_point`, `chase_allowed`, `try_chase_target`; `voluntary.sqf:198–209`, `initiative_try`; `movement.sqf:64–92`, `move_team`. Chase already requires assignment, a stored personal observation under 12 s, three seconds without firing, movement freedom and the same nearest enemy. The live ray can veto the chase to that stored point. Unstuck is called only with no nearest enemy, so the additional assigned-target case needs that combination to occur. No evidence of its frequency. |
| 30 | **LEAK** | `cover.sqf:462–470`, `cover_is_occupied`. All living men except the ignored unit qualify. The query is 2 m, the effective three-dimensional threshold is **<1.5 m**. No awareness check. Used by building slots at 540, outdoor spots at 794, defilade at 896, peek spots at 1371–1379, `position.sqf:106,177` and final reactive dispatch at `suppression.sqf:306`. A completely unknown hidden man can remove an otherwise winning destination. The soldier learns occupancy, not identity or a firing target. |
| 31 | **NARROWER** | `hop.sqf:121–140,293–341,627–709`, `hop_men_in_lane`, `hop_path_clear`, `hop_probe`; `step.sqf:139–208`, `step_lane`, `step_plan`; `corner.sqf:1420–1441`, `corner_lean_free_now`. Advance knowledge of a distant hidden body can refuse an entire driven leg or destination. A direct hop normally reaches 12 m, voluntary positioning can request 40 m (`task.sqf:2635–2641`), and routed destinations have their own check. Building travel and contact moves skip this initial hop. The step is at most 3 m and is used by the dev corner routine. Its initial geometric offer explicitly disables the men check at `corner.sqf:291`. The lean's 0.6 m clearance is ordinary bodily space. |
| 32 | **NARROWER** | `hop.sqf:1366–1385`, `hop_check`; `step.sqf:203–209,393–437`, `step_shut`, `step_tick`; `route.sqf:31–34,243–262`, `route_aim`. Immediate collision braking is fair. The route planner can read the actual lateral position of a concealed man roughly 3.5 m ahead and choose a side 1.1 or 1.7 m around him. It also runs before a routed launch. `step_shut` is a pre-stride/retry check, while the running step checks toward its mark at 437. The residual leak is advance steering rather than contact avoidance itself. |
| 33 | **NARROWER** | `task.sqf:1247–1315`, `cover_exit_reason`; `blind_hold.sqf:71–93,137–166`, `squad_contact`, `blind_situation`; `corner.sqf:368–385`, `corner_threats`; `initiative.sqf:54–66`, `initiative_target`; `halt.sqf:64–90,135–136`, `halt_try`; `geometry.sqf:104–113,204–209`, `perceived_contact`, `observe_focus`; `predicates.sqf:287–292,519–527`, `search_source_allowed`, `may_look_at`; `voluntary.sqf:161–167`, `initiative_try`; `maintenance.sqf:114–127`, `chase_allowed`. Live death can remove a remembered threat. It can release a quiet hold or suppress another action. Captivity and hostility checks also enforce mission protection. Neither every life check nor every exit is a tactical leak. Ordinary hold freshness is 10 s, halt freshness 60 s. |
| 34 | **NARROWER** | `event_handlers.sqf:172–185`, `eh_suppressed`; `grenade_evade.sqf:62–95`, `grenade_evade`. A nearby grenade is an adequate cue. The thrower's actual side determines whether bCombat releases restrictions. It gives no location and orders no escape direction. The hidden identity dependency matters if a non-hostile or misidentified thrower reaches the handler. `docs/checkpoint_roadmap_2026_12.md:1829–1837` records the nearby enemy grenade event and intentional friendly exclusion, without establishing identical delivery for every side. |

## 3. The six cross-function chains

| # | Verdict | What survives the caller trace |
|---|---|---|
| 1. Direct line of fire and sidestep | **NARROWER** | `geometry.sqf:504–525,775–867,873–886`; `task.sqf:714–759,916–945`; `suppression.sqf:1395–1446`. Weak sight at one of the fire callers can propagate into a live endpoint and movement. A clear line never invokes sidestep search. The actual move needs the much narrower blocker and ownership conditions in row 23. Both settings default off. |
| 2. Incoming fire to four reactions | **NARROWER** | `suppression.sqf:519–548,602–626,647–738`; `fsm.sqf:145–172`. The underlying leak is real. Gemini's data flow is inaccurate. `danger` remeasures distance, `suppression_step` receives an actor and casts a new ray, helpers measure their own distance and angle, and victim fire gets the precomputed values. Cover outcome does not gate helper response. |
| 3. Frag selection to scheduled throw | **LEAK** | `grenades.sqf:104–147`; `task.sqf:197–223,381–383,3278–3357`. The upstream dated estimate does not follow the throw into execution. The live actor does. The permission checks during loading do not stop hidden tracking. This chain is more consequential than the envelope read alone. |
| 4. Fire task to unheld peek | **LEAK** | `task.sqf:503–536,550–619,1873–1876`. Startup calls the peek controller **before** the first ordinary engagement check. An assumption of previously established sight is therefore untenable. Held opening proposals use `opening_probe` instead. |
| 5. Visibility to fire-pause choice | **NARROWER** | `task.sqf:869–885,908–916,968–1011,1044–1065`. The live range and angle can affect ordinary engagement. The `aimPos` cover test specifically occurs for a moving soldier in the default speed-mode branch, outside the MG/all-overwatch exceptions, when deciding a new pause under a free order. It can change a moving shot into a full stop. Many engagements never reach that read. |
| 6. Smoke and pursuit accepting heard shots as sight | **WRONG** | `grenades.sqf:154–185`, `smoke_fix`, `smoke_exposure`, reject the proposed within-50 m case. `geometry.sqf:131–140,188–228`, `sight_fix`, `observe_focus`, could accept a sufficiently accurate, newly dated estimate with an open rear ray. The nearby-fire experiment's unrelated listeners had error 55, which fails. An accurate prior squad report could make the combination possible. No cited probe establishes the full combination or shows that adding a facing test closes every stale-clock case. |

## 4. Cues denied to soldiers

Here FAIR means the underlying cue is reasonable for a player. It identifies a possible cost of the mod's stricter rules.

| # | Verdict | Assessment |
|---|---|---|
| 1. Visible silenced shooter | **FAIR** | `suppression.sqf:354–366,431–435`, `react_return_fire`, `react_watch_six`; `geometry.sqf:422–437`, `reveal`; `weapons.sqf:74–92`, `weapon_is_silenced`. All three named mechanisms reject a silenced weapon even in clear frontal view. Hit return, danger fire, initiative and native fire remain possible. The sight confirmation veto matters only before both knowledge flags arrive. |
| 2. Turning toward rounds and holding against slow fire | **FAIR** | `geometry.sqf:251–302`, `fire_bearing_record`, `get_fire_bearing`; `utility.sqf:249–277`, `cover_anchor`; `task.sqf:1195–1198,1277–1305,3225–3238`, `cover_quiet_window`, `cover_exit_reason`, `task_move_to_cover`. No watch is issued from the bearing. It cannot itself keep the threat fresh. Actual quiet time is **4–6 s**, plus eligibility and review timing. A 5–6 s interval can expose some soldiers between shots. A universal four-second departure is wrong. |
| 3. A hit without a bearing or quiet reset | **FAIR** | `event_handlers.sqf:132–137`, `eh_hit`; `suppression.sqf:153–164,519–522`, `evasive_cover`, `bullet_incoming`. A hit updates `last_hit`, not `suppression_time`. It can reuse knowledge or a previous matching bearing, but creates no bearing. `combat_order.sqf:72–79` does count hits. `docs/checkpoint_roadmap_2026_12.md:371` has only one hit-without-pass sample. A hit justifies renewed danger, though a reliable hit direction is unverified. |
| 4. Universal 10/12/30 s memory cliffs | **WRONG** | Real action-specific cutoffs exist. `task.sqf:29,1288–1303` uses 10 s or 60 s at halt. `geometry.sqf:8,85–100` has a separate 12 s action limit and 60 s anchor rule allowing unknown age. `initiative.sqf:9,54–66` uses 30 s. `corner.sqf:378–383` can admit age −1. `blind_hold.sqf:71–93,137–166` uses both 10 and 30 s. No general forgetting occurs at any one boundary. |
| 5. Subsonic weapons completely silent | **WRONG** | `event_handlers.sqf:95–105`, `eh_fired`, really excludes **all** rounds at or below 360 m/s from the enhanced shot relay, including unsilenced weapons. `eh_suppressed:155–188`, `eh_hit:111–152` and native perception are separate. `docs/research/distant_and_silenced_fire.md:40–54` supports the enhanced-hearing gap. Complete silence across the game is unsupported. |
| 6. Close gunfire supplies no orientation | **FAIR** | `hearing.sqf:97–104,158–189`, `gunfire_raise`, `soundalert`; `fsm.sqf:118–142`, `alert_source`, `alert_raise`. Friendly reports pass a null actor, unknown hostile reports can have no anchor. The stored alert point has no tactical reader issuing a watch in this library. Leaders may separately investigate hostile sounds beyond 25 m. Ordinary listeners miss an opportunity to orient. |
| 7. Distant sight retest | **FAIR** | `docs/research/sight_retest.md:17–49` measured 10.7–10.8 s delays after a small emergence at 52–180 m and about 20 s between stationary tests. `corner.sqf:582–638,1497–1502`, `corner_sight`, `corner_due`, `corner_tick_out`, already account for the delay. This is an engine limitation with conditional mod costs. The tested commands failed to force a retest. That does not prove no possible command ever could. |

### The three criticisms of the work plan

| Claim | Verdict | Assessment |
|---|---|---|
| Incoming fire is treated as the only small maintenance issue | **WRONG** | `docs/workpad/workplan.md:573,663,884`. The maintenance entry exists. The current plan also explicitly carries frag, incoming fire and unheld peeking for confirmation. The suggested ordering of repairs is an opinion, not a code finding. |
| The plan assumes raw engine memory needs no dated store | **WRONG** | `docs/workpad/workplan.md:545,902`. The premise has already been corrected. The danger of relying on a precise-looking old estimate is supported by `docs/research/engine_knowledge.md:81–101`. The necessity of Gemini's particular proposed implementation is not established. |
| Longer memory necessarily creates three minutes of death knowledge and frequent urban occupancy leaks | **WRONG** | `task.sqf:18–29,1288–1303,3234–3238`; `halt.sqf:34–42`; `corner.sqf:305–317`. Existing hold deadlines and knowledge windows differ. The current corner offer already filters enemies by remembered position. Longer memory could magnify some faults, depending on which consumers change. Neither the asserted duration nor frequency follows from current code. |

## 5. Friendly and neutral units, and dead bodies

I distinguish knowledge a player would genuinely have from a deliberate protection that uses more information. Some of the latter are technically broader than player knowledge and worth retaining.

### Friendly and neutral units

| # | Verdict | Assessment |
|---|---|---|
| 1. Protected line-of-fire objects and occupants | **NARROWER** | `geometry.sqf:447–465,532–596`, `lof_is_protected`, `lof_eval`. A physical muzzle obstruction is fair. Crew enumeration and the target's parent can protect invisible occupants. The predicate uses same group or actual side friendship, not an explicit captive test. No hostile passenger location becomes an aim target. Retain the safety protection. |
| 2. Nearby blocking squadmate | **FAIR** | `geometry.sqf:783–810`, `lof_find_sidestep_pos`. Exactly one living, dismounted squadmate within 3 m, moving under 0.35 m/s, has already blocked the shot. Position selects which side to try first. This is reasonable immediate coordination. |
| 3. Friendly firing-lane blockers | **NARROWER** | `cover.sqf:16–20,49–91,1229–1246`, `cover_lane_blockers`, `cover_lane_blocked`, `cover_evaluate`; `position.sqf:147,172`. Reads actual non-hostile positions and active group reservations. A hidden civilian or ally can remove the engagement bonus or exclude a voluntary firing position. The lane is up to 50 m beyond the candidate. It does not supply a hostile point. |
| 4. Friendly and neutral occupancy | **NARROWER** | `cover.sqf:462–470`, `cover_is_occupied`; `corner.sqf:305–317`, `corner_free`; `hop.sqf:121–140,338–339`, `hop_men_in_lane`, `hop_path_clear`. Immediate anti-stacking is fair. Advance knowledge of a hidden civilian or unrelated friendly is still extra information. This is primarily a movement-safety exception. |
| 5. Friendly grenade clearance | **NARROWER** | `grenades.sqf:19–49`, `throw_envelope`. The exact `nearestObjects` and `countFriendly` check can veto a blind throw because of an unseen friendly. Keep its protective purpose. The hidden enemy supplying its centre is the separate, serious leak in row 2. Gemini's assertion about `countFriendly` covering civilians under particular friendship rules is unverified in the records I read. |
| 6. Squad and leader state | **FAIR** | `maintenance.sqf:39–71`, `unstuck_unit`; `movement.sqf:70–107`, `move_team`; `task.sqf:1203–1214`, `cover_is_covered`; `predicates.sqf:302–320`, `in_formation`; `blind_hold.sqf:53–110`, `squad_eyes`, `squad_contact`, `squad_view_age`. Formation, orders, nearby firing and shared contacts are reasonable squad information. Research demonstrates position sharing. It does not demonstrate that every field of another member's state is literally communicated. |
| 7. Player-distance detail limit | **FAIR** | `predicates.sqf:9–65`, `get_player_positions`, `is_near_player`, `is_in_detail_range`; `addons/main/config.sqf:36–43`. The 1250 m default considers any qualifying player, including enemy players. It returns a cached detail decision without a tactical direction. It can materially disable reactions when nobody is near. A distant sniper does not cause degradation if another player is close. |
| 8. Vehicle wrecks | **FAIR** | `cover.sqf:1045–1061`, `cover_collect`. Dead land and air vehicles enter the hard-obstacle collection. This is physical cover geometry. No living enemy or crew location is inferred by this branch. |

### Dead bodies

| # | Verdict | Assessment |
|---|---|---|
| 1. Bookkeeping and passability | **FAIR** | `addons/main/XEH_postInit.sqf:37–43`, Killed handler; `cover.sqf:375–399,462–470`, `cover_blacklist_purge`, `cover_is_occupied`; `hop.sqf:121–138`, `hop_men_in_lane`; `predicates.sqf:98–102`, `is_leaderless`. These release records, exclude dead occupants and protect order delivery. `docs/research/leaderless_squad.md:7–13` establishes the leaderless-order problem. The life filters alone do not prove all corpse geometry is passable. |
| 2. Engine-reported casualty | **FAIR** | `fsm.sqf:196–208,226–232,288–298,325–343`, `process_danger_queue`. Cause 5 adds configured casualty alertness, default 25, with no enemy anchor. Cause 6 is skipped. `docs/research/event_delivery.md:355–364` found casualty alerts on exposed survivors, with the attributed killer still unknown. Handling the casualty does not itself reveal that killer. |
| 3. Silent friendly death | **NARROWER** | `event_handlers.sqf:115–121`, `eh_hit`; `combat_order.sqf:63–79,83–121`, `combat_order_stir`, `combat_order_last_stir`, `combat_order_wait`. A fatal hit above 0.01 from an unknown or hostile source stamps the local group even without a survivor's cue. It can restart the **45 s** quiet period for an existing bCombat COMBAT order. No new escalation, location or target. `docs/plans/combat_handback.md:132` confirms fatal Hit delivery in six observed cases. |
| 4. Unseen enemy death | **NARROWER** | See row 33 and `task.sqf:1498–1605,1611–1686`, `task_rejoin`. The death read is real. A normal threat-loss exit waits for the minimum hold, suppression ≤25, quiet and absence of a replacement threat. Dev Cover can retain the hold from squad information. A selected exit need not produce an immediate movement command. `docs/research/combat_alarm.md:143` observed knowledge 4 after death, although this does not establish the complete hidden-death `targetKnowledge` transition. |

The report's reference to “Table row 26” for deaths is erroneous. The corresponding table row is 33.

## 6. The five findings and their proposed demonstrations

The findings deserve separate judgements because Gemini presents the predicted outcomes as certain.

### 1. Hidden frag tracking — **LEAK**

`grenades.sqf:112–147`, `handle_grenade`, and `task.sqf:3278–3357`, `task_throw`.

The strongest finding. The hidden velocity veto is explicit, and the final bearing is unambiguously live.

There is already experimental evidence for the eligibility problem. `docs/plans/perceived_evidence.md:410` records an identical injected two-second report with blocked VIEW. Moving the actual actor between 34, 40, 52, 65 and back to 34 m produced three acceptances and two refusals. The queue was intercepted. It did not measure release tracking.

Gemini's proposed bearing demonstration has four weaknesses.

- `reveal 4` alone does not supply the required timestamps.
- A brief exposure does not guarantee acquisition or `nearTargets` membership.
- The load wait has a five-second **maximum**. A loaded grenade can be ready immediately, and the angle condition expires after 0.6 s.
- Observing the task handle does not establish that range sampling has happened or that release remains pending.

The 31° change follows from the proposed geometry if the target moves between those reads. The actual grenade direction and landing remain unverified.

### 2. Incoming fire and instantaneous rear engagement — **NARROWER**

`sup­pression.sqf:24–65,343–485,492–626,647–738`, `calc_bullet_penalty`, `react_return_fire`, `react_watch_six`, `bullet_incoming`, `bullet_react`, `suppression_step`; `hearing.sqf:18–43`, `danger`; `event_handlers.sqf:111–152`, `eh_hit`.

The geometry and rear-target dependencies exist. All three proposed lanes need qualification.

- **Distance lane.** With the proposed 1.5 m pass, skill 0.2, unknown shooter, 180° angle and level ground, the default penalty formula gives approximately 10 exposed, 8 softly screened and **5 behind hard cover**. The hard-cover result fails the strict `>5` escalation gate at both distances. The proposed 240/260 m difference therefore depends on the cover classification and current group state.
- **Helper lane.** The archived reveal measurements in `docs/checkpoint_roadmap_2026_12.md:375` put reveal values 1–2 in the approximately 5 m error band. Gemini assumes `reveal 2` gives precision below 2. That is unsupported and likely defeats its own demonstration. A real shared precise contact is a better-established case.
- **Hit lane.** A sufficiently precise existing contact, open rear ray and non-displacing cover outcome can request priority-11 fire. The soldier need not have personal sight. A queued task does not demonstrate an instantaneous turn or shot.

The victim's reaction, the group's escalation and the helpers' fire are three independently conditional effects.

### 3. Unheld firing peek — **LEAK**

`task.sqf:550–603`, `task_fire_update_peek`; `geometry.sqf:345–367`, `muzzle_probe_clear`.

Both alleged live endpoints exist. The first decides whether an existing peek continues and the second whether a higher stance is worth entering.

The predicted `"Middle"` result is unreliable. `movement.sqf:5–13` gives a crouching muzzle probe height of **0.82 m** and an eye height of **1.05 m**. A nearby 0.9 m wall can pass the crouching-eye test while still failing the crouching-muzzle test. The soldier could require `"Up"`.

Also, an immediate enemy teleport may change the perceived estimate. `docs/research/engine_knowledge.md:53–62` measured exactly that problem. The comparison needs an unchanged perceived point and separately established lower and raised muzzle clearance.

### 4. Instant 360° acquisition in fire and peek loops — **NARROWER**

`task.sqf:887–964,1058–1114,1835–1858,1912–1941,3591–3638`, `task_fire_engage`, `task_fire`, `task_peek`.

The critical read is confirmed for ordinary fire tasks and free shifts. The soldier can obtain an accurate new direction from the live actor without facing that direction.

The word *instant* overstates it.

- A free shift ordinarily samples at 0.3 s intervals and still checks whether it can stop and act.
- An ordinary fire task normally samples at one-second intervals. Re-engagement follows a visibility transition. A continuously true state does not repeat every target command.
- Held edge walks and deliberate openings have different checks.
- Teleporting an enemy 80–160 m is an especially poor control for the sight-retest claim. The recorded displacement rule brings a new test forward after approximately 2 m.

The code establishes an unjustified **target order opportunity**. It does not establish Gemini's proposed first-shot timings.

### 5. Immediate blind release and hidden occupancy — **NARROWER**

`task.sqf:1247–1315,1556–1605`, `cover_exit_reason`, `task_rejoin`; `cover.sqf:462–470,532–547,780–804`, `cover_is_occupied`, `building_position_eval`, `cover_eval_outdoor`.

The two halves differ considerably.

- **Death.** Gemini's 5.5 s comparison can return the predicted reasons if the minimum hold has passed, suppression is low, there is no other fresh enemy, the surviving enemy retains a dated fix, and the hold is anchored without another release reason. That demonstrates conditional early threat loss. A corpse does not release a hold at the moment of death.
- **Occupancy.** A living enemy on the candidate spot changes the occupancy predicate even with zero knowledge. This is straightforward. The full solver also needs a legal, protected, reachable candidate and no earlier cover veto. An occupancy change alone does not guarantee the predicted winner in the control.

The proposed tests do not establish the frequency or accumulated cost of either fault.

### A separate problem with the proposed tests

The report's harness preamble at line 161 is wrong. `tools/AGENTS.md:32–45` and `tools/test_harness/bcombat_test.VR/tests/helpers.sqf:17–93` use `BCT_assertTrue`, `BCT_waitUntil`, `BCT_spawnUnit` and related helpers. The named `BCT_begin`, `BCT_group`, `BCT_unit`, `BCT_wait`, `BCT_assert` and `BCT_end` definitions were absent from the harness search.

The five demonstrations are scenario sketches. None is an executed result.

---

## A. Leaks worth repairing

Ranked by the power of the information and the likely consequence when used. The ranking is my judgement from code and existing records. It is not a measured prevalence ranking.

| Rank | What the soldier gains | Smallest repair in words | Visible regression risk and measurement |
|---|---|---|---|
| **1. Hidden frag tracking** | Knows whether a hidden opponent moved, mounted or changed elevation, and can turn the grenade toward his new position. | Carry the dated perceived point through eligibility, envelope, watch, distance and final bearing. Preserve real obstruction and friendly protection. | **High.** Fewer useful throws or more wasted and dangerous throws. Measure eligible, queued, issued and released throws separately, landing error to the justified point, wall strikes, enemy effects and friendly casualties. |
| **2. Rear acquisition and reacquisition** | Can identify the precise current direction of an unseen assailant or flank contact and receive a target order. A helper can do so without its own sight. | Require evidence appropriate to the soldier actually receiving the target order. Keep an unconfirmed watch on a perceived point. Apply the same boundary on refresh and reacquisition. | **High.** Slower reactions to genuine close threats and shorter openings. Measure rear versus frontal turns, personal sight, first order, first round, hits, missed opportunities and support-fire participation. Preserve separately the existing report-look rule. |
| **3. Incoming-fire geometry** | Knows exact shooter range, bearing, relative height, current screening and silencer state when a passing round supplies much less. | Use the round's direction and perceived placement for directional reactions. Remove exact hidden-distance and equipment dependencies from unrelated response choices. | **High.** Weaker suppression, poor cover selection, slow sniper response or excessive COMBAT escalation. Measure matched passes across range, elevation, weapon and screening, penalty, posture, cover starts/arrivals, group escalation, return timing and route progress. |
| **4. Exact investigation destinations** | Locates an unseen muzzle to the square metre and can send two scouts there. | Keep an acoustic uncertainty bound through destination selection, including the rejected-scatter fallback. | **Medium–high.** Less purposeful investigation or fewer scouts reaching useful ground. Measure destination error, admission, arrival, renewed contact, search duration and waypoint interference. |
| **5. Unheld peek geometry** | Knows whether a concealed opponent has moved somewhere a rise would no longer expose him. | Use the perceived anchor for both projected eye rays, as the held branch already does. | **Medium.** More empty rises and exposure to other enemies. Measure rises attempted, reached, sight gained, shots, time exposed, hits taken and muzzle obstruction. |
| **6. Hidden occupancy and advance steering** | Rejects cover and routes because of men he has never discovered. Can choose their precise passing side. | Use perceived enemies for advance occupancy and planning. Retain immediate collision protection. Include the geometry probes identified in D. | **High for movement reliability.** Clipping, collisions, failed arrivals and sudden stops. Measure candidate changes, selected routes, launch refusals, brakes, overlaps, arrival and time under exposure in crowded towns. |
| **7. Unseen deaths** | Can abandon a threat, burst, search or position trip earlier than his evidence warrants. | Separate eligibility to target a living actor from expiry of the remembered threat or place. First establish what the engine reports after an unseen death. | **Medium–high.** Soldiers may stare at corpses, waste ammunition or refuse to regroup. Measure matched hidden death, visible death and surviving withdrawal, including hold duration, bursts ended, trips interrupted and time back on orders. |
| **8. Secondary range, visibility and identity decisions** | Changes stance, recovery, pursuit and alertness from hidden geometry or exact faction identity. | Use the corresponding perceived range, point and identification evidence. Keep mission and friendly-fire safety independent. | **Low–medium individually.** Changes to close-range crouching, recovery, investigation and combat duration can accumulate. Measure posture distribution, recovery time, chase vetoes, combat hand-back and reactions to ambiguous sounds. |

Two existing records help size these priorities.

- `docs/research/throw_at_wall.md:5–9` found 325 grenades in close fights but almost none in the large benchmark fights. A broad benchmark alone could easily miss the most serious grenade fault.
- `docs/research/unseen_suppress.md:48–64` recorded 928 of 969 bursts beginning without a view in its 24v24 runs. About 90% of unseen rifle bursts produced no round. This substantially reduces the expected firing consequence of some suppression leaks, while leaving their interruption and movement effects worth checking.

Neither study measures the isolated repairs above.

## B. Claims to set aside

I would avoid spending repair effort on the following as described by Gemini.

- **The unused shooter position in `eh_suppressed`.** `event_handlers.sqf:188` passes it, `suppression.sqf:497` accepts it, and no decision reads that parameter. The separate live shooter queries are the problem.
- **Projectile bearing as such.** The charter explicitly permits this protective estimate. Its range model remains a modelling assumption with known limitations.
- **Smoke tracking an enemy like a frag.** Smoke uses the frozen perceived aim and independently revalidates observation. The within-50 m example cannot pass.
- **Every danger-queue engagement.** The frontal, precision and VIEW checks are meaningful evidence. There is no demonstrated wall-firing path in the queue dispatcher itself.
- **`reveal` as a general unseen-target boost.** The current implementation is confined to a narrow, dated, visible registration gap.
- **The guarded opening as ordinary 360° acquisition.** `opening_view` requires an achieved posture, facing, a remembered-point match and extra personal sight for report looks.
- **Physical map projections, wrecks, nearby collision checks and ordinary squad coordination.** These are legitimate uses of geometry or coordination.
- **Friendly and captive safety checks.** Some use more information than the player would possess. Their protective purpose warrants retaining them. They should not be confused with tactical enemy targeting.
- **A universal immediate death release, universal memory expiry or guaranteed 180° snap.** None follows from the code.
- **The current work plan's alleged refusal to retain dated memory.** It has already been corrected.

## C. Where the soldier knows less than a player

| Restriction | Cost |
|---|---|
| A visible silenced opponent still fails three response paths. `suppression.sqf:354–356,431–435`, `geometry.sqf:432–436`. | The soldier can look directly at an exposed shooter and receive neither the immediate near-miss response nor supporting fire. |
| No deliberate look along an unplaced fire bearing. `geometry.sqf:285–302`, `utility.sqf:263–277`. | A soldier can shelter in the correct direction without turning to identify the source. |
| A bearing alone cannot renew a hold's threat memory. `task.sqf:1280–1303`. | Slow, accurate incoming fire can leave a gap in which he resumes movement. |
| Hits neither create a rough bearing nor reset the ordinary cover quiet clock. `event_handlers.sqf:132–137`, `task.sqf:1280`. | A wounded soldier can resume an old quiet-time schedule despite a new impact. Previous passes and high suppression partly mask this. |
| Enhanced hearing excludes rounds ≤360 m/s and silenced weapons. `event_handlers.sqf:95–105`. | Nearby unsilenced slow-weapon reports and audible suppressed reports can supply no enhanced hearing response. |
| Hearing provides alertness without ordinary directional attention. `hearing.sqf:97–104,171–189`. | Squadmates may become alert without looking toward a close fight. |
| A precise squad report without personal/danger time fails several action gates. `geometry.sqf:20–34`, `grenades.sqf:131–135`, `initiative.sqf:62–66`. | A soldier can already possess a useful reported place and remain unable to act on it voluntarily. |
| Action-specific short memory and delayed native sight refresh. `task.sqf:1288–1303`, `initiative.sqf:9,65`, `blind_hold.sqf:330–340`. | A remembered danger can lose influence quickly, while a genuine opening can close before Arma acknowledges it. |

The last two are trade-offs. The evidence supports their existence, without demonstrating that relaxing every restriction would improve play.

## D. Additional leaks and consequences Gemini missed

### 1. A hidden enemy can cancel initiative even when no replacement burst is allowed — **LEAK**

`addons/main/lib/suppression.sqf:394–420`, `react_return_fire`; `addons/main/lib/task.sqf:67–81`, `task_fires_at`, `task_yield_initiative`; `addons/main/lib/suppression.sqf:1485–1510`, `suppress`.

The standalone suppression branch tests live range and angle, generic ownership and precision below 10. It then **clears an existing initiative action before checking the target's 12-second freshness** inside `suppress`.

A stale, technically precise hidden shooter can therefore determine whether an initiative action is interrupted. The replacement burst can fail, and the return-fire check clock is still stamped.

This is a genuine behavioural consequence even when the burst fires no round. It belongs with A2–A3.

### 2. The line-safety comparison can inspect an entirely occluded original target — **LEAK**

`addons/main/lib/task.sqf:1835–1858`, `task_fire`; `addons/main/lib/geometry.sqf:504–505,542–549,628–637`, `lof_resolve_endpoint`, `lof_eval`, `is_lof_clear`.

When a different assigned target is visible but its line is blocked, the startup comparison asks whether the **original** target's line is blocked too.

That second call requests a direct object endpoint. It has no preceding visibility check on the original target. A hidden enemy's actual aim position relative to a friendly blocker can therefore determine which enemy is selected.

This survives even a repair confined to facing checks on the assigned target. It requires the optional line-safety setting.

### 3. The line-safety monitor can initiate movement using stale visibility — **NARROWER**

`addons/main/lib/suppression.sqf:1117–1120,1395–1446`, `lof_ensure_pfh`, `lof_pfh_tick`; `addons/main/lib/task.sqf:714–759,1922–1940`, `task_fire_try_sidestep`, `task_fire`.

During a fire task the 0.2 s monitor trusts the cached `visible` flag. The task ordinarily refreshes that flag once per second.

An enemy moving behind cover between checks can still supply a live endpoint to the safety monitor and potentially a new 2–2.5 m sidestep. This is stronger than the post-task firing inhibit Gemini described.

Both optional settings and all the sidestep conditions must hold.

### 4. A hidden death can terminate an already running positioning trip — **LEAK**

`addons/main/lib/predicates.sqf:287–292,779–796`, `search_source_allowed`, `position_travel_intact`; `addons/main/lib/task.sqf:2410–2414,2488–2491,2612–2615,2910–2917`, `task_move_to_cover`.

Voluntary positioning travel continuously checks the underlying enemy's actual life state through `search_source_allowed`.

A death that the travelling soldier cannot see can end continued movement eligibility during either a hop or the ordinary travel loop. This goes beyond dropping a future candidate or ending an existing hold. A driven hop can be stopped in progress.

The exact resulting movement depends on task cleanup and native orders.

### 5. A hidden death can end a running suppressive burst — **LEAK**

`addons/main/lib/suppression.sqf:1125–1163,1168–1207`, `suppress_burst_owned`, `suppress_burst_end`, `suppress_burst_tick`; `addons/main/lib/geometry.sqf:659–667`, `lof_retire_suppress`.

An always-on monitor checks the enemy's life state every 0.1 s during a managed burst. Death ends the burst, issues `suppressFor 0` when still owned and releases the fire task's burst timer.

This operates even with optional line safety disabled. The advantage is knowing when to stop spending time or ammunition on an unseen opponent. Its practical firing effect is probably modest given the recorded silent-burst rates.

### 6. A grenade explosion can identify its invisible thrower to the hearing logic — **NARROWER**

`addons/main/XEH_postInit.sqf:56–59`; `addons/main/lib/hearing.sqf:106–150,158–189`, `hearing_leader`, `soundalert`.

The grenade relay correctly supplies the explosion point. The listener then evaluates hostility, precision, visibility and competing target identity against the **thrower**, before separating grenade and gunshot background alertness.

Consequently, two identical explosions at the same place can produce different leader reactions because an unseen thrower is differently known, visible or assigned. A player can locate the blast without identifying who threw it.

The investigation destination in this case is based on the blast, so this is an identity dependency rather than an exact thrower-position pursuit.

### 7. Removing the advance man scan alone would leave another occupancy channel — **NARROWER**

`addons/main/lib/hop.sqf:239–247,253–278,338–359`, `hop_ray_blocked`, `hop_capsule_clear`, `hop_path_clear`.

The direct hop also casts GEOM rays with men included by default, plus vertical obstruction rays without a man filter. `docs/checkpoint_roadmap_2026_12.md:1398` records that standing men have substantial GEOM collision surfaces.

An unseen body can therefore obstruct a pre-move geometry query independently of the explicit `nearEntities` test. The route version already passes the exclusion argument in `addons/main/lib/route.sqf:66–79`, `route_lane_clear`.

This is principally a warning about the scope of the proposed occupancy repair. Its frequency and independent contribution are unmeasured.

---

**Overall judgement:** Gemini's audit is useful as a source inventory. Its strongest cases survive caller tracing, and some are already supported by earlier repository experiments. The consequential distinction is whether the soldier merely reacts to a legitimate cue, or whether the code lets him discover something new about the actual enemy from that cue. The clearest violations are the hidden grenade endpoint, rear target orders, live incoming-fire geometry, exact acoustic destinations and the unheld peek. The remaining cases deserve narrower treatment, especially where mission safety, physical collision protection or engine timing are involved.
