// Compare the actual scheduled helper with the same tick minus just that call.
// Separate groups, no opponents. Record edges and visits before interpreting distance.
if (_hc || { _mode != "normal" } || { !(call BCR_clearStock) }) exitWith { false };
private _parts = _case splitString "_";
private _timing = _parts select 0 == "timing";
private _relocate = _parts select 0 == "relocate";
private _block = _parts select 0 == "block" || _relocate;
BCR_pairs = _parts select 0 == "pair";
BCR_arm = _parts select -1;
if (count _parts != ([1, 2] select (_timing || _block || BCR_pairs))) exitWith { false };
if !(BCR_arm in ["observe", "trace", "plain", "bypass"]) exitWith { false };
BCR_reference = objNull;
BCR_rows = [];
BCR_lanes = [];
BCR_tick = 0;
BCR_end = -1;
BCR_inside = false;
BCR_t0 = time;
BCR_sign = [1, -1] select (_cycles mod 2 == 0);
private _catalog = [
	["idle", 0], ["stop", 0], ["zero", 32], ["short", 3.8], ["open", 16], ["long", 42],
	["ring", 14], ["farRing", 42], ["release", 30],
	["ahead", 32], ["edge", 32], ["edgeSmall", 3.8], ["edgeWP", 32]
];
if (_timing) then {
	// Seconds before the nominal next tick, based on a separate group's JOIN.
	_catalog = [
		["early", 3.8, 2.4], ["wide", 3.8, 1.6], ["second", 3.8, 1], ["half", 3.8, 0.5],
		["quarter", 3.8, 0.25], ["tenth", 3.8, 0.1], ["last", 3.8, 0.02],
		["under", 4.6, 0.15], ["over", 5.4, 0.15], ["medium", 16, 0.15], ["far", 32, 0.15]
	];
};
if (_block) then {
	_catalog = [["open", 42], ["box", 42], ["gate", 42], ["manual", 42], ["gap", 42], ["late", 42]];
};
if (_relocate) then {
	_catalog = [["open", 42], ["box", 42], ["earlyPut", 42], ["latePut", 42], ["reorder", 42]];
};
if (BCR_pairs) then {
	_catalog = [["leaderIdle",42], ["leaderStop",42], ["leaderFar",42], ["leaderNear",42],
		["spaced",42], ["prior",42], ["middle",16], ["tiny",3.8]];
};
if (BCR_sign < 0) then { reverse _catalog };
if (_timing) then { _catalog insert [0, [["clock", 0, 0]]] };
private _items = [];
private _doors = [];
private _blocked = ["ring", "farRing", "box", "gate", "manual", "late", "earlyPut", "latePut", "reorder"];
{
	_x params ["_label", "_dist"];
	private _i = _forEachIndex;
	private _start = [3100 + 180 * (_i mod 4), 3200 + 160 * floor (_i / 4), 0];
	private _goal = _start vectorAdd [BCR_sign * _dist, 0, 0];
	if (_label in _blocked || _label == "gap") then {
		private _center = [_goal, _start] select _block;
		private _panels = [];
		{
			private _edge = _x;
			{
				if (_label == "gap" && { _edge * BCR_sign > 0 }) then { continue };
				private _wall = createVehicle ["Land_CncWall4_F", _center vectorAdd [_edge, _x, 0], [], 0, "CAN_COLLIDE"];
				_wall setDir 90;
				if (_edge * BCR_sign > 0) then { _panels pushBack _wall };
				_items pushBack _wall;
			} forEach [-4, 0, 4];
			{
				private _wall = createVehicle ["Land_CncWall4_F", _center vectorAdd [_x, _edge, 0], [], 0, "CAN_COLLIDE"];
				_wall setDir 0;
				_items pushBack _wall;
			} forEach [-2, 2];
		} forEach [-4, 4];
		if (_label in ["gate", "manual", "late"]) then { _doors pushBack [_label, _panels, _start, _goal] };
	};
	private _u = objNull;
	if (BCR_pairs) then {
		private _at = _start vectorAdd [0, [-7, -32] select (_label == "spaced"), 0];
		private _lead = [west, _at] call BCT_spawnUnit;
		_lead setPosATL _at;
		_lead setDir 180;
		_lead setVariable ["BCR_other", true];
		_items pushBack _lead;
		_u = (group _lead) createUnit ["B_Soldier_F", _start, [], 0, "NONE"];
		doStop _u;
	} else {
		_u = [west, _start] call BCT_spawnUnit;
	};
	_u setPosATL _start;
	_u setDir (90 * BCR_sign);
	(group _u) setCombatMode "BLUE";
	(group _u) setBehaviour "COMBAT";
	_u setVariable ["BCR_lane", [_label, _start, _goal]];
	(group _u) setVariable ["BCR_actor", _u];
	if (_label == "clock") then { BCR_reference = _u };
	_u setVariable ["BCR_lead", _x param [2, 0]];
	_items pushBack _u;
	BCR_lanes pushBack _u;
} forEach _catalog;
[{ BCR_lanes findIf { !(_x getVariable ["bcombat_init_done", false]) } < 0 }, 8, 0.05] call BCT_waitUntil;
sleep 0.5;
BCR_snapshot = {
	params ["_a", "_tag", ["_extra", ""]];
	(_a getVariable "BCR_lane") params ["_label", "_start", "_goal"];
	private _dest = expectedDestination _a;
	private _pt = _dest param [0, [0,0,0]];
	private _now = time - BCR_t0;
	private _hold = [_a] call bcombat_fnc_cover_hold;
	BCR_rows pushBack [_label, _tag, _now, diag_frameNo, BCR_tick, currentCommand _a,
		unitReady _a, _dest param [1, ""], _a distance _pt, _goal distance2D _pt, _a distance2D _goal,
		_a distance2D _start, vectorMagnitude velocity _a, _a == formLeader _a, getForcedSpeed _a,
		[_a, "move"] call bcombat_fnc_owner_holds, _hold param [3,-1], _extra];
};
if (BCR_pairs) then {
	// A scheduled snapshot of a busy group can be pre-empted during array
	// construction. Keep each read and append together. Never wrap the helper.
	BCR_take = BCR_snapshot;
	BCR_snapshot = {
		private _fields = _this;
		isNil { _fields call BCR_take; false };
	};
};
BCR_order = {
	private _a = _this;
	(_a getVariable "BCR_lane") params ["_label", "_start", "_goal"];
	[_a, "order"] call BCR_snapshot;
	switch (_label) do {
		case "idle": {};
		case "stop": { doStop _a };
		case "zero": { _a forceSpeed 0; _a doMove _goal };
		case "edgeWP": {
			private _wp = (group _a) addWaypoint [_goal, -1];
			_wp setWaypointType "MOVE";
			(group _a) setCurrentWaypoint _wp;
		};
		default { _a doMove _goal };
	};
	[_a, "issued"] call BCR_snapshot;
};
BCR_observe = {
	private _a = _this select 0;
	if (_a == BCR_reference || { _a getVariable ["BCR_other", false] }) exitWith { _this call BCR_saved };
	if (BCR_pairs) then {
		private _l = leader _a;
		private _d = expectedDestination _l;
		[_a, "priorUnit", [netId _l, _l distance _a, currentCommand _l, _d param [1, ""],
			if (_d isEqualTo []) then { -1 } else { _l distance (_d select 0) },
			_l == formationLeader _a, (units group _a) isEqualTo [_l, _a]]] call BCR_snapshot;
	};
	[_a, "entry", [behaviour _a, (_a getVariable ["bcombat_suppression_level", 0]),
		isNull (assignedTarget _a), [_a] call bcombat_fnc_can_reposition,
		[_a, bcombat_owner_prio_background, "move"] call bcombat_fnc_owner_may_act]] call BCR_snapshot;
	BCR_inside = true;
	if (BCR_arm != "bypass") then { _this call BCR_body };
	BCR_inside = false;
	[_a, "exit"] call BCR_snapshot;
};
BCR_saved = bcombat_fnc_unstuck_unit;
BCR_body = BCR_saved;
BCR_savedTick = bcombat_fnc_maintenance_tick;
if (BCR_arm == "trace") then { call compile preprocessFileLineNumbers "trace.sqf" };
private _hooks = [];
{
	(_x getVariable "BCR_lane") params ["_label", "_start", "_goal"];
	private _view = [_x, "VIEW", objNull] checkVisibility [
		AGLToASL (_start vectorAdd [0, 0, 1.4]), AGLToASL (_goal vectorAdd [0, 0, 1.4])];
	["lane", _label, _start, _goal, _view, netId _x, owner _x, behaviour _x, combatMode _x,
		[_x] call bcombat_fnc_is_ai_unit, _x distance2D _start] call BCR_log;
	[local _x && { [_x] call bcombat_fnc_is_ai_unit } && { behaviour _x == "COMBAT" }
		&& { _x distance2D _start < 0.3 }, "initial actor"] call BCT_assertTrue;
	if (_goal isNotEqualTo _start) then {
		[if (_label in _blocked) then { _view <= 0.01 } else { _view >= 0.9 }, "initial view"] call BCT_assertTrue;
	};
	private _eh = (group _x) addEventHandler ["CommandChanged", {
		private _subject = (_this select 0) getVariable "BCR_actor";
		if (_subject == BCR_reference && { (_this select 1) == "JOIN" }) then {
			BCR_tick = BCR_tick + 1;
			BCR_end = time;
			BCR_rows pushBack ["tick", "sync", time - BCR_t0, diag_frameNo, BCR_tick];
		};
		[_subject, "cmd", [_this select 1, BCR_inside]] call BCR_snapshot;
	}];
	_hooks pushBack [group _x, _eh];
} forEach BCR_lanes;
BCR_late = BCR_lanes select { ((_x getVariable "BCR_lane") select 0) find "edge" == 0 };
if (BCR_arm != "plain") then { bcombat_fnc_unstuck_unit = BCR_observe };
if (!_timing) then {
	bcombat_fnc_maintenance_tick = {
		BCR_tick = BCR_tick + 1;
		BCR_rows pushBack ["tick", "begin", time - BCR_t0, diag_frameNo, BCR_tick];
		if (BCR_tick == 2) then { { _x call BCR_order } forEach BCR_late };
		call BCR_savedTick;
		BCR_rows pushBack ["tick", "end", time - BCR_t0, diag_frameNo, BCR_tick];
		BCR_end = time;
	};
};
[[{ BCR_end > 0 }, 10, 0.02] call BCT_waitUntil, "first tick or reference JOIN"] call BCT_assertTrue;
BCR_next = time;
private _monitor = addMissionEventHandler ["EachFrame", {
	private _due = time >= BCR_next;
	{
		private _state = [currentCommand _x, unitReady _x, (expectedDestination _x) param [1, ""],
			[_x, "move"] call bcombat_fnc_owner_holds, vectorMagnitude velocity _x == 0];
		if (_due || { (_x getVariable ["BCR_prev", []]) isNotEqualTo _state }) then {
			[_x, "sample"] call BCR_snapshot;
			_x setVariable ["BCR_prev", _state];
		};
	} forEach BCR_lanes;
	if (_due) then { BCR_next = time + 0.2 };
}];
private _anchor = BCR_end;
["conditions", bcombat_features_clock, BCR_sign, _anchor - BCR_t0, count allUnits] call BCR_log;
private _cover = objNull;
switch (true) do {
	case _timing: {
		private _pending = BCR_lanes - [BCR_reference];
		waitUntil {
			{
				if (time >= _anchor + bcombat_features_clock - (_x getVariable "BCR_lead")) then {
					_x call BCR_order;
					_pending = _pending - [_x];
				};
			} forEach (+_pending);
			_pending isEqualTo []
		};
	};
	case BCR_pairs: { call compile preprocessFileLineNumbers "pair.sqf" };
	case _relocate: { call compile preprocessFileLineNumbers "relocate.sqf" };
	case _block: { call compile preprocessFileLineNumbers "block.sqf" };
	default { call compile preprocessFileLineNumbers "orders.sqf" };
};
waitUntil { time >= _anchor + bcombat_features_clock + _window };
[[{ time - BCR_end < 2.85 && { !BCR_inside } }, 4, 0.02] call BCT_waitUntil, "clean exit between ticks"] call BCT_assertTrue;
isNil {
	bcombat_fnc_maintenance_tick = BCR_savedTick;
	bcombat_fnc_unstuck_unit = BCR_saved;
	removeMissionEventHandler ["EachFrame", _monitor];
	{ (_x select 0) removeEventHandler ["CommandChanged", _x select 1] } forEach _hooks;
};
private _restore = (bcombat_fnc_maintenance_tick isEqualTo BCR_savedTick) && { bcombat_fnc_unstuck_unit isEqualTo BCR_saved };
["restore", _restore, BCR_tick, time - BCR_t0, count BCR_rows] call BCR_log;
[_restore && { BCR_tick >= 3 }, "restore and scheduler"] call BCT_assertTrue;
{
	[_x, "tail", [behaviour _x, local _x, alive _x, isNull (_x findNearestEnemy _x)]] call BCR_snapshot;
} forEach BCR_lanes;
if (!isNull _cover) then { ["releaseLog", [_cover] call BCT_ownerEntries] call BCR_log };
{ _x call BCR_log } forEach BCR_rows;
[_items] call BCT_cleanup;
true
