// Compare the actual scheduled helper with the same tick minus just that call.
// Separate groups, no opponents. Record edges and visits before interpreting distance.
if (_hc || { _mode != "normal" } || { !(call BCR_clearStock) }) exitWith { false };
if !(_case in ["observe", "trace", "plain", "bypass"]) exitWith { false };
BCR_arm = _case;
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
if (BCR_sign < 0) then { reverse _catalog };
private _items = [];
{
	_x params ["_label", "_dist"];
	private _i = _forEachIndex;
	private _start = [3100 + 180 * (_i mod 4), 3200 + 160 * floor (_i / 4), 0];
	private _goal = _start vectorAdd [BCR_sign * _dist, 0, 0];
	if (_label in ["ring", "farRing"]) then {
		{
			private _edge = _x;
			{
				private _wall = createVehicle ["Land_CncWall4_F", _goal vectorAdd [_edge, _x, 0], [], 0, "CAN_COLLIDE"];
				_wall setDir 90;
				_items pushBack _wall;
			} forEach [-4, 0, 4];
			{
				private _wall = createVehicle ["Land_CncWall4_F", _goal vectorAdd [_x, _edge, 0], [], 0, "CAN_COLLIDE"];
				_wall setDir 0;
				_items pushBack _wall;
			} forEach [-2, 2];
		} forEach [-4, 4];
	};
	private _u = [west, _start] call BCT_spawnUnit;
	_u setPosATL _start;
	_u setDir (90 * BCR_sign);
	(group _u) setCombatMode "BLUE";
	(group _u) setBehaviour "COMBAT";
	_u setVariable ["BCR_lane", [_label, _start, _goal]];
	(group _u) setVariable ["BCR_actor", _u];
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
if (_case == "trace") then { call compile preprocessFileLineNumbers "trace.sqf" };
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
		[if (_label in ["ring", "farRing"]) then { _view <= 0.01 } else { _view >= 0.9 }, "initial view"] call BCT_assertTrue;
	};
	private _eh = (group _x) addEventHandler ["CommandChanged", {
		[(_this select 0) getVariable "BCR_actor", "cmd", [_this select 1, BCR_inside]] call BCR_snapshot;
	}];
	_hooks pushBack [group _x, _eh];
} forEach BCR_lanes;
BCR_late = BCR_lanes select { ((_x getVariable "BCR_lane") select 0) find "edge" == 0 };
if (_case != "plain") then { bcombat_fnc_unstuck_unit = BCR_observe };
bcombat_fnc_maintenance_tick = {
	BCR_tick = BCR_tick + 1;
	BCR_rows pushBack ["tick", "begin", time - BCR_t0, diag_frameNo, BCR_tick];
	if (BCR_tick == 2) then { { _x call BCR_order } forEach BCR_late };
	call BCR_savedTick;
	BCR_rows pushBack ["tick", "end", time - BCR_t0, diag_frameNo, BCR_tick];
	BCR_end = time;
};
[{ BCR_end > 0 }, 6, 0.02] call BCT_waitUntil;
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
private _ahead = objNull;
sleep 0.45;
{
	private _label = (_x getVariable "BCR_lane") select 0;
	if (_label == "release") then { _cover = _x };
	if (_label == "ahead") then { _ahead = _x } else {
		if !(_x in BCR_late) then { _x call BCR_order };
	};
} forEach BCR_lanes;
private _planned = [{
	currentCommand _cover == "MOVE" && { (expectedDestination _cover) param [1,""] == "LEADER PLANNED" }
}, 1.8, 0.02] call BCT_waitUntil;
private _spot = ((_cover getVariable "BCR_lane") select 1) vectorAdd [4 * BCR_sign, 6, 0];
private _started = _planned && {
	[_cover, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_spot, objNull, 2]]] call bcombat_fnc_task_set
};
[_cover, "task", [_planned, _started]] call BCR_snapshot;
[_started, "cover dispatch"] call BCT_assertTrue;
waitUntil { time >= _anchor + bcombat_features_clock - 0.08 };
_ahead call BCR_order;
waitUntil { time >= _anchor + bcombat_features_clock + _window };
waitUntil { time - BCR_end < 2.85 && { !BCR_inside } };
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
["releaseLog", [_cover] call BCT_ownerEntries] call BCR_log;
{ _x call BCR_log } forEach BCR_rows;
[_items] call BCT_cleanup;
true
