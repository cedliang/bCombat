// ----------------------------------------
// bCombat CBA Settings Registration
// ----------------------------------------
// Executed from XEH_preInit.sqf before any unit Init/InitPost runs.
// All gameplay settings use isGlobal = 1 so Server, Headless Clients, Clients,
// and JIP players share authoritative settings via CBA Settings (cba_settings.sqf
// or Eden Addon Options). Machine-local diagnostics/UI settings use isGlobal = 0
// with headless-safe defaults (!hasInterface / hasInterface).
//
// Two Addon Options categories: "bCombat" holds the feature switches a mission
// maker turns on or off (the allow switches and eligibility lists); "bCombat Advanced"
// holds the tuning that works on default (distances, cooldowns, timings,
// suppression and alertness amounts, performance and diagnostics). Both use the
// same subcategory names, so a feature's tuning sits under the same heading.
// Saved values follow the variable name, not the category.
//
// A third category, "bCombat Dev", can exist between releases: the dev features
// at the end of this file, work in progress behind one switch a line of work.

// -----------------------
// CORE & PERFORMANCE
// -----------------------
private _catCore = ["bCombat", "Core & Performance"];
private _catCoreAdv = ["bCombat Advanced", "Core & Performance"];

[
	"bcombat_enable",
	"CHECKBOX",
	["Enable bCombat", "Master toggle to enable or disable all bCombat infantry AI behavior. Turning it off immediately releases any active bCombat cover holds."],
	_catCore,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_degradation_distance",
	"SLIDER",
	["Detail LOD Distance (m)", "Distance from the nearest player within which full bCombat features (cover search, hearing relays, grenade velocity tuning) run. Beyond this range AI fall back to lighter checks. Set to -1 to run full detail everywhere."],
	_catCoreAdv,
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
	["Danger Event Max Distance (m)", "Ignore danger.fsm events originating farther than this from the soldier. Set to -1 to process danger events at any distance."],
	_catCoreAdv,
	[-1, 5000, 1250, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_combat_handback",
	"CHECKBOX",
	["Give COMBAT Back After Contact", "When bCombat has put an AI-led squad on a Move waypoint into COMBAT because it came under fire or heard shots close by, it gives the squad its earlier behaviour back once Arma's own alarm has lapsed and for 45 s no enemy round has hit or passed close to its soldiers and no shot or explosion has been close by. The squad then walks on at its normal pace and goes back into COMBAT at the next contact, but it is less ready for an ambush. Squads holding a place, squads that were in COMBAT before, squads on a waypoint that sets COMBAT and squads given another behaviour since keep theirs. A COMBAT order that Zeus or a script gives while bCombat's own still stands looks the same and goes back with it. A waypoint that sets COMBAT keeps the squad there. Turn this off to keep bCombat's COMBAT order until the mission changes it."],
	_catCore,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_danger_distance",
	"SLIDER",
	["Combat Escalation Distance (m)", "Maximum distance to a heard gunshot or spotted threat that escalates an AI-led SAFE or AWARE group into COMBAT behaviour. Respects CARELESS and disabled AUTOCOMBAT."],
	_catCoreAdv,
	[0, 1000, 250, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_incoming_bullet_timeout",
	"SLIDER",
	["Incoming Bullet Cooldown (s)", "Minimum seconds between consecutive incoming-bullet suppression events processed on the same soldier."],
	_catCoreAdv,
	[0.05, 2, 0.1, 2],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_danger_fsm_timeout",
	"SLIDER",
	["Danger FSM Throttle (s)", "Minimum seconds between danger.fsm queue processing passes per soldier."],
	_catCoreAdv,
	[0.05, 2, 0.1, 2],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_features_clock",
	"SLIDER",
	["Maintenance Tick Interval (s)", "Seconds between background maintenance ticks (cover rejoin, pursuit, formation refresh while the leader moves, halt cover, lull initiative and player-position cache refresh)."],
	_catCoreAdv,
	[0.5, 10, 3, 1],
	1,
	{
		bcombat_player_positions_until = -1;
	}
] call CBA_fnc_addSetting;

// -----------------------
// COMBAT & FIRE
// -----------------------
private _catCombat = ["bCombat", "Combat & Fire"];
private _catCombatAdv = ["bCombat Advanced", "Combat & Fire"];

[
	"bcombat_allow_fire_back",
	"CHECKBOX",
	["Immediate Return Fire", "Allow soldiers taking incoming fire with line of sight to pause and return direct fire immediately instead of waiting for Arma's normal target cycle."],
	_catCombat,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_fire_back_group",
	"CHECKBOX",
	["Squad Mutual Support Fire", "Allow squadmates who can see the shooter to open return fire when another member of their group comes under fire."],
	_catCombat,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_fire_back_group_max_enemy_distance",
	"SLIDER",
	["Support Fire Max Enemy Distance (m)", "Maximum distance from the squadmate to the threatening enemy for Squad Mutual Support Fire."],
	_catCombatAdv,
	[0, 1500, 500, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_fire_back_group_max_friend_distance",
	"SLIDER",
	["Support Fire Max Squadmate Distance (m)", "Maximum distance to the squadmate under fire for Squad Mutual Support Fire."],
	_catCombatAdv,
	[0, 1000, 250, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_suppressive_fire",
	"CHECKBOX",
	["Suppressive Fire", "Allow AI soldiers to lay timed suppressive bursts toward recently perceived enemy positions even when line of sight is blocked by cover or foliage."],
	_catCombat,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_suppressive_fire_duration_infantry",
	"SLIDER",
	["Suppressive Burst - Rifleman (s)", "Suppressive fire burst duration for standard riflemen."],
	_catCombatAdv,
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
	["Suppressive Burst - Machinegunner (s)", "Suppressive fire burst duration for autoriflemen and machinegunners."],
	_catCombatAdv,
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
	["Suppressive Fire Min Distance (m)", "Minimum distance to target before a soldier lays suppressive fire (closer targets use direct fire)."],
	_catCombatAdv,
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
	["Suppressive Fire Max Distance (m)", "Maximum distance to target for suppressive fire bursts."],
	_catCombatAdv,
	[0, 2000, 300, 0],
	1,
	{
		params ["_value"];
		bcombat_suppressive_fire_distance set [1, _value];
	}
] call CBA_fnc_addSetting;

[
	"bcombat_allow_overwatch",
	"CHECKBOX",
	["Moving Overwatch Fire", "Allow eligible soldiers in an advancing AI-led squad to briefly halt and lay covering fire while their squadmates move, then rejoin formation."],
	_catCombat,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_overwatch_mode",
	"LIST",
	["Overwatch Eligible Units", "Which soldiers in an advancing squad may stop to provide Moving Overwatch Fire."],
	_catCombat,
	[[0, 1], ["Machinegunners only", "All units"], 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_overwatch_max_distance_start",
	"SLIDER",
	["Overwatch Max Start Distance (m)", "Maximum distance from the squad leader at which a soldier may stop for overwatch."],
	_catCombatAdv,
	[0, 500, 75, 0],
	1,
	{
		params ["_value"];
		bcombat_overwatch_max_distance set [0, _value];
	}
] call CBA_fnc_addSetting;

[
	"bcombat_overwatch_max_distance_end",
	"SLIDER",
	["Overwatch Max Catch-Up Distance (m)", "If the squad leader moves farther than this distance away, overwatch ends and the soldier rejoins."],
	_catCombatAdv,
	[0, 1000, 150, 0],
	1,
	{
		params ["_value"];
		bcombat_overwatch_max_distance set [1, _value];
	}
] call CBA_fnc_addSetting;

[
	"bcombat_allow_lof_safety",
	"CHECKBOX",
	["Experimental: Friendly Line-of-Fire Safety", "Check muzzle-to-target friendly clearance before and during bCombat direct and suppressive fire, temporarily inhibiting shots when a friendly crosses the lane."],
	_catCombat,
	false,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_lof_sidestep",
	"CHECKBOX",
	["Experimental: LOF Micro-Sidestep", "When line of fire is blocked solely by a stationary adjacent squadmate within 3 m, allow an unsuppressed soldier to step ~2 m sideways to clear their firing lane."],
	_catCombat,
	false,
	1
] call CBA_fnc_addSetting;

// -----------------------
// TARGETING, PURSUIT & INITIATIVE
// -----------------------
private _catTargeting = ["bCombat", "Targeting, Pursuit & Initiative"];
private _catTargetingAdv = ["bCombat Advanced", "Targeting, Pursuit & Initiative"];

[
	"bcombat_allow_targeting",
	"CHECKBOX",
	["Auto-Targeting (Assign Targets)", "Allow soldiers to lock onto nearby visible enemies (doTarget) without waiting for a squad leader's Target order. In YELLOW (Keep Formation) they prioritize firing at that target while holding formation; in RED (Engage at Will) assigning a target lets Arma's engine break formation to ATTACK it. Does not issue chase moves on its own (see Pursue Hidden Targets)."],
	_catTargeting,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_player_group_targeting",
	"CHECKBOX",
	["Auto-Targeting for Player Squads", "Allow Auto-Targeting on AI subordinates in player-led squads when they do not already have a live target assigned by the player (2-Target) and are not stopped. In YELLOW (Keep Formation) they focus fire in formation; in RED (Engage at Will) they can break formation and ATTACK autonomously without manual target assignment. Disable for pure manual player targeting."],
	_catTargeting,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_targeting_max_distance_default",
	"SLIDER",
	["Auto-Target & Waypoint Leash - Default (m)", "Maximum range for Auto-Targeting under non-RED combat modes (e.g. YELLOW), and the leash distance around zero-radius MOVE/SAD/DESTROY waypoints for pursuit and gunfire investigation."],
	_catTargetingAdv,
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
	["Auto-Target & Waypoint Leash - RED (m)", "Maximum range for Auto-Targeting when a soldier's combat mode is RED (Engage at Will), and the leash distance around zero-radius MOVE/SAD/DESTROY waypoints for pursuit and investigation in RED."],
	_catTargetingAdv,
	[0, 1000, 250, 0],
	1,
	{
		params ["_value"];
		bcombat_targeting_max_distance set [1, _value];
	}
] call CBA_fnc_addSetting;

[
	"bcombat_allow_pursuit",
	"CHECKBOX",
	["Pursue Hidden Targets (AI Squads)", "After three seconds without firing, allow one advance per recent personal sighting of a lost assigned target. Free formation followers can accompany the soldier. Individual orders take precedence. A group leader cannot start a pursuit while a MOVE waypoint is active. Runs in YELLOW and RED (blocked in GREEN/BLUE hold fire and on HOLD/GUARD/SENTRY waypoints). Independent of Auto-Targeting."],
	_catTargeting,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_waypointless_pursuit",
	"CHECKBOX",
	["Waypointless Pursuit & Investigation", "For AI-led groups with no active waypoint, allow Pursue Hidden Targets (within Waypointless Pursuit Radius) and Investigate Gunfire (within Investigate Max Distance). Has no effect while a group has an active waypoint."],
	_catTargeting,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_waypointless_pursuit_radius",
	"SLIDER",
	["Waypointless Pursuit Radius (m)", "Maximum distance from an AI soldier to the last perceived position of a hidden target when pursuing without an active waypoint."],
	_catTargetingAdv,
	[0, 1000, 500, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_initiative",
	"CHECKBOX",
	["Initiative in Lulls", "When an AI-led soldier knows where an enemy is but has had nothing to react to for a few seconds, it takes one short action: fires or peeks from cover, lays a short suppressive burst, steps along cover to a firing angle, or (for an Engage-at-Will RED group leader with Auto-Targeting) hands its target back to the engine's ATTACK. During a cover hold it can look over a barrier towards a remembered contact. A soldier in cover who sees no enemy goes by what his own squad has seen: he rises for a look at the place where a squad mate has just seen one, and goes back to the squad once waiting no longer pays. A crouched soldier at a free Halt can also try one short walk to a nearby right edge. On this playtest build, a soldier can cross to another angle after losing sight. A new sighting can justify another trip. With no active waypoint the search can reach the configured cover radii, including a free soldier at an enabled Halt. A clear end of a wall can leave the soldier exposed. Landing checks can start sooner than the ordinary lull delay. A blocked view alone does not start the delay for another attempt. Respects hold-fire, AI locks, and HOLD/GUARD/SENTRY waypoints."],
	_catTargeting,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_initiative_lull",
	"SLIDER",
	["Initiative Lull Delay (s)", "Seconds of quiet before ordinary initiative. An opening lost during a hold or at a settled waypointless halt can prompt an earlier positioning check. Bold soldiers act after half this delay, cautious ones after 1.5x, and repeated attempts without contact back off further."],
	_catTargetingAdv,
	[2, 30, 6, 0],
	1
] call CBA_fnc_addSetting;

// -----------------------
// COVER & STANCE
// -----------------------
private _catCover = ["bCombat", "Cover & Stance"];
private _catCoverAdv = ["bCombat Advanced", "Cover & Stance"];

[
	"bcombat_allow_cover",
	"CHECKBOX",
	["Reactive Cover Under Fire", "Allow soldiers coming under fire or hit to duck behind existing cover or move to nearby terrain objects and buildings, holding until the threat eases or their squad moves on."],
	_catCover,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_cover_mode",
	"LIST",
	["Cover Eligible Units", "Which units may move to cover when suppressed or halted. Contact cover requires All units."],
	_catCover,
	[[0, 1], ["Leader only", "All units"], 1],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_cover_radius_object",
	"SLIDER",
	["Cover Object Search Radius (m)", "Maximum search radius for terrain objects (walls, rocks, trees, wrecks) used as cover."],
	_catCoverAdv,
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
	["Cover Building Search Radius (m)", "Maximum search radius for indoor cover. Set to 0 to disable indoor cover. Outside walls of houses use the object search radius."],
	_catCoverAdv,
	[0, 200, 25, 0],
	1,
	{
		params ["_value"];
		bcombat_cover_radius set [1, _value];
	}
] call CBA_fnc_addSetting;

[
	"bcombat_allow_player_group_cover",
	"CHECKBOX",
	["Reactive Cover for Player Squads", "Allow AI subordinates in player-led groups to seek nearby cover when suppressed, while respecting player Stop, Move, and return-to-formation orders."],
	_catCover,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_contact_cover",
	"CHECKBOX",
	["Experimental: Contact Cover", "AI-led formation members in COMBAT may take nearby cover that protects their current stance and offers a clear view of a fresh enemy contact before incoming fire. Disabled by default."],
	_catCover,
	false,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_lean",
	"CHECKBOX",
	["Experimental: Native Lean", "Kneeling riflemen in AI-led squads can lean around nearby cover to fire at a recently seen enemy. A round stopped by cover can prompt an immediate look. Requires Initiative in Lulls. Each lean shifts the soldier about 0.2 m, up to twice per hold. An order interrupts the look. An animation lock can delay recovery. Off by default."],
	_catCover,
	false,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_halt_cover",
	"CHECKBOX",
	["Halt Cover", "When a squad stops in COMBAT, soldiers standing in the open take cover within a few metres of their formation slot facing the known threat, and rejoin when the squad moves on. With Initiative in Lulls, AI-led soldiers without a waypoint can also seek more distant firing angles. Player squads also require Halt Cover for Player Squads."],
	_catCover,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_player_group_halt_cover",
	"CHECKBOX",
	["Halt Cover for Player Squads", "After you stand still for about 10 s, AI in COMBAT with a known threat can take cover near their formation slots. They yield to new movement orders and can rejoin when you move about 3 m or combat ends. Requires Halt Cover, Reactive Cover Under Fire, Reactive Cover for Player Squads and Cover Eligible Units set to All units."],
	_catCover,
	false,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_long_strides",
	"CHECKBOX",
	["Long Strides in Combat", "On a Move waypoint in COMBAT, soldiers in AI-led squads plan longer stretches of the route instead of stopping at every piece of cover. The squad moves faster and spreads out more. The waypoint stays the only destination, and soldiers still react to fire. Turn this off for Arma's own pace."],
	_catCover,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_stride_leader_pause",
	"SLIDER",
	["Long Strides Leader Pause (s)", "Followers plan a long stride as soon as they stop. The leader keeps Arma's own stops until he has stood this long. Shorter moves the squad faster and spreads it out. Longer keeps it tighter and slower."],
	_catCoverAdv,
	[10, 30, 20, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_driven_movement",
	"CHECKBOX",
	["Driven Movement", "bCombat moves a soldier's body itself where an order through Arma would be too slow. Under fire he dashes up to 12 m to cover, from rest or out of a run, upright or crouched, and takes one more stride where he would stop just short of it. He can also dash at the start or end of a longer move, and a clear voluntary route to a firing position can use one guarded stride up to 40 m. With Initiative in Lulls on, a soldier in cover at the corner of a house or the end of a wall fights from that corner: he kneels just inside the edge, comes out by a lean or one step, fires a burst and goes back. He is never faster than his animations. If the way becomes blocked, he brakes and returns to normal movement. Turn this off to leave all movement to Arma's own orders and to keep soldiers in cover on their spot."],
	_catCover,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_steady_travel",
	"CHECKBOX",
	["Keep Moving Under Fire", "Soldiers under fire run the whole way to cover instead of stopping in the open when a new enemy appears. They follow a planned route round walls and past squadmates, outdoors and up to 60 m, and yield to new orders. On a long, winding route they may run a few metres further than they need to. Needs Driven Movement. Turn this off to leave longer walks to the engine."],
	_catCover,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_stance_prone_min_distance",
	"SLIDER",
	["Prone Stance Min Distance (m)", "Minimum distance to the enemy before suppressed soldiers drop prone instead of staying crouched."],
	_catCoverAdv,
	[0, 250, 50, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_prone_rolls",
	"CHECKBOX",
	["Evasive Prone Rolls", "Allow prone soldiers under direct fire to occasionally execute an evasive side roll animation."],
	_catCover,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_prone_roll_chance",
	"SLIDER",
	["Evasive Roll Probability", "Chance (0-1) of performing an evasive prone roll when eligible under fire."],
	_catCoverAdv,
	[0, 1, 0.03, 2],
	1
] call CBA_fnc_addSetting;

// -----------------------
// GRENADES & SMOKE
// -----------------------
private _catGrenades = ["bCombat", "Grenades & Smoke"];
private _catGrenadesAdv = ["bCombat Advanced", "Grenades & Smoke"];

[
	"bcombat_allow_grenades",
	"CHECKBOX",
	["Allow Hand Grenades", "Allow AI soldiers to throw frag grenades at nearby known enemies when clear of friendlies."],
	_catGrenades,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_grenades_distance_min",
	"SLIDER",
	["Hand Grenade Min Distance (m)", "Minimum distance to target for throwing a hand grenade."],
	_catGrenadesAdv,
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
	_catGrenadesAdv,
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
	["Hand Grenade Friendly Clearance (m)", "Minimum clearance between any friendly unit and the grenade target."],
	_catGrenadesAdv,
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
	["Hand Grenade Unit Cooldown (s)", "Minimum seconds between hand grenade throws for the same soldier."],
	_catGrenadesAdv,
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
	["Hand Grenade Group Cooldown (s)", "Minimum seconds between hand grenade throws across the same group."],
	_catGrenadesAdv,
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
	["Hand Grenades Only Without LOS", "Only throw frag grenades when the soldier lacks direct line of sight to the enemy (e.g. behind walls or inside rooms)."],
	_catGrenades,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_smoke_grenades",
	"CHECKBOX",
	["Allow Smoke Grenades", "Under fire, compare temporary concealment with moving to cover or carrying on. Requires a recent personal sighting. Smoke can obscure both sides and does not order a move."],
	_catGrenades,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_smoke_grenades_distance_min",
	"SLIDER",
	["Smoke Grenade Min Distance (m)", "The perceived and observed ranges must both exceed this distance and 50 m."],
	_catGrenadesAdv,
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
	["Smoke Grenade Max Distance (m)", "The perceived and observed ranges must both be below this distance."],
	_catGrenadesAdv,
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
	["Smoke Grenade Friendly Clearance (m)", "Minimum friendly clearance around the observed enemy. The smoke may land short of this point."],
	_catGrenadesAdv,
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
	["Smoke Grenade Unit Cooldown (s)", "Minimum seconds between smoke grenade throws for the same soldier."],
	_catGrenadesAdv,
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
	["Smoke Grenade Group Cooldown (s)", "Minimum seconds between smoke grenade throws across the same group."],
	_catGrenadesAdv,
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
private _catAwarenessAdv = ["bCombat Advanced", "Awareness & Hearing"];

[
	"bcombat_allow_hearing",
	"CHECKBOX",
	["Enhanced Gunshot & Grenade Hearing", "Alert AI group leaders to nearby unsuppressed gunshots and grenade explosions, escalating SAFE/AWARE groups and allowing investigation of the sound without revealing the source. Gunshots also raise the alertness of every AI soldier who hears them: enemy shots in full, his own side's (and his own) at half."],
	_catAwareness,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_hearing_coef",
	"SLIDER",
	["Gunshot Hearing Distance Divisor", "Maximum gunshot hearing distance (m) = bullet speed (m/s) / divisor. Higher values reduce hearing range."],
	_catAwarenessAdv,
	[0.5, 10, 2, 1],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_hearing_grenade_distance",
	"SLIDER",
	["Grenade Hearing Distance (m)", "Maximum distance at which AI hear hand grenade detonations."],
	_catAwarenessAdv,
	[0, 1000, 250, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_investigate",
	"CHECKBOX",
	["Investigate Heard Gunfire", "Allow AI leaders to send up to two free scouts toward a sound, with uncertainty around the event position. Ignored sources and soldiers under movement orders are excluded. Leaders on active MOVE waypoints can still send free members. Respects HOLD/GUARD/SENTRY waypoints, GREEN/BLUE hold fire, and Waypointless Pursuit & Investigation."],
	_catAwareness,
	true,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_investigate_max_distance",
	"SLIDER",
	["Investigate Max Distance (m)", "Maximum distance from an AI leader to send scouts toward a heard gunshot or explosion."],
	_catAwarenessAdv,
	[0, 1000, 250, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_reveal",
	"CHECKBOX",
	["Confirm Visible Contacts", "On a visual danger event, confirm an accurately seen enemy while Arma is still registering the contact. Requires a fresh personal sighting and current visibility. Can share the contact with the group."],
	_catAwareness,
	true,
	1
] call CBA_fnc_addSetting;

// -----------------------
// SUPPRESSION
// -----------------------
private _catSuppressionAdv = ["bCombat Advanced", "Suppression"];

[
	"bcombat_penalty_bullet",
	"SLIDER",
	["Near-Miss Bullet Penalty (%)", "Base suppression added when an enemy bullet passes close to a soldier (reduces aiming accuracy and spot distance, and drives crouch/prone/cover reactions)."],
	_catSuppressionAdv,
	[0, 100, 3, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_penalty_flanking",
	"SLIDER",
	["Flanking Fire Penalty (%)", "Extra suppression added when incoming fire arrives from the flank or rear."],
	_catSuppressionAdv,
	[0, 100, 5, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_penalty_enemy_unknown",
	"SLIDER",
	["Unknown Shooter Penalty (%)", "Extra suppression added when taking fire from an unspotted shooter."],
	_catSuppressionAdv,
	[0, 100, 2, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_penalty_explosion",
	"SLIDER",
	["Explosion / Ricochet Penalty (%)", "Suppression added by explosions or bullet impacts within 30 m, fading with distance. Farther explosions raise alertness instead."],
	_catSuppressionAdv,
	[0, 100, 2, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_penalty_wounded",
	"SLIDER",
	["Wounded Penalty (%)", "Suppression added when the soldier itself is hit."],
	_catSuppressionAdv,
	[0, 100, 15, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_penalty_safe_mode",
	"SLIDER",
	["SAFE Ambush Penalty (%)", "Suppression shock for the soldier fired upon when the group is ambushed in SAFE behaviour. Squadmates are alerted instead (see Alertness)."],
	_catSuppressionAdv,
	[0, 100, 50, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_penalty_recovery",
	"SLIDER",
	["Suppression Recovery Rate (%/s)", "Suppression recovered per second while not taking new penalties (halved when wounded)."],
	_catSuppressionAdv,
	[0, 50, 2, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_allow_lowerground_penalty",
	"CHECKBOX",
	["High-Ground Disadvantage Penalty", "Increase suppression taken when fired upon from elevated terrain."],
	_catSuppressionAdv,
	true,
	1
] call CBA_fnc_addSetting;

// -----------------------
// ALERTNESS
// -----------------------
// Perception events raise alertness, not suppression: a crouched posture for a while, and never an accuracy or
// spot-distance penalty. 0 turns that event's reaction off.
private _catAlertnessAdv = ["bCombat Advanced", "Alertness"];

[
	"bcombat_alert_contact",
	"SLIDER",
	["First Contact Alertness", "First sight raises alertness and opens a crouch window. A recent precise enemy fix within 150 m keeps effective alertness at least 20. Zero disables both effects."],
	_catAlertnessAdv,
	[0, 100, 25, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_alert_enemy_close",
	"SLIDER",
	["Close Enemy Alertness", "Alertness when an enemy soldier or vehicle is detected at close range."],
	_catAlertnessAdv,
	[0, 100, 0, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_alert_casualty",
	"SLIDER",
	["Squadmate Casualty Alertness", "Alertness when a dead group member is discovered."],
	_catAlertnessAdv,
	[0, 100, 25, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_alert_scream",
	"SLIDER",
	["Nearby Hit / Scream Alertness", "Alertness when a nearby soldier screams or is hit."],
	_catAlertnessAdv,
	[0, 100, 0, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_alert_noise",
	"SLIDER",
	["Gunfire / Distant Explosion Alertness", "Alertness when a group leader hears enemy gunfire, or a soldier hears an explosion 30 to 100 m away. For gunfire the larger of this and background gain counts. Zero disables the leader notice and its crouch window."],
	_catAlertnessAdv,
	[0, 100, 10, 0],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_alert_gunfire",
	"SLIDER",
	["Background Gunfire Alertness", "Alertness an AI soldier gains from an ordinary enemy rifle shot heard right beside him, whether or not it was aimed at him. Shots from his own side, his own included, give half. Farther shots give less (falling to nothing at the edge of hearing range), louder calibres more, and shots heard within a second count once. A sustained firefight keeps soldiers alert this way; it opens no crouch window. Zero leaves the separate leader notice available."],
	_catAlertnessAdv,
	[0, 50, 8, 1],
	1
] call CBA_fnc_addSetting;

[
	"bcombat_alert_ambush",
	"SLIDER",
	["SAFE Ambush Alertness", "Alertness for squadmates of a soldier fired upon while the group is in SAFE behaviour."],
	_catAlertnessAdv,
	[0, 100, 50, 0],
	1
] call CBA_fnc_addSetting;

// -----------------------
// DIAGNOSTICS (Machine-local)
// -----------------------
private _catDiagAdv = ["bCombat Advanced", "Diagnostics"];

[
	"bcombat_debug_enable",
	"CHECKBOX",
	["Enable Debug Logging", "Write filtered bCombat debug messages to the RPT log (enabled by default on Dedicated/HC)."],
	_catDiagAdv,
	!hasInterface,
	0
] call CBA_fnc_addSetting;

[
	"bcombat_debug_chat",
	"CHECKBOX",
	["Mirror Debug to Chat", "Mirror enabled debug messages to chat on machines with an interface (always off on Dedicated/HC)."],
	_catDiagAdv,
	hasInterface,
	0
] call CBA_fnc_addSetting;

[
	"bcombat_debug_levels_str",
	"EDITBOX",
	["Debug Levels", "Comma-separated debug levels (e.g. 0, 6, 9). See lib/debug.sqf for level IDs."],
	_catDiagAdv,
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
	_catDiagAdv,
	true,
	0
] call CBA_fnc_addSetting;

[
	"bcombat_diagnostic_overlays",
	"CHECKBOX",
	["Developer Visual Overlays", "Enable local Draw3D/map developer overlays (showing behaviour, combat mode, command, task, suppression, and the path of each move: solid where bCombat steers, dashed where Arma planned it, faint and straight where no path is known, and in violet the routine a soldier is in with the step he is at and its places) and bcombat_stats telemetry counters."],
	_catDiagAdv,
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

// -----------------------
// DEV FEATURES (between releases only)
// -----------------------
// Work in progress on master: one switch for a whole line of work, named bcombat_dev_<line>, labelled "Dev:" and off
// by default. With every switch here off the mod behaves as the last release with its fixes. A line adds to its own
// switch and never registers a second one. Before a release each switch is dissolved: its behaviour becomes the mod's,
// a normal setting or an "Experimental:" one, or it is removed. No release ships a setting from this section.
private _catDev = ["bCombat Dev", "Dev Features"];

[
	"bcombat_dev_body",
	"CHECKBOX",
	["Dev: Body", "Work in progress on fighting from where a soldier is: when a hold in cover begins, who may use a corner, and what he does there. Off by default, and nothing changes while it is off. Not for missions: its behaviour changes from one build to the next, and the switch is gone before the next release."],
	_catDev,
	false,
	1
] call CBA_fnc_addSetting;

[
	"bcombat_dev_cover",
	"CHECKBOX",
	["Dev: Cover", "Work in progress on where a soldier stops: which places count as cover and what a place is worth. Off by default, and nothing changes while it is off. Not for missions: its behaviour changes from one build to the next, and the switch is gone before the next release."],
	_catDev,
	false,
	1
] call CBA_fnc_addSetting;
