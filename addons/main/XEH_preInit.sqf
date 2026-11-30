// ----------------------------------------
// bCombat PreInit
// ----------------------------------------
// Compiles all bCombat libraries unconditionally and registers CBA Settings
// before any unit Init/InitPost or mission script runs.

if (!isNil "bcombat_preinit_done") exitWith {};
bcombat_preinit_done = true;

bcombat_name = "bcombat AI Infantry mod";
bcombat_short_name = "bcombat";
bcombat_version = "0.18";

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

// Internal CQB radar tuning tuple: [maxAngle, minPrecision, minKnowsAbout, maxEnemySpeed]
bcombat_cqb_radar_params = [104, 5, 0, 5];

// Backing arrays synchronized by scalar CBA Settings callbacks
bcombat_debug_levels = [0];
bcombat_suppressive_fire_duration = [0.1, 0.1];
bcombat_suppressive_fire_distance = [50, 300];
bcombat_grenades_distance = [6, 45, 6];
bcombat_grenades_timeout = [15, 10];
bcombat_smoke_grenades_distance = [75, 250, 0];
bcombat_smoke_grenades_timeout = [30, 10];
bcombat_cover_radius = [40, 0];
bcombat_targeting_max_distance = [100, 250];
bcombat_stop_overwatch_max_distance = [75, 150];
bcombat_cqb_radar_clock = [0.5, 2];

// Compile all core libraries unconditionally so runtime false -> true toggling works
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\debug.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\predicates.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\geometry.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\weapons.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\unit.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\cover.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\movement.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\hearing.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\grenades.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\cqb.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\event_handlers.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\suppression.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\fsm.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\task.sqf";
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\lib\maintenance.sqf";

// Register authoritative CBA Settings (synced across Server / HC / Clients / JIP)
call compile preprocessFileLineNumbers "\x\bcombat\addons\main\config.sqf";

bcombat_init_done = true;
