#include "script_mod.hpp"

// ----------------------------------------
// bCombat PreInit
// ----------------------------------------
// Compiles all bCombat libraries unconditionally and registers CBA Settings
// before any unit Init/InitPost or mission script runs.

if (!isNil "bcombat_preinit_done") exitWith {};
bcombat_preinit_done = true;

bcombat_name = "bcombat AI Infantry mod";
bcombat_short_name = "bcombat";
bcombat_version = BCOMBAT_VERSION_STR;

bcombat_fnc_get_role = {
	if (isDedicated) exitWith { "DEDICATED" };
	if (!hasInterface) exitWith { "HC" };
	if (!isMultiplayer) exitWith { "SP" };
	if (isServer) exitWith { "HOST" };
	"CLIENT"
};

bcombat_fnc_parse_debug_levels = {
	params [["_raw", "0", [""]]];
	private _parsed = [];
	{
		private _token = trim _x;
		if (_token != "" && { _token == "0" || { parseNumber _token != 0 } }) then {
			_parsed pushBack (parseNumber _token);
		};
	} forEach (_raw splitString ",; []");
	_parsed
};

// Runtime mission filter arrays (hold engine Side / Group / Object references)
if (isNil "bcombat_allowed_sides") then { bcombat_allowed_sides = []; };
if (isNil "bcombat_allowed_groups") then { bcombat_allowed_groups = []; };
if (isNil "bcombat_allowed_units") then { bcombat_allowed_units = []; };

// Compile all core libraries unconditionally so runtime false -> true toggling works
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\debug.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\predicates.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\geometry.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\memory.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\weapons.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\unit.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\owner.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\action.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\cover.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\utility.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\movement.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\stride.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\combat_order.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\hop.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\route.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\lean.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\step.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\hearing.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\grenades.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\grenade_evade.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\event_handlers.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\suppression.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\fsm.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\task.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\initiative.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\position.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\halt.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\contact.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\voluntary.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\blind_hold.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\corner.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\corner_watch.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\maintenance.sqf";

// Register authoritative CBA Settings (synced across Server / HC / Clients / JIP)
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\config.sqf";

// CBA applies scalar values during registration and runs change callbacks after PostInit.
// Initialize the combined settings immediately so InitPost also sees mission overrides.
bcombat_debug_levels = [bcombat_debug_levels_str] call bcombat_fnc_parse_debug_levels;
bcombat_suppressive_fire_duration = [bcombat_suppressive_fire_duration_infantry, bcombat_suppressive_fire_duration_mg];
bcombat_suppressive_fire_distance = [bcombat_suppressive_fire_distance_min, bcombat_suppressive_fire_distance_max];
bcombat_grenades_distance = [bcombat_grenades_distance_min, bcombat_grenades_distance_max, bcombat_grenades_distance_friendly];
bcombat_grenades_timeout = [bcombat_grenades_timeout_unit, bcombat_grenades_timeout_group];
bcombat_smoke_grenades_distance = [bcombat_smoke_grenades_distance_min, bcombat_smoke_grenades_distance_max, bcombat_smoke_grenades_distance_friendly];
bcombat_smoke_grenades_timeout = [bcombat_smoke_grenades_timeout_unit, bcombat_smoke_grenades_timeout_group];
bcombat_cover_radius = [bcombat_cover_radius_object, bcombat_cover_radius_building];
bcombat_targeting_max_distance = [bcombat_targeting_max_distance_default, bcombat_targeting_max_distance_red];
bcombat_overwatch_max_distance = [bcombat_overwatch_max_distance_start, bcombat_overwatch_max_distance_end];

bcombat_init_done = true;
