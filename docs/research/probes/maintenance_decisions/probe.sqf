// One scene per mission. No change to the test list, benchmark sources or installed PBO.
if !(call BCR_clearStock) exitWith { false };
call compile preprocessFileLineNumbers "bench\helpers.sqf";
call compile preprocessFileLineNumbers "bench\recovery.sqf";
(_case splitString "_") params ["_scene", "_setting", "_level"];
BMD_preWatch = _scene == "watch";
BMD_stackLow = _scene in ["stackLow","stackLowRev"];
BMD_stack = BMD_stackLow || { _scene in ["stack","stackRev"] };
BMD_replace = if (_scene in ["stack","stackLow"]) then { [0,2] } else { [1,3] };
BMD_low = _scene in ["low","lowRev"];
BMD_long = if (BMD_low) then { [[0,3],[1,2]] select (_scene == "lowRev") } else { [] };
BMD_steady = BMD_stack || { BMD_low } || { _scene in ["ready","watch"] };
if (BMD_steady) then { _scene = "window" };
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
private _saveIni = bcombat_allow_initiative;
private _saveHalt = bcombat_allow_halt_cover;
private _saveDanger = bcombat_danger_max_distance;
private _saveRadius = +bcombat_cover_radius;
bcombat_allow_halt_cover = _setting in ["on","haltOnly"];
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
[(_config select [0,9]) isEqualTo [true,-1,false,true,_setting in ["on","haltOnly"],true,1,3,6], "settings"] call BCT_assertTrue;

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
	if (_scene in ["window","lull"]) then { [_u] call BCB_trackShots };
	if (_level != "plain") then {
		if (BMD_stack) then {
			(group _u) addEventHandler ["CommandChanged", {
				params ["_grp",["_new",""]];
				private _actor = leader _grp;
				if (BMD_live && { !isNull _actor }) then {
					[_actor,"command",[if (_new isEqualType "") then { _new } else { typeName _new },
						[_actor] call BMD_plan,[_actor] call BMD_ownership,[_actor] call BMD_xy]] call BMD_record;
				};
			}];
		};
		_u addEventHandler ["FiredMan", {
			params ["_u", "_w"];
			BCB_lastShot set [netId _u, time];
			[_u,"shot",[_w == primaryWeapon _u, currentCommand _u, vectorMagnitude velocity _u,
				[_u] call bcombat_fnc_task_get_name, [_u,"move"] call bcombat_fnc_owner_holds,
				[_u] call BMD_xy, netId assignedTarget _u, netId getAttackTarget _u,
				if (BMD_scene == "window") then {
					private _e = (((BMD_subjects select (_u getVariable "BMD_id")) select 1) select 0);
					if (isNull _e) then { -1 } else { [_u,"VIEW",_e] checkVisibility [eyePos _u,aimPos _e] }
				} else { -1 }]] call BMD_record;
		}];
	};
	if (_scene in ["wall","group","route"]) then {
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
if (_scene in ["group","route"]) then { sleep 3 };
// Allow normal targetless sweeps to settle the group and draw disposition. Never seed an AI timer.
if (_scene == "window") then {
	private _ready = [{
		BMD_subjects findIf { isNil { (_x select 0) getVariable "bcombat_disposition" } } < 0
	}, 12, 0.03] call BCT_waitUntil;
	private _warm = time;
	sleep 3.4;
	{
		_x params ["_u","_enemies","","","","_label"];
		["warm",_u getVariable "BMD_id",_ready,_u getVariable ["bcombat_disposition",-1],
			isNull (_u findNearestEnemy _u), [_u] call BMD_plan, [_u] call BMD_ownership] call BCR_log;
		(group _u) setCombatMode "BLUE";
		_u setUnitCombatMode "BLUE";
		if (_label == "stop") then { doStop _u };
		// In the second fixture let actual sight develop on hold fire. Release both at the opening.
		if (BMD_steady) then { _u disableAI "COVER"; _u setUnitPos "UP" };
		deleteVehicle (_u getVariable "BMD_gate");
		if (BMD_preWatch) then { _u doWatch (_enemies select 0) };
		_u reveal [_enemies select 0,4];
	} forEach BMD_subjects;
	waitUntil { sleep 0.01; time - _warm >= ([5.70,11.92] select BMD_steady) };
};
private _closed = false;
private _allClosed = false;
private _withdrawn = false;
private _shut = {
	params ["_late"];
	{
		_x params ["_u","","","_base"];
		if ((_forEachIndex in BMD_long) isEqualTo _late) then {
			[_u,"close",[_x call BMD_protection,[_u] call BMD_plan,BCB_shots getOrDefault [netId _u,0],
				[_u] call BMD_xy,[_u] call BMD_ownership]] call BMD_record;
			["Land_Stone_8m_F",_base vectorAdd [0,116,0]] call BMD_wall;
		};
	} forEach BMD_subjects;
};
private _period = switch (_scene) do { case "window"; case "wall": {0.1}; case "route"; case "group": {0.2}; default {0.25} };
private _next = 0;
private _moved = false;
isNil {
	BMD_start = time;
	BMD_live = true;
	// Keep natural warm-up and temperament generation identical for the control without initiative.
	if (_setting in ["neither","haltOnly"]) then { bcombat_allow_initiative = false };
	_config = call _settings;
	["observedSettings",_config] call BCR_log;
	{
		_x params ["_u", "_enemies", "", "_base", "_goal", "_label"];
		if (_scene == "window") then {
			if (BMD_preWatch) then { _u doWatch objNull };
			if (BMD_steady) then { _u enableAI "COVER"; _u setUnitPos "AUTO" };
			private _mode = ["YELLOW","RED"] select (_label == "attack");
			(group _u) setCombatMode _mode;
			_u setUnitCombatMode _mode;
			if (_label == "attack") then { _u doTarget (_enemies select 0) };
			[_u,"open",[_x call BMD_protection, [_u,_enemies select 0] call bcombat_fnc_get_target_knowledge,
				[_u] call BMD_ownership,_u checkAIFeature "COVER",unitPos _u,stance _u,
				(_u targetKnowledge (_enemies select 0)) select [2,2],_u getVariable ["bcombat_stance",""],
				BCB_shots getOrDefault [netId _u,0]]] call BMD_record;
		};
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
	if (_scene == "window" && { !_closed && { _elapsed >= 6 } }) then {
		_closed = true;
		[false] call _shut;
	};
	if (BMD_low && { !_allClosed && { _elapsed >= 10 } }) then {
		_allClosed = true;
		[true] call _shut;
	};
	if (_scene == "window" && { !_moved && { _elapsed >= 12 } }) then {
		_moved = true;
		{
			_x params ["_u","","","","_goal"];
			[_x,"departure"] call BMD_sample;
			private _replace = !BMD_stack || { _forEachIndex in BMD_replace };
			if (_replace) then { _u doMove _goal };
			if (BMD_stack) then {
				[_u,"order",[_replace,[_u] call BMD_plan,[_u] call BMD_ownership]] call BMD_record;
			};
		} forEach BMD_subjects;
	};
	if (BMD_stack && { !_withdrawn && { _elapsed >= 16 } }) then {
		_withdrawn = true;
		private _opponents = [];
		{
			[_x,"cut"] call BMD_sample;
			_opponents append (_x select 1);
		} forEach BMD_subjects;
		BMD_units = BMD_units - _opponents;
		[_opponents] call BCT_cleanup;
	};
	if (_scene in ["group","route"] && { !_moved && { _elapsed >= 24 } }) then {
		_moved = true;
		{
			[_x, "departure"] call BMD_sample;
		} forEach BMD_subjects;
		{
			_x params ["_u","","","","_goal"];
			if (_u == leader _u) then {
				if (_scene == "route") then {
					private _wp = (group _u) addWaypoint [_goal,0];
					_wp setWaypointType "MOVE";
					[_u,"waypoint",[waypointPosition _wp,waypointType _wp,currentWaypoint group _u]] call BMD_record;
				} else {
					_u doMove _goal;
				};
			};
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
if (BMD_stack) then {
	[_withdrawn && { BMD_subjects findIf { !isNull ((_x select 1) select 0) } < 0 }, "opponent withdrawal"] call BCT_assertTrue;
};
[_scene] call BCB_endIsolationCheck;
[BMD_units] call BCT_cleanup;
{ deleteVehicle _x } forEach BMD_objects;
bcombat_allow_halt_cover = _saveHalt;
bcombat_allow_initiative = _saveIni;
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
