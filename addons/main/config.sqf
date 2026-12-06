// ----------------------------------------
// bCombat CBA Settings Registration
// ----------------------------------------
// Executed from XEH_preInit.sqf before any unit Init/InitPost runs.
// All gameplay settings use isGlobal = 1 so Server, Headless Clients, Clients,
// and JIP players share authoritative settings via CBA Settings (cba_settings.sqf
// or Eden Addon Options). Machine-local diagnostics/UI settings use isGlobal = 0
// with headless-safe defaults (!hasInterface / hasInterface).

// -----------------------
// CORE
// -----------------------
private _catCore = ["bCombat", "Core"];

[
	"bcombat_enable",
	"CHECKBOX",
	["Enable bCombat", "Master toggle to enable or disable bCombat AI behavior."],
	_catCore,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_degradation_distance",
	"SLIDER",
	["Degradation LOD Distance (m)", "Player-proximity LOD cutoff for detailed bCombat features. Set to -1 to disable degradation altogether."],
	_catCore,
	[-1, 5000, 1250, 0],
	1,
	{
		bcombat_player_positions_until = -1;
		{
			if (!isNil { _x getVariable "bcombat_degradation_cache" }) then {
				_x setVariable ["bcombat_degradation_cache", nil];
			};
		} forEach allUnits;
	}
] call CBA_fnc_addSetting;

[
	"bcombat_danger_max_distance",
	"SLIDER",
	["Danger Event Max Distance (m)", "Maximum distance from danger event origin for AI to process it. Set to -1 to disable limit."],
	_catCore,
	[-1, 5000, 1250, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_danger_distance",
	"SLIDER",
	["Danger Escalation Distance (m)", "Maximum distance from shooter for groups to automatically switch to COMBAT behaviour."],
	_catCore,
	[0, 1000, 250, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_incoming_bullet_timeout",
	"SLIDER",
	["Incoming Bullet Timeout (s)", "Minimum time between suppressing bullets on a single AI unit."],
	_catCore,
	[0.05, 2, 0.1, 2],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_danger_fsm_timeout",
	"SLIDER",
	["Danger FSM Timeout (s)", "Minimum timeout for danger.fsm queue processing."],
	_catCore,
	[0.05, 2, 0.1, 2],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_features_clock",
	"SLIDER",
	["Maintenance Clock (s)", "Interval in seconds between bCombat maintenance loop ticks and player-position cache refreshes."],
	_catCore,
	[0.5, 10, 3, 1],
	1,
	{
		bcombat_player_positions_until = -1;
	}
] call CBA_fnc_addSetting;

// -----------------------
// SUPPRESSION
// -----------------------
private _catSuppression = ["bCombat", "Suppression"];

[
	"bcombat_penalty_bullet",
	"SLIDER",
	["Bullet Penalty (%)", "Base suppression penalty applied when a close bullet passes a unit."],
	_catSuppression,
	[0, 100, 3, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_penalty_flanking",
	"SLIDER",
	["Flanking Penalty (%)", "Additional suppression penalty when fired upon from the flank or rear."],
	_catSuppression,
	[0, 100, 5, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_penalty_enemy_unknown",
	"SLIDER",
	["Unknown Shooter Penalty (%)", "Additional suppression penalty when the shooter is not yet known."],
	_catSuppression,
	[0, 100, 2, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_penalty_enemy_contact",
	"SLIDER",
	["Enemy Contact Penalty (%)", "Suppression penalty applied on initial enemy contact."],
	_catSuppression,
	[0, 100, 25, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_penalty_enemy_close",
	"SLIDER",
	["Close Enemy Penalty (%)", "Suppression penalty applied when an enemy is detected nearby."],
	_catSuppression,
	[0, 100, 0, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_penalty_explosion",
	"SLIDER",
	["Explosion / Ricochet Penalty (%)", "Suppression penalty applied on nearby explosions or ricochets."],
	_catSuppression,
	[0, 100, 2, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_penalty_casualty",
	"SLIDER",
	["Casualty Penalty (%)", "Suppression penalty when a dead group member is discovered."],
	_catSuppression,
	[0, 100, 25, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_penalty_wounded",
	"SLIDER",
	["Wounded Penalty (%)", "Suppression penalty applied when a unit is hit."],
	_catSuppression,
	[0, 100, 15, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_penalty_scream",
	"SLIDER",
	["Scream / Hit Nearby Penalty (%)", "Suppression penalty applied when a nearby unit screams or is hit."],
	_catSuppression,
	[0, 100, 0, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_penalty_safe_mode",
	"SLIDER",
	["SAFE / CARELESS Ambush Penalty (%)", "Suppression penalty when fired upon while in SAFE or CARELESS behaviour."],
	_catSuppression,
	[0, 100, 50, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_penalty_recovery",
	"SLIDER",
	["Recovery Rate (%/s)", "Suppression recovery per second when not receiving new penalties (halved when wounded)."],
	_catSuppression,
	[0, 50, 2, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_lowerground_penalty",
	"CHECKBOX",
	["Lower-Ground Penalty", "Apply extra suppression penalty when fired upon from higher ground."],
	_catSuppression,
	true,
	1
] call CBA_fnc_addSetting;

// -----------------------
// COMBAT & FIRE
// -----------------------
private _catCombat = ["bCombat", "Combat & Fire"];

[
	"bcombat_allow_fire_back",
	"CHECKBOX",
	["Return Fire on Shooter", "Allow units under fire with line of sight to return fire immediately."],
	_catCombat,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_lof_safety",
	"CHECKBOX",
	["Experimental: Friendly Line-of-Fire Safety", "Opt-in experimental check for muzzle-to-target friendly clearance before bCombat issues direct or suppressive fire and during active engagements."],
	_catCombat,
	false,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_lof_sidestep",
	"CHECKBOX",
	["Experimental: LOF Micro-Sidestep", "When line of fire is blocked solely by a stationary adjacent squadmate within 3m, allow an unsuppressed soldier to step ~2m sideways to clear their firing lane."],
	_catCombat,
	false,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_fire_back_group",
	"CHECKBOX",
	["Group Mutual Support Fire", "Allow groupmates to return fire on enemies threatening a nearby squadmate."],
	_catCombat,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_fire_back_group_max_enemy_distance",
	"SLIDER",
	["Support Fire Max Enemy Distance (m)", "Maximum distance to the threatening enemy for group mutual support fire."],
	_catCombat,
	[0, 1500, 500, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_fire_back_group_max_friend_distance",
	"SLIDER",
	["Support Fire Max Squadmate Distance (m)", "Maximum distance to the threatened squadmate for group mutual support fire."],
	_catCombat,
	[0, 1000, 250, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_suppressive_fire",
	"CHECKBOX",
	["Allow Suppressive Fire", "Allow AI units to lay suppressive fire towards known enemies without clear LOS."],
	_catCombat,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_suppressive_fire_duration_infantry",
	"SLIDER",
	["Suppressive Fire Duration - Rifleman (s)", "Suppressive fire burst duration for standard infantry."],
	_catCombat,
	[0, 10, 1.5, 2],
	1,
	{
		params ["_value"];
		bcombat_suppressive_fire_duration set [0, _value];
	}
] call CBA_fnc_addSetting;

[
	"bcombat_suppressive_fire_duration_mg",
	"SLIDER",
	["Suppressive Fire Duration - MG (s)", "Suppressive fire burst duration for autoriflemen and machinegunners."],
	_catCombat,
	[0, 10, 4, 2],
	1,
	{
		params ["_value"];
		bcombat_suppressive_fire_duration set [1, _value];
	}
] call CBA_fnc_addSetting;

[
	"bcombat_suppressive_fire_distance_min",
	"SLIDER",
	["Suppressive Fire Min Distance (m)", "Minimum target distance for suppressive fire."],
	_catCombat,
	[0, 1000, 50, 0],
	1,
	{
		params ["_value"];
		bcombat_suppressive_fire_distance set [0, _value];
	}
] call CBA_fnc_addSetting;

[
	"bcombat_suppressive_fire_distance_max",
	"SLIDER",
	["Suppressive Fire Max Distance (m)", "Maximum target distance for suppressive fire."],
	_catCombat,
	[0, 2000, 300, 0],
	1,
	{
		params ["_value"];
		bcombat_suppressive_fire_distance set [1, _value];
	}
] call CBA_fnc_addSetting;

[
	"bcombat_stop_overwatch",
	"CHECKBOX",
	["Allow Stop / Overwatch", "Allow trailing units to halt and provide overwatch fire while the formation moves."],
	_catCombat,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_stop_overwatch_mode",
	"LIST",
	["Overwatch Eligible Units", "Which units may stop to provide overwatch fire."],
	_catCombat,
	[[0, 1], ["Machinegunners only", "All units"], 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_stop_overwatch_max_distance_start",
	"SLIDER",
	["Overwatch Max Start Distance (m)", "Maximum distance from leader to begin overwatch."],
	_catCombat,
	[0, 500, 75, 0],
	1,
	{
		params ["_value"];
		bcombat_stop_overwatch_max_distance set [0, _value];
	}
] call CBA_fnc_addSetting;

[
	"bcombat_stop_overwatch_max_distance_end",
	"SLIDER",
	["Overwatch Max End Distance (m)", "Maximum distance from leader before overwatch is forcibly ended."],
	_catCombat,
	[0, 1000, 150, 0],
	1,
	{
		params ["_value"];
		bcombat_stop_overwatch_max_distance set [1, _value];
	}
] call CBA_fnc_addSetting;

[
	"bcombat_allow_targeting",
	"CHECKBOX",
	["Allow Target & Chase", "Allow units to lock onto and pursue nearby known enemies."],
	_catCombat,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_initiative",
	"CHECKBOX",
	["Initiative in Lulls", "A soldier who knows where the enemy is, but has had nothing to react to for a few seconds, takes one short action: fires or peeks from where it is, lays a short suppressive burst, steps a few metres along its cover to a firing spot, or (for an engage-at-will group leader) hands its target back to the engine's attack. Respects hold-fire, movement and targeting locks (PATH, MOVE, FIREWEAPON, TARGET, AUTOTARGET) and HOLD/GUARD/SENTRY waypoints; the step along cover also needs cover enabled (setting and COVER). Any reaction takes over from it."],
	_catCombat,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_initiative_lull",
	"SLIDER",
	["Initiative Lull (s)", "Seconds of quiet before a steady soldier takes the initiative. Bold soldiers act after half of it, cautious ones after one and a half times it, and each attempt that draws no contact makes the next wait longer."],
	_catCombat,
	[2, 30, 6, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_waypointless_chase",
	"CHECKBOX",
	["Waypointless Investigation & Pursuit", "For AI-led groups without an active waypoint, permit Allow Investigation and Allow Target & Chase within their respective distance limits."],
	_catCombat,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_waypointless_chase_radius",
	"SLIDER",
	["Waypointless Chase Radius (m)", "Maximum distance from the soldier to the perceived target position when issuing a waypointless pursuit order."],
	_catCombat,
	[0, 1000, 500, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_targeting_max_distance_default",
	"SLIDER",
	["Targeting Max Distance (m)", "Maximum distance for target-and-chase under normal combat modes."],
	_catCombat,
	[0, 1000, 100, 0],
	1,
	{
		params ["_value"];
		bcombat_targeting_max_distance set [0, _value];
	}
] call CBA_fnc_addSetting;

[
	"bcombat_targeting_max_distance_red",
	"SLIDER",
	["Targeting Max Distance - RED (m)", "Maximum distance for target-and-chase when combat mode is RED."],
	_catCombat,
	[0, 1000, 250, 0],
	1,
	{
		params ["_value"];
		bcombat_targeting_max_distance set [1, _value];
	}
] call CBA_fnc_addSetting;

// -----------------------
// GRENADES & SMOKE
// -----------------------
private _catGrenades = ["bCombat", "Grenades & Smoke"];

[
	"bcombat_allow_grenades",
	"CHECKBOX",
	["Allow Hand Grenades", "Allow AI units to throw hand grenades at nearby enemies."],
	_catGrenades,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_grenades_distance_min",
	"SLIDER",
	["Hand Grenade Min Distance (m)", "Minimum distance to target for throwing a hand grenade."],
	_catGrenades,
	[0, 100, 6, 0],
	1,
	{
		params ["_value"];
		bcombat_grenades_distance set [0, _value];
	}
] call CBA_fnc_addSetting;

[
	"bcombat_grenades_distance_max",
	"SLIDER",
	["Hand Grenade Max Distance (m)", "Maximum distance to target for throwing a hand grenade."],
	_catGrenades,
	[0, 150, 45, 0],
	1,
	{
		params ["_value"];
		bcombat_grenades_distance set [1, _value];
	}
] call CBA_fnc_addSetting;

[
	"bcombat_grenades_distance_friendly",
	"SLIDER",
	["Hand Grenade Friendly Clearance (m)", "Minimum clearance of friendly units from target before throwing a hand grenade."],
	_catGrenades,
	[0, 50, 6, 0],
	1,
	{
		params ["_value"];
		bcombat_grenades_distance set [2, _value];
	}
] call CBA_fnc_addSetting;

[
	"bcombat_grenades_timeout_unit",
	"SLIDER",
	["Hand Grenade Unit Cooldown (s)", "Minimum seconds between hand grenade throws for the same unit."],
	_catGrenades,
	[0, 300, 15, 0],
	1,
	{
		params ["_value"];
		bcombat_grenades_timeout set [0, _value];
	}
] call CBA_fnc_addSetting;

[
	"bcombat_grenades_timeout_group",
	"SLIDER",
	["Hand Grenade Group Cooldown (s)", "Minimum seconds between hand grenade throws within the same group."],
	_catGrenades,
	[0, 300, 10, 0],
	1,
	{
		params ["_value"];
		bcombat_grenades_timeout set [1, _value];
	}
] call CBA_fnc_addSetting;

[
	"bcombat_grenades_no_los_only",
	"CHECKBOX",
	["Hand Grenades Only Without LOS", "Only throw hand grenades when the unit lacks direct line of sight to the enemy."],
	_catGrenades,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_smoke_grenades",
	"CHECKBOX",
	["Allow Smoke Grenades", "Allow suppressed AI units to deploy smoke grenades for concealment."],
	_catGrenades,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_smoke_grenades_distance_min",
	"SLIDER",
	["Smoke Grenade Min Distance (m)", "Minimum enemy distance for throwing a smoke grenade."],
	_catGrenades,
	[0, 500, 75, 0],
	1,
	{
		params ["_value"];
		bcombat_smoke_grenades_distance set [0, _value];
	}
] call CBA_fnc_addSetting;

[
	"bcombat_smoke_grenades_distance_max",
	"SLIDER",
	["Smoke Grenade Max Distance (m)", "Maximum enemy distance for throwing a smoke grenade."],
	_catGrenades,
	[0, 1000, 250, 0],
	1,
	{
		params ["_value"];
		bcombat_smoke_grenades_distance set [1, _value];
	}
] call CBA_fnc_addSetting;

[
	"bcombat_smoke_grenades_distance_friendly",
	"SLIDER",
	["Smoke Grenade Friendly Clearance (m)", "Minimum clearance of friendly units from target before throwing a smoke grenade."],
	_catGrenades,
	[0, 100, 0, 0],
	1,
	{
		params ["_value"];
		bcombat_smoke_grenades_distance set [2, _value];
	}
] call CBA_fnc_addSetting;

[
	"bcombat_smoke_grenades_timeout_unit",
	"SLIDER",
	["Smoke Grenade Unit Cooldown (s)", "Minimum seconds between smoke grenade throws for the same unit."],
	_catGrenades,
	[0, 300, 30, 0],
	1,
	{
		params ["_value"];
		bcombat_smoke_grenades_timeout set [0, _value];
	}
] call CBA_fnc_addSetting;

[
	"bcombat_smoke_grenades_timeout_group",
	"SLIDER",
	["Smoke Grenade Group Cooldown (s)", "Minimum seconds between smoke grenade throws within the same group."],
	_catGrenades,
	[0, 300, 10, 0],
	1,
	{
		params ["_value"];
		bcombat_smoke_grenades_timeout set [1, _value];
	}
] call CBA_fnc_addSetting;

// -----------------------
// AWARENESS & HEARING
// -----------------------
private _catAwareness = ["bCombat", "Awareness & Hearing"];

[
	"bcombat_allow_hearing",
	"CHECKBOX",
	["Enhanced Hearing", "Alert AI units to nearby gunshots and grenade explosions."],
	_catAwareness,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_hearing_coef",
	"SLIDER",
	["Hearing Distance Divisor", "Max gunshot hearing distance = bullet speed / divisor."],
	_catAwareness,
	[0.5, 10, 2, 1],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_hearing_grenade_distance",
	"SLIDER",
	["Grenade Hearing Distance (m)", "Maximum hearing distance for hand grenade detonations."],
	_catAwareness,
	[0, 1000, 250, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_investigate",
	"CHECKBOX",
	["Allow Investigation", "Allow alerted AI units without known enemies to move toward heard gunfire or explosions."],
	_catAwareness,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_investigate_max_distance",
	"SLIDER",
	["Investigate Max Distance (m)", "Maximum distance from unit to investigate an unknown sound or casualty."],
	_catAwareness,
	[0, 1000, 250, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_reveal",
	"CHECKBOX",
	["Allow Enhanced Reveal", "Allow bCombat to incrementally boost AI knowledge of visible or heard threats."],
	_catAwareness,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_cqb_radar",
	"CHECKBOX",
	["CQB Awareness Radar", "Improve short-range awareness of nearby known threats (disable for very high AI counts)."],
	_catAwareness,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_cqb_radar_max_distance",
	"SLIDER",
	["CQB Radar Max Distance (m)", "Distance threshold under which CQB awareness activates."],
	_catAwareness,
	[0, 300, 75, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_cqb_radar_clock_min",
	"SLIDER",
	["CQB Radar Min Interval (s)", "Minimum polling interval for CQB awareness loop."],
	_catAwareness,
	[0.1, 10, 0.5, 2],
	1,
	{
		params ["_value"];
		bcombat_cqb_radar_clock set [0, _value];
	}
] call CBA_fnc_addSetting;

[
	"bcombat_cqb_radar_clock_max",
	"SLIDER",
	["CQB Radar Max Interval (s)", "Maximum polling interval for CQB awareness loop."],
	_catAwareness,
	[0.1, 10, 2, 2],
	1,
	{
		params ["_value"];
		bcombat_cqb_radar_clock set [1, _value];
	}
] call CBA_fnc_addSetting;

// -----------------------
// MOVEMENT
// -----------------------
private _catMovement = ["bCombat", "Movement"];

[
	"bcombat_allow_cover",
	"CHECKBOX",
	["Allow Move to Cover", "Allow suppressed AI units to seek nearby cover objects or buildings."],
	_catMovement,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_cover_mode",
	"LIST",
	["Move to Cover Scope", "Which units may move to cover when suppressed."],
	_catMovement,
	[[0, 1], ["Leader only", "All units"], 1],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_cover_radius_object",
	"SLIDER",
	["Cover Object Search Radius (m)", "Maximum search radius for terrain objects used as cover."],
	_catMovement,
	[0, 200, 40, 0],
	1,
	{
		params ["_value"];
		bcombat_cover_radius set [0, _value];
	}
] call CBA_fnc_addSetting;

[
	"bcombat_cover_radius_building",
	"SLIDER",
	["Cover Building Search Radius (m)", "Maximum search radius for buildings used as cover (0 disables building search)."],
	_catMovement,
	[0, 200, 25, 0],
	1,
	{
		params ["_value"];
		bcombat_cover_radius set [1, _value];
	}
] call CBA_fnc_addSetting;

[
	"bcombat_allow_halt_cover",
	"CHECKBOX",
	["Halt Cover", "When a squad halts in combat, each soldier in the open takes cover within a few metres of its formation slot (the leader near where it stands), facing the threat it knows, and rejoins when the squad moves on. Player-led squads only with Halt Cover for Player Squads."],
	_catMovement,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_player_squad_halt_cover",
	"CHECKBOX",
	["Halt Cover for Player Squads", "Halt Cover for the AI in a player's squad: once the player has stood still for about 10 seconds in combat, each soldier in the open with no order of its own takes cover within a few metres of its formation slot, and rejoins when the player walks off (about 3 metres), gives it an order, or the squad leaves combat. Needs Halt Cover and Allow Player-Led Micro-Cover."],
	_catMovement,
	false,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_player_group_cover",
	"CHECKBOX",
	["Allow Player-Led Micro-Cover", "Allow AI subordinates in player-led groups to seek cover when suppressed, honoring Stop, Move, and formation commands."],
	_catMovement,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_direct_hop",
	"CHECKBOX",
	["Experimental: Direct Cover Hops", "A move to cover over clear, open ground runs as a direct crouched dash, played as an animation, instead of an ordinary move order, which close fire can freeze in place: the whole move when it is up to 12 m (around a wall's end or a corner if needed), the first metres of a longer move under fire, and the last metres of an ordinary move that is held or under fire near the cover. The dash brakes and hands over to an ordinary move at anything unexpected (an obstacle or squadmate ahead, a new order, a wound)."],
	_catMovement,
	false,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_fast_move",
	"CHECKBOX",
	["Allow Fast Movement", "Release bCombat's expired prone stance on advancing units while preserving their current route and speed cap."],
	_catMovement,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_tightened_formation",
	"CHECKBOX",
	["Tighten Formation", "Automatically order straggling units back into formation."],
	_catMovement,
	false,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_tightened_formation_max_distance",
	"SLIDER",
	["Formation Max Drift Distance (m)", "Maximum distance a unit may drift off formation before being ordered back."],
	_catMovement,
	[5, 250, 50, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_fancy_moves",
	"CHECKBOX",
	["Allow Evasive Prone Rolls", "Occasionally play an evasive prone roll animation when under fire."],
	_catMovement,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_fancy_moves_frequency",
	"SLIDER",
	["Evasive Roll Probability", "Probability (0-1) of performing an evasive prone roll when triggered."],
	_catMovement,
	[0, 1, 0.03, 2],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_stance_prone_min_distance",
	"SLIDER",
	["Prone Stance Min Distance (m)", "Minimum enemy distance before suppressed units drop prone."],
	_catMovement,
	[0, 250, 50, 0],
	1
] call CBA_fnc_addSetting;

// -----------------------
// DIAGNOSTICS (Machine-local)
// -----------------------
private _catDiag = ["bCombat", "Diagnostics"];

[
	"bcombat_debug_enable",
	"CHECKBOX",
	["Enable Debug Logging", "Write filtered bCombat debug messages to the RPT log (enabled by default on Dedicated/HC)."],
	_catDiag,
	!hasInterface,
	0
] call CBA_fnc_addSetting;

[
	"bcombat_debug_chat",
	"CHECKBOX",
	["Mirror Debug to Chat", "Mirror enabled debug messages to chat on machines with an interface (always off on Dedicated/HC)."],
	_catDiag,
	hasInterface,
	0
] call CBA_fnc_addSetting;

[
	"bcombat_debug_levels_str",
	"EDITBOX",
	["Debug Levels", "Comma-separated debug levels (e.g. 0, 6, 9). See lib/debug.sqf for level IDs."],
	_catDiag,
	"0",
	0,
	{
		params ["_value"];
		bcombat_debug_levels = [_value] call bcombat_fnc_parse_debug_levels;
	}
] call CBA_fnc_addSetting;

[
	"bcombat_startup_hint",
	"CHECKBOX",
	["Show Startup Hint", "Display a brief hintSilent banner on mission start (clients/SP/host only)."],
	_catDiag,
	true,
	0
] call CBA_fnc_addSetting;

[
	"bcombat_dev_mode",
	"CHECKBOX",
	["Developer Visual Overlays", "Enable local Draw3D/map developer overlays and bcombat_stats telemetry counters."],
	_catDiag,
	false,
	0,
	{
		params ["_value"];
		if (isNil "bcombat_postinit_done") exitWith {};
		if (_value) then {
			if (hasInterface && { bcombat_enable }) then {
				call bcombat_fnc_debug_balloons;
				call bcombat_fnc_stats;
			};
		} else {
			call bcombat_fnc_debug_stop;
		};
	}
] call CBA_fnc_addSetting;
