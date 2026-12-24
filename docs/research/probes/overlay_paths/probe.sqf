// Which moves raise PathCalculated on the soldier himself, what the event carries, and how far he keeps to it.
// Lines: "ev" one event, "sum" one soldier over the window, "ids" what removing a handler does to the others.

private _men = [];
private _things = [];
OP_t0 = 0;

private _team = {
	params ["_name", "_at", "_n", "_behaviour", ["_side", west]];
	private _g = createGroup [_side, true];
	for "_i" from 0 to _n - 1 do {
		private _pos = _at vectorAdd [[0, 5, -5, 10, -10] select _i, -5 * _i, 0];
		private _u = _g createUnit [["B_Soldier_F", "O_Soldier_F"] select (_side == east), _pos, [], 0, "NONE"];
		_u setPosATL _pos;
		_u setDir 0;
		_u allowDamage false;
		_u setVariable ["OP_name", format ["%1%2", _name, _i]];
		_u setVariable ["OP_home", _at];
		_u setVariable ["OP_rec", createHashMapFromArray [["n", 0], ["plan", []], ["moving", 0], ["with", 0], ["near", 0], ["far", 0], ["points", []], ["short", []], ["cmds", createHashMap], ["last", getPosATL _u]]];
		_men pushBack _u;
		_u addEventHandler ["PathCalculated", {
			params ["_u", "_path"];
			private _rec = _u getVariable "OP_rec";
			private _home = _u getVariable "OP_home";
			private _rel = { params ["_p"]; if (count _p < 2) exitWith { [] }; [((_p select 0) - (_home select 0)) toFixed 1, ((_p select 1) - (_home select 1)) toFixed 1, (_p param [2, 0]) toFixed 2] };
			_rec set ["n", (_rec get "n") + 1];
			(expectedDestination _u) params [["_dest", []], ["_mode", ""]];
			private _len = 0;
			for "_i" from 1 to count _path - 1 do { _len = _len + ((_path select _i) distance2D (_path select (_i - 1))) };
			if (count _path > 1) then {
				_rec set ["plan", +_path];
				(_rec get "points") pushBack count _path;
				if (count _dest > 1) then { (_rec get "short") pushBack round ((_path select -1) distance2D _dest) };
			};
			if ((_rec get "n") > 14) exitWith {};
			["ev", _u getVariable "OP_name", (time - OP_t0) toFixed 2, diag_frameNo, currentCommand _u, _mode, count _path, _len toFixed 1,
				"from him", (if (_path isEqualTo []) then { -1 } else { (_path select 0) distance2D _u }) toFixed 1,
				"to dest", (if (_path isEqualTo [] || { count _dest < 2 }) then { -1 } else { (_path select -1) distance2D _dest }) toFixed 1,
				"him", (getPosASL _u select 2) toFixed 2, "dest", [_dest] call _rel, "path", (_path select [0, 7]) apply { [_x] call _rel }, [_path param [count _path - 1, []]] call _rel] call OP_log;
		}];
	};
	_g setBehaviour _behaviour;
	_g setCombatMode "YELLOW";
	units _g
};
private _wall = {
	params ["_at"];
	private _w = createVehicle ["Land_CncWall4_F", _at, [], 0, "CAN_COLLIDE"];
	_w setPosATL _at;
	_things pushBack _w;
};

private _walk = ["doMove", [600, 600, 0], 1, "AWARE"] call _team;
[[600, 620, 0]] call _wall;
private _fight = ["doMoveCombat", [900, 600, 0], 1, "COMBAT"] call _team;
[[900, 620, 0]] call _wall;
private _change = ["replaced", [1200, 600, 0], 1, "AWARE"] call _team;
private _halt = ["stopped", [1500, 600, 0], 1, "AWARE"] call _team;
private _moveTo = ["moveTo", [1800, 600, 0], 1, "AWARE"] call _team;
private _idle = ["idle", [2100, 600, 0], 4, "AWARE"] call _team;
private _follow = ["doFollow", [2400, 600, 0], 2, "AWARE"] call _team;
private _routes = [["wpAware", 1000, "AWARE"], ["wpCombat", 2000, "COMBAT"], ["wpSafe", 3000, "SAFE"], ["wpCareless", 4000, "CARELESS"]] apply {
	[[_x select 0, [_x select 1, 2500, 0], 5, _x select 2] call _team, [_x select 1, 2500, 0]]
};
{ [(_x select 1) vectorAdd [0, 60, 0]] call _wall } forEach _routes;
private _attack = ["attack", [6000, 2500, 0], 4, "AWARE"] call _team;
private _foe = ["foe", [6000, 2740, 0], 1, "AWARE", east] call _team;
{ _x disableAI "ALL"; removeAllWeapons _x } forEach _foe;
private _fire = ["doFire", [6000, 6000, 0], 1, "AWARE"] call _team;
private _foe2 = ["foe2", [6000, 6400, 0], 1, "AWARE", east] call _team;
{ _x disableAI "ALL"; removeAllWeapons _x } forEach _foe2;
// Men the attackers have to walk to: behind a wall, and 90 m off in the open. The leader stays put.
private _hunts = [["attackWall", 3000, true], ["attackOpen", 4500, false]] apply {
	_x params ["_name", "_at", "_hidden"];
	private _us = [_name, [_at, 6000, 0], 3, "COMBAT"] call _team;
	(_us select 0) disableAI "PATH";
	private _es = [_name + "Foe", [_at, 6090, 0], 1, "COMBAT", east] call _team;
	{ _x disableAI "MOVE"; _x disableAI "FIREWEAPON"; _x setUnitPos "UP" } forEach _es;
	if (_hidden) then { { [[_at + _x, 6084, 0]] call _wall } forEach [-12, -8, -4, 0, 4, 8, 12] };
	(group (_us select 0)) setCombatMode "RED";
	[_us, _es select 0]
};
sleep 3;

// Three handlers, the first removed: does the third still answer to its own number?
OP_hit = [];
private _u = _idle select 3;
private _ids = [1, 2, 3] apply { _u addEventHandler ["AnimChanged", compile format ["OP_hit pushBackUnique %1", _x]] };
_u removeEventHandler ["AnimChanged", _ids select 0];
private _info = _ids apply { _u getEventHandlerInfo ["AnimChanged", _x] };
_u removeEventHandler ["AnimChanged", _ids select 2];
_u playMoveNow "AmovPknlMstpSrasWrflDnon";
sleep 2;
["ids", _ids, _info, "answers after removing the first and the third", OP_hit] call OP_log;

OP_t0 = time;
isNil {
	(_walk select 0) doMove [600, 660, 0];
	(_fight select 0) doMove [900, 660, 0];
	(_change select 0) doMove [1200, 660, 0];
	(_halt select 0) doMove [1500, 660, 0];
	doStop (_moveTo select 0);
	doStop (_follow select 1);
	(_follow select 1) setPosATL [2440, 640, 0];
	{
		_x params ["_us", "_at"];
		private _wp = (group (_us select 0)) addWaypoint [_at vectorAdd [0, 400, 0], 0];
		_wp setWaypointType "MOVE";
	} forEach _routes;
	{ (group (_attack select 0)) reveal [_x, 4] } forEach _foe;
	(_attack select 0) enableAttack true;
	(_attack select 1) doTarget (_foe select 0);
	{ (group (_fire select 0)) reveal [_x, 4] } forEach _foe2;
	(_fire select 0) doFire (_foe2 select 0);
};
["orders"] call OP_log;
isNil {
	{
		_x params ["_us", "_e"];
		(group (_us select 0)) reveal [_e, 4];
		{ _x doFire _e } forEach (_us select [1, 2]);
	} forEach _hunts;
};
private _done = false;
while { time < OP_t0 + 60 } do {
	if (!_done && { time > OP_t0 + 4 }) then {
		_done = true;
		["change", (time - OP_t0) toFixed 2, diag_frameNo] call OP_log;
		(_moveTo select 0) moveTo [1800, 640, 0];
		(_change select 0) doMove [1240, 600, 0];
		doStop (_halt select 0);
		(_follow select 1) doFollow (_follow select 0);
		(group (_idle select 0)) setFormation "LINE";
		{ _x setCombatMode "RED"; } forEach [group (_attack select 0)];
	};
	isNil {
		{
			private _rec = _x getVariable "OP_rec";
			private _key = format ["%1/%2", currentCommand _x, (expectedDestination _x) param [1, ""]];
			private _now = getPosATL _x;
			private _moved = _now distance2D (_rec get "last");
			_rec set ["last", _now];
			if (_moved > 0.3) then {
				(_rec get "cmds") set [_key, ((_rec get "cmds") getOrDefault [_key, 0]) + 1];
				_rec set ["moving", (_rec get "moving") + 1];
				private _plan = _rec get "plan";
				if (_plan isEqualTo []) exitWith {};
				_rec set ["with", (_rec get "with") + 1];
				private _off = 1e6;
				for "_i" from 1 to count _plan - 1 do {
					private _a = +(_plan select (_i - 1));
					private _b = +(_plan select _i);
					{ _x set [2, 0] } forEach [_a, _b];
					private _ab = _b vectorDiff _a;
					private _l2 = (_ab vectorDotProduct _ab) max 0.0001;
					private _p = [_now select 0, _now select 1, 0];
					private _s = 0 max (((_p vectorDiff _a) vectorDotProduct _ab) / _l2) min 1;
					_off = _off min (_p distance2D (_a vectorAdd (_ab vectorMultiply _s)));
				};
				if (_off < 1.5) then { _rec set ["near", (_rec get "near") + 1] };
				if (_off > 3) then { _rec set ["far", (_rec get "far") + 1] };
			};
		} forEach _men;
	};
	sleep 0.25;
};
{
	private _rec = _x getVariable "OP_rec";
	private _pts = _rec get "points";
	private _short = _rec get "short";
	["sum", _x getVariable "OP_name", "events", _rec get "n", "moving", _rec get "moving", "with plan", _rec get "with", "within 1.5", _rec get "near", "over 3", _rec get "far",
		"points max", if (_pts isEqualTo []) then { 0 } else { selectMax _pts }, "end to dest", _short select [0, 12], "while", _rec get "cmds", "went", (_x distance2D (_x getVariable "OP_home")) toFixed 0] call OP_log;
} forEach _men;
[_men + _things] call BCT_cleanup;
true
