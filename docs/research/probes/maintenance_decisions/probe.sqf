// One scene per mission. No change to the test list, benchmark sources or installed PBO.
if !(call BCR_clearStock) exitWith { false };
call compile preprocessFileLineNumbers "bench\helpers.sqf";
call compile preprocessFileLineNumbers "bench\recovery.sqf";
(_case splitString "_") params ["_scene", "_setting", "_level"];
BMD_scene = _scene;
BMD_subjects = [];
BMD_objects = [];
BMD_units = [];
BMD_rows = [];
BMD_sweep = 0;
BMD_live = false;
BMD_start = time;
BMD_cost = [];
BMD_foreign = 0;
BCB_lastShot = createHashMap;
BCB_shots = createHashMap;
private _saveHalt = bcombat_allow_halt_cover;
private _saveDanger = bcombat_danger_max_distance;
private _saveRadius = +bcombat_cover_radius;
bcombat_allow_halt_cover = _setting == "on";
if (_scene == "wall") then { bcombat_cover_radius = [40,25] };
if (_scene == "lull") then { bcombat_danger_max_distance = -1 };
private _settings = {
	[bcombat_enable, bcombat_degradation_distance, bcombat_allow_contact_cover,
		bcombat_allow_direct_hop, bcombat_allow_halt_cover, bcombat_allow_initiative, bcombat_cover_mode,
		bcombat_features_clock, bcombat_initiative_lull, bcombat_cover_radius, bcombat_danger_max_distance,
		bcombat_allow_pursuit, bcombat_allow_suppressive_fire, bcombat_suppressive_fire_duration]
};
private _config = call _settings;
["config", _config] call BCR_log;
[(_config select [0,9]) isEqualTo [true,-1,false,true,_setting == "on",true,1,3,6], "settings"] call BCT_assertTrue;

call compile preprocessFileLineNumbers "measure.sqf";
if (_level == "trace") then { call compile preprocessFileLineNumbers "trace.sqf" };
call BCB_beginIsolationCheck;
call compile preprocessFileLineNumbers "scene.sqf";
{
	[[_x,8] call BCT_waitUnitInit && { local _x && { local group _x } }, "actor ready and local"] call BCT_assertTrue;
} forEach BMD_units;
if (BCT_currentFailures isNotEqualTo []) exitWith { false };

{
	_x params ["_u", "_enemies", "_walls", "_base", "_goal", "_label"];
	if (_scene == "lull") then { [_u] call BCB_trackShots };
	if (_level != "plain") then {
		_u addEventHandler ["FiredMan", {
			params ["_u", "_w"];
			BCB_lastShot set [netId _u, time];
			[_u,"shot",[_w == primaryWeapon _u, currentCommand _u, vectorMagnitude velocity _u,
				[_u] call bcombat_fnc_task_get_name, [_u,"move"] call bcombat_fnc_owner_holds,
				[_u] call BMD_xy]] call BMD_record;
		}];
	};
	if (_scene in ["wall","group"]) then {
		if (_u != leader _u) then { _u doFollow leader _u };
		_u reveal [_enemies select 0,4];
	};
	if (_scene == "wall") then { _u doMove _goal };
} forEach BMD_subjects;
if (_scene == "wall") then {
	[{
		BMD_subjects findIf {
			_x params ["_u","","","","_goal"];
			private _point = (expectedDestination _u) param [0,[]];
			currentCommand _u != "MOVE" || { count _point < 2 || { _point distance2D _goal > 1.5 } }
		} < 0
	}, 2, 0.035] call BCT_waitUntil;
};
if (_scene == "group") then { sleep 3 };
private _period = switch (_scene) do { case "wall": {0.1}; case "group": {0.2}; default {0.25} };
private _next = 0;
private _moved = false;
isNil {
	BMD_start = time;
	BMD_live = true;
	{
		_x params ["_u", "_enemies", "", "_base", "_goal", "_label"];
		if (_scene == "lull" && { _u == leader _u }) then { _u reveal [leader (_enemies select 0),1.5] };
		[_u,"start",[_label, _base, _goal vectorDiff _base, combatMode group _u, unitCombatMode _u,
			behaviour _u, local _u, [_u] call BMD_plan, [_u] call BMD_xy, netId _u,
			_enemies apply {netId _x}, _u ammo currentWeapon _u]] call BMD_record;
	} forEach BMD_subjects;
	if (_scene == "wall") then {
		{ [_x select 0, (_x select 1) select 0] call BCB_closePass } forEach BMD_subjects;
	};
};
while { time - BMD_start < _window } do {
	private _elapsed = time - BMD_start;
	if (_scene == "group" && { !_moved && { _elapsed >= 24 } }) then {
		_moved = true;
		{
			[_x, "departure"] call BMD_sample;
		} forEach BMD_subjects;
		{
			_x params ["_u","","","","_goal"];
			if (_u == leader _u) then { _u doMove _goal };
		} forEach BMD_subjects;
	};
	if (_level != "plain" && { _elapsed >= _next }) then {
		isNil {
			private _begin = diag_tickTime;
			BMD_units call BCB_sampleTrialTargets;
			{ [_x,"s"] call BMD_sample } forEach BMD_subjects;
			BMD_cost pushBack (1000 * (diag_tickTime - _begin));
		};
		_next = _elapsed + _period;
	};
	sleep (if (_level == "plain") then {0.05} else {0.015});
};
{
	_x params ["_u","","","","","_label"];
	[_x,"end"] call BMD_sample;
	[_u,"owner",[_u getVariable ["bcombat_owner_log",[]], _u getVariable ["bcombat_initiative",[]],
		_u getVariable ["bcombat_halt_next",-1], _u ammo currentWeapon _u, BCB_shots getOrDefault [netId _u,0]]] call BMD_record;
} forEach BMD_subjects;
BMD_live = false;
["clock", BMD_start, time - BMD_start, count BMD_subjects, count BMD_rows, BMD_foreign,
	count BMD_cost, if (BMD_cost isEqualTo []) then {0} else {selectMax BMD_cost}] call BCR_log;
[call _settings isEqualTo _config, "settings changed"] call BCT_assertTrue;
[BMD_foreign == 0, "foreign nearest enemy"] call BCT_assertTrue;
[_scene] call BCB_endIsolationCheck;
[BMD_units] call BCT_cleanup;
{ deleteVehicle _x } forEach BMD_objects;
bcombat_allow_halt_cover = _saveHalt;
bcombat_danger_max_distance = _saveDanger;
bcombat_cover_radius = _saveRadius;
// Emit at the end. Logging in the scheduled decision would change scheduling.
{ _x call BCR_log } forEach BMD_rows;
if (BMD_cost isNotEqualTo []) then {
	private _sum = 0;
	{ _sum = _sum + _x } forEach BMD_cost;
	["sampleCost", _sum / count BMD_cost] call BCR_log;
};
true
