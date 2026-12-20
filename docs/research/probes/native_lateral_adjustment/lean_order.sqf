// How fast a personal Move takes a soldier out of a held kneel at the end of a concrete wall, with and without
// the native lean. One lane per site, 2300 m apart, synthetic hold after a personal sighting (as
// tests/lean_fixture.sqf). The opponent stays alive and on hold fire throughout. The look or return fire starts at
// 0, the Move comes at LO_order. Lane kinds:
//   vol, react         2.35 m: a voluntary look or reactive return fire chooses the lean and fires from it
//   view, viewReact    2.72 m: the neutral kneel already sees, so he fires without leaning
//   blind              1.39 m, deeper: nothing to see, nothing fired (the native start of the Move alone)
//   volGone            as vol, but the opponent is deleted just before the Move
//   volClear, reactClear, viewClear   as vol, react, view, with the running task cleared at the Move
//   volUnwatch, volForget              as vol, with doWatch and doTarget cleared, or the contact forgotten, at the
//                                      Move (isolates the engine's own targeting; never a bCombat input)
// Logs "[lo]" rows: [lane, t, command, animation, lean record, peek, distance from the hold, forced speed, task,
// hold order in the fire state, fire pause, speed, expected destination kind]. Reader: analysis/order.py.
private _saved = [bcombat_degradation_distance, bcombat_allow_initiative, bcombat_allow_halt_cover, bcombat_allow_lean];
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = false;
bcombat_allow_halt_cover = false;
bcombat_allow_lean = missionNamespace getVariable ["LO_lean", true];
private _orderAt = missionNamespace getVariable ["LO_order", 3];
private _kinds = missionNamespace getVariable ["LO_kinds", ["vol", "vol", "react", "react", "view", "view", "viewReact", "blind", "blind",
	"volGone", "volClear", "volClear", "reactClear", "viewClear"]];
private _relOf = createHashMapFromArray [["vol", [2.35, -1.9]], ["react", [2.35, -1.9]], ["view", [2.72, -1.9]], ["viewReact", [2.72, -1.9]],
	["blind", [1.39, -2.45]], ["volGone", [2.35, -1.9]], ["volClear", [2.35, -1.9]], ["reactClear", [2.35, -1.9]], ["viewClear", [2.72, -1.9]],
	["volUnwatch", [2.35, -1.9]], ["volForget", [2.35, -1.9]]];
private _lanes = [];
private _all = [];
{
	private _kind = _x;
	private _rel = _relOf get _kind;
	private _base = [1060 + 2300 * (_forEachIndex mod 4), 1050 + 2300 * floor (_forEachIndex / 4), 0];
	private _pos = _base vectorAdd [_rel select 0, _rel select 1, 0];
	private _u = [west, _pos] call BCT_spawnUnit;
	private _e = [east, _base vectorAdd [0, 75, 0]] call BCT_spawnUnit;
	{
		_x allowDamage false;
		_x allowFleeing 0;
		if (_x == _e) then { _x disableAI "PATH"; };
		_x disableAI "AUTOCOMBAT";
		(group _x) setBehaviour "COMBAT";
		(group _x) setCombatMode "BLUE";
	} forEach [_u, _e];
	_u setPosATL _pos;
	_u setDir 0;
	_u setUnitPosWeak "Middle";
	_u setVariable ["bcombat_stance", "Middle"];
	_e setUnitPos "UP";
	_e setDir 180;
	doStop _u;
	[group _u] call bcombat_fnc_group_halt_state;
	_lanes pushBack [_u, _e, _base, format ["%1#%2", _kind, _forEachIndex], _kind];
	_all append [_u, _e];
} forEach _kinds;
{ [_x, 8] call BCT_waitUnitInit; } forEach _all;
[{
	_lanes findIf {
		_x params ["_u", "_e"];
		currentCommand _u != "STOP" || { animationState _u != "amovpknlmstpsraswrfldnon" }
			|| { ([_u, _u targetKnowledge _e] call bcombat_fnc_opening_age) < 0 }
	} < 0
}, 14] call BCT_waitUntil;
(call compile preprocessFileLineNumbers "tests\initiative_helpers.sqf") params ["", "_quiet"];
isNil {
	{
		_x params ["_u", "_e", "_base"];
		private _wall = createVehicle ["Land_CncWall4_F", _base, [], 0, "CAN_COLLIDE"];
		_wall setDir 0;
		_wall setPosATL _base;
		_all pushBack _wall;
		private _epoch = ([group _u] call bcombat_fnc_group_halt_state) select 1;
		private _at = getPosATL _u;
		[_u, _at, "halt", _epoch] call bcombat_fnc_cover_begin;
		[_u, _u, _at, []] call bcombat_fnc_cover_claim_move;
		[_u, "move", ["STOP", _at]] call bcombat_fnc_owner_note_issued;
		[_u] call bcombat_fnc_cover_end_move;
		[_u, time + 4, time + 60, 4, _e] call bcombat_fnc_cover_hold_begin;
		[_u, _at, 30] call bcombat_fnc_cover_blacklist_add;
		_x pushBack _at;
	} forEach _lanes;
};
sleep 3;
{
	(_x select 0) addEventHandler ["FiredMan", {
		params ["_u", "_weapon"];
		if (_weapon == primaryWeapon _u) then { diag_log format ["[lo shot] %1", [_u getVariable ["LO_lane", ""], time - LO_start, animationState _u]]; };
	}];
	(_x select 0) setVariable ["LO_lane", _x select 3];
} forEach _lanes;
LO_start = time;
isNil {
	bcombat_allow_initiative = true;
	{
		_x params ["_u", "_e", "_base", "_lane", "_kind"];
		(group _u) setCombatMode "YELLOW";
		_u setUnitCombatMode "YELLOW";
		[_u] call _quiet;
		private _result = if (_kind in ["react", "viewReact", "reactClear"]) then {
			[_u, "bcombat_fnc_task_fire", bcombat_task_prio_return_fire, [_e, 1]] call bcombat_fnc_task_set
		} else {
			[_u, _e, true] call bcombat_fnc_initiative_try
		};
		diag_log format ["[lo start] %1", [_lane, _result, ((_u getVariable ["bcombat_fire_state", createHashMap]) getOrDefault ["opening", []]) param [0, ""]]];
	} forEach _lanes;
};
private _ordered = false;
private _gone = false;
while { time - LO_start < _orderAt + 13 } do {
	private _t = time - LO_start;
	if (!_gone && { _t >= _orderAt - 0.1 }) then {
		_gone = true;
		{ deleteVehicle (_x select 1); } forEach (_lanes select { (_x select 4) == "volGone" });
	};
	if (!_ordered && { _t >= _orderAt }) then {
		_ordered = true;
		isNil {
			{
				_x params ["_u", "_e", "_base", "_lane", "_kind"];
				_u doMove (_base vectorAdd [0, -20, 0]);
				if (_kind in ["volClear", "reactClear", "viewClear"]) then { [_u] call bcombat_fnc_task_clear; };
				if (_kind == "volUnwatch") then { _u doWatch objNull; _u doTarget objNull; };
				if (_kind == "volForget") then { _u forgetTarget _e; };
				diag_log format ["[lo order] %1", [_lane, _t, currentCommand _u, animationState _u]];
			} forEach _lanes;
		};
	};
	{
		_x params ["_u", "_e", "_base", "_lane", "_kind", "_at"];
		private _fire = _u getVariable ["bcombat_fire_state", createHashMap];
		diag_log format ["[lo] %1", [_lane, _t, currentCommand _u, animationState _u, (_u getVariable ["bcombat_lean", []]) param [0, ""],
			_u getVariable ["bcombat_peek_stance", ""], _u distance2D _at, getForcedSpeed _u, [_u] call bcombat_fnc_task_get_name,
			"holdOrder" in _fire, _fire getOrDefault ["paused", false], vectorMagnitude velocity _u, (expectedDestination _u) param [1, ""]]];
	} forEach _lanes;
	sleep 0.05;
};
{ diag_log format ["[lo log] %1", [_x select 3, ((_x select 0) getVariable ["bcombat_owner_log", []]) select { (_x select 1) in ["lean", "edge", "cover"] }]]; } forEach _lanes;
[_all] call BCT_cleanup;
bcombat_degradation_distance = _saved select 0;
bcombat_allow_initiative = _saved select 1;
bcombat_allow_halt_cover = _saved select 2;
bcombat_allow_lean = _saved select 3;
