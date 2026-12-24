// A walk to cover whose leader has just died, with bCombat on. A follower gets the cover task 1 s after his leader's death,
// as reactive cover submits it, against the same walk under a living leader.
//   hop    14 m in the open under fire: a direct hop along the lane, no order needed
//   order  the same with direct hops and steady travel switched off: a doMove
// Logged: the command 0.3 s after the task, the first step, the arrival, the promotion, and what he does 6 s after the task ended.
params ["_base", "_n"];
call compile preprocessFileLineNumbers "probes\common.sqf";
// A client has not loaded the harness helpers.
if (isNil "BCT_spawnUnit") then { call compile preprocessFileLineNumbers "tests\helpers.sqf"; };
private _saved = [bcombat_allow_direct_hop, bcombat_allow_steady_travel, bcombat_allow_smoke_grenades, bcombat_degradation_distance];
bcombat_allow_smoke_grenades = false;
bcombat_degradation_distance = -1;
{
	_x params ["_kind", "_dead"];
	bcombat_allow_direct_hop = _kind == "hop";
	bcombat_allow_steady_travel = _kind == "hop";
	private _all = [];
	private _lanes = [];
	for "_r" from 0 to 5 do {
		private _start = _base vectorAdd [600 * (_r mod 3) - 600, 700 * floor (_r / 3), 0];
		private _goal = _start vectorAdd [14, 0, 0];
		_all pushBack createVehicle ["Land_CncWall4_F", _goal vectorAdd [0, 1.45, 0], [], 0, "CAN_COLLIDE"];
		private _u = [west, _start] call BCT_spawnUnit;
		_u setPosATL _start;
		private _g = group _u;
		private _l = _g createUnit ["B_Soldier_F", _start vectorAdd [0, -60, 0], [], 0, "CAN_COLLIDE"];
		_g selectLeader _l;
		_l disableAI "PATH";
		private _s = [east, _start vectorAdd [0, 300, 0]] call BCT_spawnUnit;
		_s setDir 180;
		{ _s disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FIREWEAPON"];
		{ _x allowFleeing 0; _all pushBack _x; } forEach [_u, _l, _s];
		_u allowDamage false;
		_s allowDamage false;
		_g setBehaviour "COMBAT";
		_g setCombatMode "BLUE";
		_u disableAI "PATH";
		_lanes pushBack createHashMapFromArray [["u", _u], ["l", _l], ["s", _s], ["g", _g], ["start", _start], ["goal", _goal], ["early", ""], ["first", -1], ["there", -1], ["named", -1], ["end", -1], ["later", ""]];
	};
	{ [[_x get "u"] call BCT_waitUnitInit, "walker initialized"] call BCT_assertTrue } forEach _lanes;
	sleep 5;
	private _dies = time;
	if (_dead) then { isNil { { (_x get "l") setDamage 1; } forEach _lanes; }; };
	sleep 1;
	private _t0 = time;
	isNil {
		{
			private _u = _x get "u";
			private _s = _x get "s";
			_u enableAI "PATH";
			_s setPosATL ((_x get "start") vectorAdd [0, 18, 0]);
			(_x get "g") reveal [_s, 4];
			private _meta = createHashMapFromArray [["threatASL", (getPosASL _s) vectorAdd [0, 0, 1.4]]];
			_x set ["ok", [_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_x get "goal", objNull, 2, _meta], _s, "incoming fire"]] call bcombat_fnc_task_set];
		} forEach _lanes;
	};
	waitUntil {
		sleep 0.05;
		private _now = time - _t0;
		{
			private _u = _x get "u";
			if ((_x get "early") == "" && { _now > 0.3 }) then { _x set ["early", currentCommand _u + "."]; };
			if ((_x get "first") < 0 && { _u distance2D (_x get "start") > 0.5 }) then { _x set ["first", _now]; };
			if ((_x get "there") < 0 && { _u distance2D (_x get "goal") < 2.5 }) then { _x set ["there", _now]; };
			if ((_x get "named") < 0 && { alive leader (_x get "g") }) then { _x set ["named", time - _dies]; };
			if ((_x get "end") < 0 && { _now > 0.5 } && { !([_u] call bcombat_fnc_cover_moving) }) then { _x set ["end", _now]; };
			if ((_x get "end") >= 0 && { (_x get "later") == "" } && { _now - (_x get "end") > 6 }) then {
				_x set ["later", format ["command %1, hold %2, %3 m from the spot", currentCommand _u, ([_u] call bcombat_fnc_cover_hold) isNotEqualTo [], (_u distance2D (_x get "goal")) toFixed 1]];
			};
		} forEach _lanes;
		_now > 45
	};
	{
		["%1, leader %2 | accepted %3, command after 0.3 s %4, first step %5 s, at the spot %6 s, task over %7 s | new leader %8 s after the death | 6 s later: %9",
			_kind, ["alive", "dead"] select _dead, _x get "ok", _x get "early", (_x get "first") toFixed 1, (_x get "there") toFixed 1, (_x get "end") toFixed 1,
			(_x get "named") toFixed 1, _x get "later"] call CM_say;
	} forEach _lanes;
	[_all] call BCT_cleanup;
	sleep 2;
} forEach [["hop", false], ["hop", true], ["order", false], ["order", true]];
bcombat_allow_direct_hop = _saved select 0;
bcombat_allow_steady_travel = _saved select 1;
bcombat_allow_smoke_grenades = _saved select 2;
bcombat_degradation_distance = _saved select 3;
["dead_walk"] call CM_reply;
