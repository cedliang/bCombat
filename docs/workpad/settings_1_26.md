# bCombat 1.26 settings and public documentation audit

[Back to the desk](README.md) · 15 December 2026 · Consult this inventory when reviewing a setting or its description. The [registration source](../../addons/main/config.sqf) and the code using each value determine current behaviour. This snapshot can be retired after the open findings have a home.

Static review of `9ad144b48a22e056dc0c54e07a79a71dbecd2601`. All references point to that revision. No builds, playtests, network tests, launcher checks or external dependency checks were performed.

## Findings for players and mission makers

- **Halt Cover for Player Squads has no normal entry point.** The sole production call to `bcombat_fnc_halt_try` is inside the AI-led branch of `maintenance.sqf` lines 229–246. The helper and setting exist, but enabling the option alone cannot deliver the advertised behaviour. Reactive Cover for Player Squads has a separate path.
- **Enabling and disabling features.** The master switch is checked by code. It cannot uninstall the configured danger FSM. Its fallback can signal and pause a unit. Out-of-scope cover holds are revisited on maintenance checks. Some feature switches govern the start of an action only. See `config.cpp` lines 35–42, `fsm/danger.fsm` lines 30–90 and 125–149, `lib/maintenance.sqf` lines 252–292.
- **Installation and MP.** The patch declares Arma 3 2.22, A3_Characters_F, CBA_Extended_EventHandlers and cba_main. The package list is in `.hemtt/project.toml`. Use the same mod and CBA_A3 on the server, clients and HCs for full coverage. AI decisions run on the owner. The server has a conditional fallback for remote players without the mod, which depends on receiving the event and projectile. It cannot provide the mod to an unmodded AI owner. See `config.cpp` lines 3–13, `lib/predicates.sqf` lines 120–149, `lib/event_handlers.sqf` lines 62–105 and `XEH_postInit.sqf` lines 44–65.
- **Configuration.** CBA registration and runtime helper arrays are visible here. CBA file-loading requirements, precedence and force syntax belong to CBA and are outside this source-only audit. bCombat does not execute the legacy override file. The server logs a migration warning only with file patching enabled and the file present. The unconditional startup log includes role, version, master switch, detector, debug flags, levels and file patching. It omits detail distance and most gameplay settings. See `XEH_postInit.sqf` lines 11–33.
- **Mission scope.** `bcombat_allowed_sides`, `bcombat_allowed_groups` and `bcombat_allowed_units` are runtime arrays, separate from Addon Options. All empty permits every otherwise eligible unit. Any matching side, group or unit suffices. Make those values available wherever AI may be local, including later arrivals. See `XEH_preInit.sqf` lines 36–39 and `lib/predicates.sqf` lines 101–149. Group behaviour can still change through eligible members. See `lib/hearing.sqf` lines 18–40.
- **Legacy claims.** The old example names danger cause 9 as the bullet detector. That cause is skipped. The Suppressed handler also releases bCombat restrictions near a reported enemy hand grenade, without ordering an escape. The wait has an eight-second cap per new grenade. See `lib/fsm.sqf` lines 206–218, `lib/event_handlers.sqf` lines 144–178 and `lib/grenade_evade.sqf` lines 13–16 and 62–90.
- **Old feature notes.** The historical single morale channel, fixed stress bands, fixed fire task timing, suppression.fsm and fixed 400 m hearing cap are misleading for this release. Alertness affects cover choices and some events open posture windows. Suppression can lower aimingAccuracy and spotDistance. See `lib/fsm.sqf` lines 20–113, `lib/utility.sqf` lines 273 and 414–419, `lib/suppression.sqf` lines 890–927 and `lib/task.sqf` lines 602–617 and 1388–1395. The active tasks also include a peek. The hearing divisor is covered below.
- **Orders and limits.** bCombat direct fire, frags and searches require YELLOW or RED at both group and unit level. Defensive smoke has different guards. An active MOVE waypoint bars its leader from starting a search while eligible members may still search. Free AI formation followers can renew a formation order on a long MOVE. See `lib/predicates.sqf` lines 67–71, 290–314 and 406–429, `lib/task.sqf` lines 633 and 2205–2219. Avoid absolute promises about AI locks, safety, performance at a specific unit count, visibility of every stimulus, or compatibility with arbitrary AI or equipment mods.

## Settings inventory

All 82 registrations in `addons/main/config.sqf` have distinct keys. The 27 entries under **bCombat** and 50 gameplay entries under **bCombat Advanced** use CBA global flag 1. The five diagnostics use flag 0. The 49 sliders, 30 checkboxes, two lists and one text box all have code references. The 20 array-backed sliders match their initial array indexes in `XEH_preInit.sqf` lines 70–78 and their update callbacks. A code reference alone does not establish reachability or prove live behaviour.

The registration number is the variable name's line in `addons/main/config.sqf`. Source references use file stems in `addons/main/lib` unless a path or XEH file is named. Slider bounds describe the control. Individual actions may require strict inequalities. Interface means single player, hosted server or player client. Headless includes dedicated servers and HCs.

### bCombat · Core & Performance

| Line | Addon Options label and key | Default | Control | Consumer behaviour and limits | Sources |
| ---: | --- | --- | --- | --- | --- |
| 24 | Enable bCombat<br>`bcombat_enable` | true | Checkbox | Enables the main logic. Maintenance initializes missed units when enabled and checks lingering holds after disable. The fallback danger FSM remains installed. | maintenance 183–191,252–292<br>fsm 418–447 |

### bCombat Advanced · Core & Performance

| Line | Addon Options label and key | Default | Control | Consumer behaviour and limits | Sources |
| ---: | --- | --- | --- | --- | --- |
| 33 | Detail LOD Distance (m)<br>`bcombat_degradation_distance` | 1250 | Slider -1–5000 | Distance from nonvirtual player bodies. No such player means reduced detail everywhere unless negative. The shooter gates sound relays. Ordinary maintenance and hit penalties still run. | predicates 9–64<br>event_handlers 62–72,108–126<br>suppression 463–469 |
| 50 | Danger Event Max Distance (m)<br>`bcombat_danger_max_distance` | 1250 | Slider -1–5000 | Event position cutoff for the detailed queue. Negative removes this cutoff. Separate hit and near-pass handlers remain. | fsm 215–232 |
| 59 | Combat Escalation Distance (m)<br>`bcombat_danger_distance` | 250 | Slider 0–1000 | Affects combat escalation for heard events and specific threats, and near-pass timing. Queue alerts can escalate with no enemy argument, bypassing this limit. | hearing 26–39,113–123<br>fsm 325–343<br>suppression 496 |
| 68 | Incoming Bullet Cooldown (s)<br>`bcombat_incoming_bullet_timeout` | 0.1 | Slider 0.05–2 | One near-pass response per window. A closer pass can still increase suppression. | suppression 449–452,480–541 |
| 77 | Danger FSM Throttle (s)<br>`bcombat_danger_fsm_timeout` | 0.1 | Slider 0.05–2 | Delay before revisiting queued events on the detailed path. | fsm/danger.fsm 201–225 |
| 86 | Maintenance Tick Interval (s)<br>`bcombat_features_clock` | 3 | Slider 0.5–10 | Sleep interval for background maintenance, including rejoin and formation refresh. Also sets the lifetime of player and detail caches. | maintenance 229–246,277–292<br>predicates 31,60 |

### bCombat · Combat & Fire

| Line | Addon Options label and key | Default | Control | Consumer behaviour and limits | Sources |
| ---: | --- | --- | --- | --- | --- |
| 104 | Immediate Return Fire<br>`bcombat_allow_fire_back` | true | Checkbox | Gates immediate return and its suppressive alternative after a near pass. A hit can separately start a fire task. | suppression 318–379<br>event_handlers 128–141 |
| 113 | Squad Mutual Support Fire<br>`bcombat_allow_fire_back_group` | true | Checkbox | Independent response by eligible local squadmates who can see the shooter. Requires sufficiently precise shooter knowledge by the soldier under fire. | suppression 392–431,578–587 |
| 140 | Suppressive Fire<br>`bcombat_allow_suppressive_fire` | true | Checkbox | Allows bursts on sufficiently recent knowledge. Does not control incoming suppression. | suppression 359–378,1456–1473<br>task 770–781<br>initiative 186–193 |
| 201 | Moving Overwatch Fire<br>`bcombat_allow_overwatch` | true | Checkbox | Special pause for advancing AI formations. Ordinary pauses, including machine gunners on NORMAL, remain possible with this off. | task 602–617,732–755 |
| 210 | Overwatch Eligible Units<br>`bcombat_overwatch_mode` | 0 (Machinegunners only) | List 0 = Machinegunners only, 1 = All units | All units also extends full NORMAL firing pauses beyond machine gunners when Moving Overwatch is on. | task 610,733–744 |
| 245 | Experimental: Friendly Line-of-Fire Safety<br>`bcombat_allow_lof_safety` | false | Checkbox | Optional lane checks for bCombat direct and suppressive fire. Native fire and throwables remain separate. | geometry 506,844<br>task 644–673,761–765<br>suppression 1475–1486,1508–1517 |
| 254 | Experimental: LOF Micro-Sidestep<br>`bcombat_allow_lof_sidestep` | false | Checkbox | Requires Friendly Line-of-Fire Safety. Direct fire only, low suppression (≤10), one nearly stationary squadmate within 3 m. Tries 2 and 2.5 m. | geometry 687–700,747–759,829,844–850 |

### bCombat Advanced · Combat & Fire

| Line | Addon Options label and key | Default | Control | Consumer behaviour and limits | Sources |
| ---: | --- | --- | --- | --- | --- |
| 122 | Support Fire Max Enemy Distance (m)<br>`bcombat_fire_back_group_max_enemy_distance` | 500 | Slider 0–1500 | Helper to shooter, with an additional weapon range check. | suppression 412–414 |
| 131 | Support Fire Max Squadmate Distance (m)<br>`bcombat_fire_back_group_max_friend_distance` | 250 | Slider 0–1000 | Helper to squadmate under fire. | suppression 412 |
| 149 | Suppressive Burst - Rifleman (s)<br>`bcombat_suppressive_fire_duration_infantry` | 1.5 | Slider 0–10 | Duration for weapons outside the MachineGun class. Zero prevents that burst. | weapons 94–104<br>suppression 370–377,1443–1446 |
| 162 | Suppressive Burst - Machinegunner (s)<br>`bcombat_suppressive_fire_duration_mg` | 4 | Slider 0–10 | Selected by current weapon classification, independent of unit role. Zero prevents that burst. | weapons 94–104<br>suppression 370–377,1443–1446 |
| 175 | Suppressive Fire Min Distance (m)<br>`bcombat_suppressive_fire_distance_min` | 50 | Slider 0–1000 | Range must exceed this value. Direct fire is a separate decision. | suppression 367<br>task 777<br>initiative 191 |
| 188 | Suppressive Fire Max Distance (m)<br>`bcombat_suppressive_fire_distance_max` | 300 | Slider 0–2000 | Range must be below this value. | suppression 368<br>task 776<br>initiative 192 |
| 219 | Overwatch Max Start Distance (m)<br>`bcombat_overwatch_max_distance_start` | 75 | Slider 0–500 | Start only inside this leader distance. | task 744 |
| 232 | Overwatch Max Catch-Up Distance (m)<br>`bcombat_overwatch_max_distance_end` | 150 | Slider 0–1000 | End when the distance is exceeded. Other conditions can end it earlier. | task 1388–1394 |

### bCombat · Targeting, Pursuit & Initiative

| Line | Addon Options label and key | Default | Control | Consumer behaviour and limits | Sources |
| ---: | --- | --- | --- | --- | --- |
| 269 | Auto-Targeting (Assign Targets)<br>`bcombat_allow_targeting` | true | Checkbox | Allows target assignment for direct fire, some suppressive bursts and RED initiative. Switching off leaves fire and watch actions available. | predicates 89–99<br>task 675–691,762<br>suppression 1492–1502<br>initiative 120,261 |
| 278 | Auto-Targeting for Player Squads<br>`bcombat_allow_player_group_targeting` | true | Checkbox | Also requires Auto-Targeting, permission to move and no living assigned target. Turning this off leaves other reactions and native targeting available. | predicates 89–99 |
| 313 | Pursue Hidden Targets (AI Squads)<br>`bcombat_allow_pursuit` | true | Checkbox | AI-led COMBAT, over 3 s since firing, nearest enemy also assigned, hidden and seen personally under 12 s ago. One advance per saved sight. | maintenance 101–140<br>movement 78–104<br>geometry 8,131–139 |
| 322 | Waypointless Pursuit & Investigation<br>`bcombat_allow_waypointless_pursuit` | true | Checkbox | Shared switch for pursuit and sound searches without an active waypoint. Each still needs its own feature. | movement 160–185<br>hearing 194–196<br>maintenance 95–98 |
| 340 | Initiative in Lulls<br>`bcombat_allow_initiative` | true | Checkbox | Stationary AI in AI-led COMBAT groups can engage, suppress, reposition or return focus to the engine. Additional permissions vary by action. | maintenance 229–246<br>initiative 94–158,186–193 |

### bCombat Advanced · Targeting, Pursuit & Initiative

| Line | Addon Options label and key | Default | Control | Consumer behaviour and limits | Sources |
| ---: | --- | --- | --- | --- | --- |
| 287 | Auto-Target & Waypoint Leash - Default (m)<br>`bcombat_targeting_max_distance_default` | 100 | Slider 0–1000 | Direct task assignment uses unit combat mode. Search bounds use combatMode and waypoint data. Other assignment paths omit this range. | task 683–690<br>movement 174–184<br>maintenance 95–98<br>suppression 1492–1497 |
| 300 | Auto-Target & Waypoint Leash - RED (m)<br>`bcombat_targeting_max_distance_red` | 250 | Slider 0–1000 | RED counterpart. The active-waypoint pursuit check also limits distance from the soldier, even with a positive waypoint radius. | task 685<br>movement 174–184<br>maintenance 95–98 |
| 331 | Waypointless Pursuit Radius (m)<br>`bcombat_waypointless_pursuit_radius` | 500 | Slider 0–1000 | Distance from pursuer to remembered point when no waypoint remains. Sound searches use a separate limit. | maintenance 95–98<br>movement 165–176 |
| 349 | Initiative Lull Delay (s)<br>`bcombat_initiative_lull` | 6 | Slider 2–30 | Base quiet period after fire, incoming fire or task end, scaled by disposition and retries. Evaluated on maintenance ticks. | initiative 43–55,164–173 |

### bCombat · Cover & Stance

| Line | Addon Options label and key | Default | Control | Consumer behaviour and limits | Sources |
| ---: | --- | --- | --- | --- | --- |
| 364 | Reactive Cover Under Fire<br>`bcombat_allow_cover` | true | Checkbox | Also required for Contact Cover, Halt Cover and initiative shifts. Smoke can still be considered with cover off. | movement 346–360<br>contact 19<br>halt 77<br>initiative 102<br>suppression 128–143 |
| 373 | Cover Eligible Units<br>`bcombat_cover_mode` | 1 (All units) | List 0 = Leader only, 1 = All units | Controls cover moves under fire and at a halt. Contact Cover requires All units. Does not restrict every stance adjustment. | utility 246–259<br>halt 72–77<br>contact 15 |
| 408 | Reactive Cover for Player Squads<br>`bcombat_allow_player_group_cover` | true | Checkbox | Allows eligible player-led AI subordinates to move to cover, subject to order checks and All units. | movement 332–360<br>utility 246–248<br>task 1072 |
| 417 | Experimental: Contact Cover<br>`bcombat_allow_contact_cover` | false | Checkbox | Experimental. AI-led formation followers moving with their leader in COMBAT, All units and reactive cover enabled. Looks for a 3–10 m move with hard protection. | contact 14–34,41–50<br>utility 346–357<br>halt 22–25 |
| 426 | Halt Cover<br>`bcombat_allow_halt_cover` | true | Checkbox | AI-led COMBAT groups. Checks settled leader, threat, slot and permission to move to cover. | maintenance 229–246<br>halt 48–103 |
| 435 | Halt Cover for Player Squads<br>`bcombat_allow_player_group_halt_cover` | false | Checkbox | **Ineffective in the normal loop.** The only call to halt_try is inside a branch excluding player leaders. Helper checks exist, but enabling the option cannot start the advertised move. | maintenance 229–246<br>halt 51–77<br>movement 273–281 |
| 444 | Direct Cover Hops<br>`bcombat_allow_direct_hop` | true | Checkbox | Short animation-driven cover runs up to 12 m when eligible. A new PATH or MOVE lock during a hop may be lifted on restore. | hop 19,401–405<br>predicates 158–161,344–364<br>task 1824 |
| 462 | Evasive Prone Rolls<br>`bcombat_allow_prone_rolls` | true | Checkbox | A possible animation when already prone, able to move, nearly stationary and exposed on a bullet or hit event. | suppression 641,675–700 |

### bCombat Advanced · Cover & Stance

| Line | Addon Options label and key | Default | Control | Consumer behaviour and limits | Sources |
| ---: | --- | --- | --- | --- | --- |
| 382 | Cover Object Search Radius (m)<br>`bcombat_cover_radius_object` | 40 | Slider 0–200 | Outdoor search cap for reactive and requested cover. Combined with building radius for zero-radius hold areas. Halt and Contact use separate search distances. | utility 336–370<br>movement 366–368<br>halt 97–103 |
| 395 | Cover Building Search Radius (m)<br>`bcombat_cover_radius_building` | 25 | Slider 0–200 | Zero skips building slots in reactive and requested searches. Halt and Contact still pass their own building radii. | cover 876–884<br>utility 336–370<br>halt 97–103 |
| 453 | Prone Stance Min Distance (m)<br>`bcombat_stance_prone_min_distance` | 50 | Slider 0–250 | Close enemies favour crouching during immediate suppression. Cover, movement and other posture checks may take precedence. | suppression 1579–1667 |
| 471 | Evasive Roll Probability<br>`bcombat_prone_roll_chance` | 0.03 | Slider 0–1 | Probability per eligible check. Additional clearance checks still apply. | suppression 685–700 |

### bCombat · Grenades & Smoke

| Line | Addon Options label and key | Default | Control | Consumer behaviour and limits | Sources |
| ---: | --- | --- | --- | --- | --- |
| 486 | Allow Hand Grenades<br>`bcombat_allow_grenades` | true | Checkbox | Frag selection in AI-led COMBAT groups with fire permission and a suitable carried throwable. Turning it off does not stop native AI throws. | maintenance 161–170,229–243<br>weapons 129–175 |
| 560 | Hand Grenades Only Without LOS<br>`bcombat_grenades_no_los_only` | true | Checkbox | Tests hard obstruction between aim points at selection. Visual concealment alone may not qualify. | grenades 132<br>geometry 333–337 |
| 569 | Allow Smoke Grenades<br>`bcombat_allow_smoke_grenades` | true | Checkbox | Defensive option on incoming fire with a visible, personally seen shooter within the last second. Can apply under hold fire, including eligible player-led AI. Requires FIREWEAPON. | suppression 128–132<br>grenades 147–199<br>task 2205–2219 |

### bCombat Advanced · Grenades & Smoke

| Line | Addon Options label and key | Default | Control | Consumer behaviour and limits | Sources |
| ---: | --- | --- | --- | --- | --- |
| 495 | Hand Grenade Min Distance (m)<br>`bcombat_grenades_distance_min` | 6 | Slider 0–100 | Strict lower bound at selection. | grenades 15,27–31,133 |
| 508 | Hand Grenade Max Distance (m)<br>`bcombat_grenades_distance_max` | 45 | Slider 0–150 | Strict upper bound, also used in the target search. | maintenance 165<br>grenades 27–31,112,133 |
| 521 | Hand Grenade Friendly Clearance (m)<br>`bcombat_grenades_distance_friendly` | 6 | Slider 0–50 | Friendly infantry and Car objects around target, excluding thrower. Checked at selection, no guarantee of landing clearance. | grenades 44–51,133<br>task 2205–2219 |
| 534 | Hand Grenade Unit Cooldown (s)<br>`bcombat_grenades_timeout_unit` | 15 | Slider 0–300 | Per-unit frag cooldown from the matching FiredMan event. | grenades 72–82<br>event_handlers 32–34 |
| 547 | Hand Grenade Group Cooldown (s)<br>`bcombat_grenades_timeout_group` | 10 | Slider 0–300 | Per-group frag cooldown. A positive value also reserves the slot for a pending throw. | grenades 72–94<br>event_handlers 32–34 |
| 578 | Smoke Grenade Min Distance (m)<br>`bcombat_smoke_grenades_distance_min` | 75 | Slider 0–500 | Both observed and estimated range must exceed the setting, with a separate 50 m floor. | grenades 28,154–159,174–178 |
| 591 | Smoke Grenade Max Distance (m)<br>`bcombat_smoke_grenades_distance_max` | 250 | Slider 0–1000 | Strict upper limit on estimated and observed threat range, independent of where smoke lands. | grenades 29,174–178 |
| 604 | Smoke Grenade Friendly Clearance (m)<br>`bcombat_smoke_grenades_distance_friendly` | 0 | Slider 0–100 | Checks friendly infantry and Car objects around the observed enemy, excluding the thrower. | grenades 44–46,177–178 |
| 617 | Smoke Grenade Unit Cooldown (s)<br>`bcombat_smoke_grenades_timeout_unit` | 30 | Slider 0–300 | Per-unit smoke cooldown from matching release, separate from frag. | grenades 72–82<br>event_handlers 25–34 |
| 630 | Smoke Grenade Group Cooldown (s)<br>`bcombat_smoke_grenades_timeout_group` | 10 | Slider 0–300 | Per-group smoke cooldown. Positive values reserve a slot while a throw is pending. | grenades 72–94<br>event_handlers 25–34 |

### bCombat · Awareness & Hearing

| Line | Addon Options label and key | Default | Control | Consumer behaviour and limits | Sources |
| ---: | --- | --- | --- | --- | --- |
| 649 | Enhanced Gunshot & Grenade Hearing<br>`bcombat_allow_hearing` | true | Checkbox | Requires a qualifying unsilenced shot above 360 m/s or a hand grenade event. Relay originates in detail range. Listeners need HEARING. | event_handlers 62–103<br>hearing 164–186 |
| 676 | Investigate Heard Gunfire<br>`bcombat_allow_investigate` | true | Checkbox | Enhanced Hearing can dispatch up to two free scouts to hostile gunshot or grenade events. Active MOVE excludes the leader as a scout. | hearing 132–145,190–235<br>predicates 409–429 |
| 694 | Confirm Visible Contacts<br>`bcombat_allow_reveal` | true | Checkbox | Visual danger causes only. Confirmation needs a visible, precise personal sighting within one second while engine knowledge is still registering. | fsm 283–285<br>geometry 386–402 |

### bCombat Advanced · Awareness & Hearing

| Line | Addon Options label and key | Default | Control | Consumer behaviour and limits | Sources |
| ---: | --- | --- | --- | --- | --- |
| 658 | Gunshot Hearing Distance Divisor<br>`bcombat_hearing_coef` | 2 | Slider 0.5–10 | Shot speed in m/s divided by this value. Higher means shorter range. | event_handlers 92–102 |
| 667 | Grenade Hearing Distance (m)<br>`bcombat_hearing_grenade_distance` | 250 | Slider 0–1000 | Radius for the hand grenade relay. Danger queue explosion handling is independent. | hearing 10–15<br>fsm 255–263 |
| 685 | Investigate Max Distance (m)<br>`bcombat_investigate_max_distance` | 250 | Slider 0–1000 | Leader-to-event range must be above 25 m and below this limit. Without a waypoint the limit also applies to scout destinations. | hearing 132–138,212–231<br>movement 165–176 |

### bCombat Advanced · Suppression

| Line | Addon Options label and key | Default | Control | Consumer behaviour and limits | Sources |
| ---: | --- | --- | --- | --- | --- |
| 708 | Near-Miss Bullet Penalty (%)<br>`bcombat_penalty_bullet` | 3 | Slider 0–100 | Scaled by pass distance, cover and skill. Final bullet penalty has a floor of 1 even if all bullet weights are zero. | suppression 33–57 |
| 717 | Flanking Fire Penalty (%)<br>`bcombat_penalty_flanking` | 5 | Slider 0–100 | Continuous angle weighting up to the rear value. | suppression 45 |
| 726 | Unknown Shooter Penalty (%)<br>`bcombat_penalty_enemy_unknown` | 2 | Slider 0–100 | Adds to the near-pass calculation when the precision metric exceeds 10. | suppression 47–49 |
| 735 | Explosion / Ricochet Penalty (%)<br>`bcombat_penalty_explosion` | 2 | Slider 0–100 | Queue explosion cause within 30 m, scaled by distance and skill. No separate ricochet detector was found. | fsm 81,201,255–263,325–342 |
| 744 | Wounded Penalty (%)<br>`bcombat_penalty_wounded` | 15 | Slider 0–100 | Both the Hit handler and queue hit cause reference this weight. The handler filters friendly and very small hits. | event_handlers 112–126<br>fsm 199 |
| 753 | SAFE Ambush Penalty (%)<br>`bcombat_penalty_safe_mode` | 50 | Slider 0–100 | Extra shock to the soldier under fire in SAFE. Nearby group members use a separate alertness setting. | suppression 60–94 |
| 762 | Suppression Recovery Rate (%/s)<br>`bcombat_penalty_recovery` | 2 | Slider 0–50 | Base rate scaled by current level, skill, damage and protection. Wounding is gradual. Zero freezes ordinary decay. | suppression 846–876,1016–1036 |
| 771 | High-Ground Disadvantage Penalty<br>`bcombat_allow_lowerground_penalty` | true | Checkbox | Height difference can increase or decrease the bullet penalty. | suppression 51–55,489–493 |

### bCombat Advanced · Alertness

| Line | Addon Options label and key | Default | Control | Consumer behaviour and limits | Sources |
| ---: | --- | --- | --- | --- | --- |
| 787 | First Contact Alertness<br>`bcombat_alert_contact` | 25 | Slider 0–100 | First detected contact and a minimum effective alertness of 20 with a recent precise fix within 150 m. Zero disables both. | fsm 103–112,234–250<br>geometry 116–127 |
| 796 | Close Enemy Alertness<br>`bcombat_alert_enemy_close` | 0 | Slider 0–100 | Queue close enemy and vehicle threat events. Starts at zero. | fsm 200,207,265–269 |
| 805 | Squadmate Casualty Alertness<br>`bcombat_alert_casualty` | 25 | Slider 0–100 | Discovery of a group member’s body via the danger queue. | fsm 202,265–269 |
| 814 | Nearby Hit / Scream Alertness<br>`bcombat_alert_scream` | 0 | Slider 0–100 | Scream event, separate from the soldier's own Hit event. Starts at zero. | fsm 204,265–269 |
| 823 | Gunfire / Distant Explosion Alertness<br>`bcombat_alert_noise` | 10 | Slider 0–100 | Leader notice for hostile gunfire and hand grenade reports, also queue explosions beyond 30 m and below 100 m. | hearing 125–130,173–185<br>fsm 255–262 |
| 832 | Background Gunfire Alertness<br>`bcombat_alert_gunfire` | 8 | Slider 0–50 | Background gain decays with distance. Friendly and own reports use half loudness. Strongest gain per one-second window counts, including leader notice. | hearing 66–90,173–185 |
| 841 | SAFE Ambush Alertness<br>`bcombat_alert_ambush` | 50 | Slider 0–100 | Alertness and posture window for squadmates of the soldier under fire in SAFE. | suppression 73–95 |

### bCombat Advanced · Diagnostics

| Line | Addon Options label and key | Default | Control | Consumer behaviour and limits | Sources |
| ---: | --- | --- | --- | --- | --- |
| 855 | Enable Debug Logging<br>`bcombat_debug_enable` | Interface off, headless on | Checkbox | Filtered RPT output. The startup role and configuration line appears independently. | debug 43–55<br>XEH_postInit 13–19 |
| 864 | Mirror Debug to Chat<br>`bcombat_debug_chat` | Interface on, headless off | Checkbox | Requires enabled logging, a matching level and an interface. Output uses local systemChat. | debug 46–55 |
| 873 | Debug Levels<br>`bcombat_debug_levels_str` | "0" | Text | Text filter. Examples include 3 for perception, 6 for tasks, 30 for cover and 70 for decision history. | XEH_preInit 22–32,69<br>debug 4–19,46–51<br>owner 184–202 |
| 886 | Show Startup Hint<br>`bcombat_startup_hint` | true | Checkbox | Checked once at PostInit on enabled machines with an interface. | XEH_postInit 31–33 |
| 895 | Developer Visual Overlays<br>`bcombat_diagnostic_overlays` (was `bcombat_dev_mode` until 25 December 2026) | false | Checkbox | Local telemetry counters, HUD and map. The viewer requests owner samples for AI within 150 m of the camera. Map can show both sides across the mission. Use in private tests. | debug 60–96,243–261,288–303,366–404 |
