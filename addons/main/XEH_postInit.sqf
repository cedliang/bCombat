// ----------------------------------------
// bCombat PostInit
// ----------------------------------------
// Emits explicit role startup telemetry, guards interface-only startup UI,
// warns if a legacy \@bcombat\config.sqf override is present, and launches
// the maintenance loop unconditionally (allowing runtime false -> true toggle).

if (!isNil "bcombat_postinit_done") exitWith {};
bcombat_postinit_done = true;

private _role = call bcombat_fnc_get_role;

diag_log format [
	"[bcombat] role=%1 version=%2 config=CBA enable=%3 detector=native debugEnable=%4 debugChat=%5 debugLevels=%6 filePatching=%7",
	_role, bcombat_version, bcombat_enable, bcombat_debug_enable, bcombat_debug_chat, bcombat_debug_levels, isFilePatchingEnabled
];

if (isServer && { isFilePatchingEnabled } && { fileExists "\@bcombat\config.sqf" }) then {
	diag_log "[bcombat] Legacy \@bcombat\config.sqf detected and ignored; migrate overrides to CBA Settings (cba_settings.sqf / Eden Addon Options).";
};

if (hasInterface && { bcombat_enable } && { bcombat_diagnostic_overlays }) then {
	call bcombat_fnc_debug_balloons;
	call bcombat_fnc_stats;
};

if (bcombat_enable && { bcombat_debug_enable } && { 0 in bcombat_debug_levels }) then {
	[format ["%1 v%2 started (%3)", bcombat_short_name, bcombat_version, _role], 0] call bcombat_fnc_debug;
};

if (hasInterface && { bcombat_enable } && { bcombat_startup_hint }) then {
	hintSilent format ["%1 v%2 started", bcombat_short_name, bcombat_version];
};

// Register authoritative class event handlers once per machine (excluding VirtualMan_F / HCs / Curators)
["CAManBase", "InitPost", { _this call bcombat_fnc_on_unit_init_post; }, true, ["VirtualMan_F"], true] call CBA_fnc_addClassEventHandler;
// Dead units can leave allUnits before maintenance runs.
["CAManBase", "Killed", {
	(_this select 0) setVariable ["bcombat_last_sight", nil];
	(_this select 0) setVariable ["bcombat_cover_pause", nil];
	if (bcombat_action_record > 0) then { [_this select 0, "dead", ""] call bcombat_fnc_action_close; };
	[_this select 0] call bcombat_fnc_owner_forget_origins;
}, true, ["VirtualMan_F"]] call CBA_fnc_addClassEventHandler;
// Runs on every machine, since the soldiers who remember a man are not always where he is.
addMissionEventHandler ["EntityKilled", {
	params ["_dead"];
	if (bcombat_dev_body && { _dead isKindOf "CAManBase" }) then { [_dead] call bcombat_fnc_memory_death; };
}];
["CAManBase", "Local", { _this call bcombat_fnc_on_unit_local; }, true, ["VirtualMan_F"]] call CBA_fnc_addClassEventHandler;
["CAManBase", "Hit", { _this call bcombat_fnc_eh_hit; }, true, ["VirtualMan_F"]] call CBA_fnc_addClassEventHandler;
["CAManBase", "FiredMan", { _this call bcombat_fnc_eh_fired; }, true, ["VirtualMan_F"]] call CBA_fnc_addClassEventHandler;
["CAManBase", "Suppressed", { _this call bcombat_fnc_eh_suppressed; }, true, ["VirtualMan_F"]] call CBA_fnc_addClassEventHandler;

// Register MP hearing and grenade-detonation CBA events so every machine alerts its own local AI
["bcombat_gunshot", {
	params [["_shooter", objNull, [objNull]], ["_pos", [], [[]]], ["_maxdist", 0, [0]], ["_loudness", 1, [0]]];
	if (!bcombat_enable || { !bcombat_allow_hearing } || { isNull _shooter } || { count _pos < 2 } || { _maxdist <= 0 }) exitWith {};
	[_shooter, objNull, _pos, _maxdist, _loudness, "gunshot"] call bcombat_fnc_soundalert;
}] call CBA_fnc_addEventHandler;

["bcombat_grenadeExploded", {
	params [["_shooter", objNull, [objNull]], ["_posASL", [], [[]]], ["_maxdist", bcombat_hearing_grenade_distance, [0]]];
	if (!bcombat_enable || { !bcombat_allow_hearing } || { isNull _shooter } || { count _posASL < 2 } || { _maxdist <= 0 }) exitWith {};
	[_shooter, objNull, ASLToATL _posASL, _maxdist, 0, "grenade"] call bcombat_fnc_soundalert;
}] call CBA_fnc_addEventHandler;

// A benchmark switches the action records on every machine, and off again at its end (lib/action.sqf).
["bcombat_actionRecord", { _this call bcombat_fnc_action_set }] call CBA_fnc_addEventHandler;

// A soldier changed machines while a long stride had his behaviour. See stride_lost.
["bcombat_strideLeft", { _this call bcombat_fnc_stride_adopt }] call CBA_fnc_addEventHandler;

// Mark local player units on clients running @bcombat so Server avoids duplicating remote player hearing relays
if (hasInterface) then {
	["unit", {
		params [["_newPlayer", objNull, [objNull]]];
		if (!isNull _newPlayer && { local _newPlayer }) then {
			_newPlayer setVariable ["bcombat_client_mod", true, true];
		};
	}, true] call CBA_fnc_addPlayerEventHandler;
};

// Launch the tactical maintenance loop
call bcombat_fnc_maintenance_start;
