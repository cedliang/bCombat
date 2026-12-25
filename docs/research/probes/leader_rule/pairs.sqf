// The pair trials of the cover policy study for three ways of a follower whose leader runs to cover in the same moment.
// Run by ../moving_start/start/run.py. Set in front of it:
//   LR_arm    "rule" (the rule of master: he walks), "own" (his own doMove and the run at once), "bare" (the rule taken out
//             and nothing in its place, the state before it came)
//   LR_dev    the dev feature Body. "own" needs it.
//   LR_scene  "march" (AWARE, on a waypoint), "combat" (COMBAT, on a waypoint), "halt" (COMBAT, no waypoint, they stand)
//   LR_size   2 or 6 men
//   LR_event  what a mission does 0.3 s after the shots: "none", "move" (the follower ordered away), "stop" (he is stopped),
//             "squad" (all are ordered away), "follow" (he is called back),
//             "waypoint" (the squad's waypoint is moved to where it goes later in every other trial)
// A close pass for every man in the same frame, the leader first in one lane and last in the next. A rock 12 m to the left of
// the leader and 12 m to the right of his follower, as in the study. With six men each has a rock of his own.
private _patched = LR_arm != "bare";
if (!_patched) then {
	private _file = preprocessFileLineNumbers "x\bcombat\addons\main\lib\task.sqf";
	private _at = _file find "if (_walkFirst && { !_ownFirst }) exitWith";
	if (_at < 0) exitWith {};
	_patched = true;
	call compile ((_file select [0, _at]) + "if (false) exitWith" + (_file select [_at + count "if (_walkFirst && { !_ownFirst }) exitWith"]));
};
[_patched, "the rule was not found in the task"] call BCT_assertTrue;
bcombat_dev_body = LR_dev;
bcombat_cover_behind_leader = LR_arm == "own";
bcombat_degradation_distance = -1;
bcombat_allow_smoke_grenades = false;
bcombat_allow_halt_cover = false;
bcombat_allow_initiative = false;
LR_ask = bcombat_fnc_hop_order_replaced;
bcombat_fnc_hop_order_replaced = {
	private _answer = _this call LR_ask;
	if (_answer && { isNil { (_this select 0) getVariable "LR_replaced" } }) then { (_this select 0) setVariable ["LR_replaced", time]; };
	_answer
};

private _rock = { private _o = createVehicle ["Land_Stone_8m_F", _this, [], 0, "CAN_COLLIDE"]; _o setDir 0; _o setPosATL _this; };
private _lanes = [];
private _slots = [[0, 0, 0], [5, -5, 0], [-5, -5, 0], [10, -10, 0], [-10, -10, 0], [15, -15, 0]] select [0, LR_size];
for "_i" from 0 to ([11, 5] select (LR_size > 2)) do {
	private _base = [900 + (_i mod 4) * 1500, 900 + floor (_i / 4) * 1500, 0];
	private _g = createGroup [west, true];
	private _team = _slots apply {
		private _m = _g createUnit ["B_Soldier_F", _base vectorAdd _x, [], 0, "NONE"];
		_m setPosATL (_base vectorAdd _x);
		_m setDir 0;
		_m allowDamage false;
		_m allowFleeing 0;
		_m setUnitPos "UP";
		_m
	};
	_g setBehaviour (["COMBAT", "AWARE"] select (LR_scene == "march"));
	_g setCombatMode "BLUE";
	private _v = [east, _base vectorAdd [0, 165, 0]] call BCT_spawnUnit;
	_v allowDamage false;
	removeAllWeapons _v;
	_v disableAI "ALL";
	_v setDir 180;
	_lanes pushBack createHashMapFromArray [["n", _i], ["team", _team], ["v", _v], ["base", _base], ["g", _g], ["men", []]];
};
{ { [_x] call BCT_waitUnitInit; } forEach (_x get "team"); } forEach _lanes;
{
	(_x get "team" select 0) reveal [_x get "v", 4];
	if (LR_scene != "halt") then { ((_x get "g") addWaypoint [(_x get "base") vectorAdd [0, 510, 0], 0]) setWaypointType "MOVE"; };
} forEach _lanes;
sleep 9;

private _clear = {
	params ["_v", "_m"];
	private _eye = eyePos _v;
	([0.5, 1.0] apply { count (lineIntersectsSurfaces [_eye, (getPosASL _m) vectorAdd [0, 0, _x], _v, _m, true, 1, "GEOM", "NONE"]) == 0 })
};
{
	private _lane = _x;
	private _team = _lane get "team";
	private _v = _lane get "v";
	isNil {
		{
			private _side = [[-12, 0, 0], [12, 0, 0]] select (_forEachIndex mod 2);
			((getPosATL _x) vectorAdd _side) call _rock;
		} forEach _team;
		_lane set ["t0", time];
		private _order = if ((_lane get "n") mod 2 == 0) then { _team } else { (_team select [1]) + [_team select 0] };
		{
			_x setVariable ["bcombat_suppression_level", 100];
			[_x, _v, getPosATL _v, 1] call bcombat_fnc_bullet_incoming;
		} forEach _order;
		_lane set ["men", _team apply {
			createHashMapFromArray [["u", _x], ["at", getPosASL _x], ["speed", vectorMagnitude velocity _x], ["spot", [_x] call bcombat_fnc_cover_target],
				["hidden", -1], ["shelter", -1], ["near", -1], ["exposed", 0], ["seen", 0], ["back", -1]]
		}];
	};
	if (LR_event != "none") then {
		[{
			params ["_team", "_away"];
			_team params ["_u", "_p"];
			_p setVariable ["LR_orderAt", [time, getPosASL _p]];
			switch (LR_event) do {
				case "move": { _p doMove _away; };
				case "stop": { doStop _p; };
				case "squad": { _team doMove _away; };
				case "follow": { _p doFollow _u; };
				case "waypoint": { [group _u, currentWaypoint (group _u)] setWaypointPosition [_away vectorAdd [-520, 50, 0], 0]; };
			};
		}, [_team, (_lane get "base") vectorAdd [120, 60, 0]], 0.3] call CBA_fnc_waitAndExecute;
	};
	sleep 0.1;
} forEach _lanes;

private _end = time + 45;
private _turned = false;
private _turnAt = time + 16;
while { time < _end } do {
	{
		private _lane = _x;
		private _v = _lane get "v";
		private _t = time - (_lane get "t0");
		{
			private _r = _x;
			private _m = _r get "u";
			private _spot = _r get "spot";
			if (_t <= 15) then {
				private _open = [_v, _m] call _clear;
				if (true in _open) then { _r set ["exposed", (_r get "exposed") + 1]; };
				_r set ["seen", (_r get "seen") + 1];
				if (_spot isNotEqualTo []) then {
					if (_r get "near" < 0 && { _m distance2D _spot <= ((_r get "at") distance2D _spot) - 2 }) then { _r set ["near", _t]; };
					if (_m distance2D _spot <= 3 && { !(true in _open) }) then {
						if (_r get "hidden" < 0) then { _r set ["hidden", _t]; };
						if (_r get "shelter" < 0 && { _t - (_r get "hidden") >= 1 }) then { _r set ["shelter", _r get "hidden"]; };
					} else { _r set ["hidden", -1]; };
				};
			};
			private _ordered = _m getVariable ["LR_orderAt", []];
			if (_ordered isNotEqualTo []) then {
				private _since = time - (_ordered select 0);
				// How far he had come from where the order reached him two seconds after it.
				if (_since >= 2 && { !("moved" in _r) }) then { _r set ["moved", _m distance2D (_ordered select 1)]; };
			};
			if (_t > 4 && { _r get "back" < 0 } && { !([_m, "move"] call bcombat_fnc_owner_holds) }) then { _r set ["back", _t]; };
		} forEach (_lane get "men");
	} forEach _lanes;
	if (!_turned && { time >= _turnAt }) then {
		_turned = true;
		if (LR_scene != "halt") then { { [_x get "g", currentWaypoint (_x get "g")] setWaypointPosition [(_x get "base") vectorAdd [-400, 110, 0], 0]; } forEach _lanes; };
		{ { _x set ["turnFrom", getPosASL (_x get "u")]; } forEach (_x get "men"); } forEach _lanes;
	};
	sleep 0.1;
};
{
	private _lane = _x;
	private _goal = (_lane get "base") vectorAdd ([[-400, 110, 0], [120, 60, 0]] select (LR_event in ["move", "squad"]));
	{
		private _r = _x;
		private _m = _r get "u";
		private _t0 = _lane get "t0";
		private _log = (_m getVariable ["bcombat_owner_log", []]) select { (_x select 1) == "cover" && { (_x select 0) >= _t0 } && { (_x select 0) < _t0 + 15 } };
		private _started = _log select { (_x select 2) == "moving" };
		private _held = _log select { (_x select 2) in ["holding", "arrived"] };
		private _lost = _log select { (_x select 2) == "abandoned" };
		["MAN|n=%1|man=%2|speed=%3|spot=%4|first=%5|start=%6|near=%7|held=%8|heldAt=%9|lost=%10|shelter=%11|open=%12|replaced=%13|lostAt=%14|moved=%15",
			_lane get "n", _forEachIndex, (_r get "speed") toFixed 1, if ((_r get "spot") isEqualTo []) then { -1 } else { ((_r get "at") distance2D (_r get "spot")) toFixed 1 },
			if (_started isEqualTo []) then { "" } else { (_started select 0) select [4, 2] }, if (_started isEqualTo []) then { -1 } else { ((_started select 0 select 0) - _t0) toFixed 2 },
			(_r get "near") toFixed 2, _held isNotEqualTo [], if (_held isEqualTo []) then { -1 } else { ((_held select 0 select 0) - _t0) toFixed 2 },
			if (_lost isEqualTo []) then { "" } else { _lost select 0 select 5 }, (_r get "shelter") toFixed 2, ((_r get "exposed") / ((_r get "seen") max 1)) toFixed 2,
			((_m getVariable ["LR_replaced", -1 + _t0]) - _t0) toFixed 2, if (_lost isEqualTo []) then { -1 } else { ((_lost select 0 select 0) - _t0) toFixed 2 },
			(_r getOrDefault ["moved", -1]) toFixed 1] call MS_log;
		["AFTER|n=%1|man=%2|back=%3|formation=%4|leader=%5|toLeader=%6|gain=%7|goal=%8|command=%9|entries=%10",
			_lane get "n", _forEachIndex, (_r get "back") toFixed 1, [_m] call bcombat_fnc_in_formation, _m == leader _m, (_m distance2D leader _m) toFixed 0,
			(((_r getOrDefault ["turnFrom", _r get "at"]) distance2D _goal) - (_m distance2D _goal)) toFixed 0, (_m distance2D _goal) toFixed 0,
			[currentCommand _m, (expectedDestination _m) param [1, ""]], (_log apply { [((_x select 0) - _t0) toFixed 2, _x select 2, _x select 4, _x select 5] }) select [0, 6]] call MS_log;
	} forEach (_lane get "men");
} forEach _lanes;
true
