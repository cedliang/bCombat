// Which lock holds a man who has just hopped into cover under a dead leader, and how he is handed back.
// A follower gets the cover task 1 s after his leader's death. In the frame after it ends the probe gives him one lock:
//   none, PATH off, MOVE off, forceSpeed 0, forceSpeed 0.01
// The leader is alone behind a wall. The mate who will lead stands 40 m past the cover, so that the slot is away from both.
// Logged until he is promoted: the drift, the way towards the dead man, how long he takes to turn to a man shown at his side,
// and his shots. Then, by turns:
//   stop    doStop under the lock, the lock off half a second later, 5 s of watching, doFollow
//   follow  the lock off and doFollow in the same frame
params ["_base", "_n"];
call compile preprocessFileLineNumbers "probes\common.sqf";
if (isNil "BCT_spawnUnit") then { call compile preprocessFileLineNumbers "tests\helpers.sqf"; };
private _saved = [bcombat_allow_smoke_grenades, bcombat_degradation_distance];
bcombat_allow_smoke_grenades = false;
bcombat_degradation_distance = -1;
LL_lock = {
	params ["_u", "_kind", "_on"];
	switch (_kind) do {
		case "PATH";
		case "MOVE": { if (_on) then { _u disableAI _kind; } else { _u enableAI _kind; }; };
		case "speed 0": { _u forceSpeed ([-1, 0] select _on); };
		case "speed 0.01": { _u forceSpeed ([-1, 0.01] select _on); };
	};
};
private _all = [];
private _lanes = [];
{
	private _kind = _x;
	private _k = _forEachIndex;
	{
		private _far = _x;
		private _d = _forEachIndex;
		for "_r" from 0 to 2 do {
			private _start = _base vectorAdd [500 * _r + 1500 * _d - 1500, 600 * _k - 1200, 0];
			private _goal = _start vectorAdd [14, 0, 0];
			_all pushBack createVehicle ["Land_CncWall4_F", _goal vectorAdd [0, 1.45, 0], [], 0, "CAN_COLLIDE"];
			private _u = [west, _start] call BCT_spawnUnit;
			_u setPosATL _start;
			private _g = group _u;
			private _l = _g createUnit ["B_Soldier_F", _start vectorAdd [0, -_far, 0], [], 0, "CAN_COLLIDE"];
			private _m = _g createUnit ["B_Soldier_F", _start vectorAdd [54, 0, 0], [], 0, "CAN_COLLIDE"];
			// Nobody sees the leader fall, so nobody takes over before the 30 s are up.
			_all pushBack createVehicle ["Land_CncWall4_F", _start vectorAdd [0, 3 - _far, 0], [], 0, "CAN_COLLIDE"];
			_l setRank "LIEUTENANT";
			_m setRank "SERGEANT";
			_g selectLeader _l;
			private _s = [east, _start vectorAdd [0, 300, 0]] call BCT_spawnUnit;
			_s setDir 180;
			{ _s disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FIREWEAPON"];
			{ _x allowFleeing 0; _all pushBack _x; } forEach [_u, _l, _m, _s];
			_u allowDamage false;
			_s allowDamage false;
			_g setBehaviour "COMBAT";
			_g setCombatMode "BLUE";
			{ _x disableAI "PATH" } forEach [_u, _l, _m];
			_u setVariable ["LL_shots", 0];
			_u addEventHandler ["Fired", { (_this select 0) setVariable ["LL_shots", ((_this select 0) getVariable "LL_shots") + 1]; }];
			_lanes pushBack createHashMapFromArray [
				["u", _u], ["l", _l], ["m", _m], ["s", _s], ["g", _g], ["start", _start], ["goal", _goal], ["kind", _kind], ["far", _far], ["back", ["stop", "follow"] select ((_r + _k + _d) mod 2)],
				["locked", -1], ["at", []], ["cmd", ""], ["drift", 0], ["towards", 0], ["shown", -1], ["turned", -1], ["named", -1], ["phase", 0], ["stopcmd", ""], ["after", -1], ["go", -1], ["left", -1]
			];
		};
	} forEach [60, 150];
} forEach ["none", "PATH", "MOVE", "speed 0", "speed 0.01"];
{ [[_x get "u"] call BCT_waitUnitInit, "walker initialized"] call BCT_assertTrue } forEach _lanes;
sleep 5;
private _dies = time;
isNil { { (_x get "l") setDamage 1; } forEach _lanes; };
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
LL_tick = {
	{
		private _lane = _x;
		private _u = _lane get "u";
		private _s = _lane get "s";
		private _g = _lane get "g";
		private _kind = _lane get "kind";
		if (_lane get "locked" < 0) then {
			if (time - LL_t0 > 0.5 && { !([_u] call bcombat_fnc_cover_moving) }) then {
				[_u, _kind, true] call LL_lock;
				_lane set ["locked", time];
				_lane set ["at", getPosATL _u];
				_lane set ["cmd", currentCommand _u + "."];
				_lane set ["short", _u distance2D (_lane get "goal")];
			};
			continue;
		};
		private _at = _lane get "at";
		if (_lane get "named" < 0) then {
			_lane set ["drift", (_lane get "drift") max (_u distance2D _at)];
			_lane set ["towards", (_at distance2D (_lane get "l")) - (_u distance2D (_lane get "l"))];
			if (_lane get "shown" < 0 && { time - (_lane get "locked") > 2 }) then {
				_lane set ["shown", time];
				_lane set ["shots0", _u getVariable "LL_shots"];
				_s setPosATL (_u getPos [35, getDir _u + 110]);
				_g reveal [_s, 4];
				_u setUnitCombatMode "RED";
				_u doTarget _s;
			};
			if (_lane get "shown" >= 0 && { _lane get "turned" < 0 }) then {
				private _w = _u weaponDirection currentWeapon _u;
				private _off = abs ((((_u getDir _s) - ((_w select 0) atan2 (_w select 1)) + 540) mod 360) - 180);
				if (_off < 8) then { _lane set ["turned", time - (_lane get "shown")]; };
			};
			if (alive leader _g) then {
				_lane set ["named", time];
				_lane set ["shots", (_u getVariable "LL_shots") - (_lane getOrDefault ["shots0", 0])];
				_lane set ["at2", getPosATL _u];
			};
			continue;
		};
		private _new = leader _g;
		private _since = time - (_lane get "named");
		private _phase = _lane get "phase";
		if (_lane get "back" == "follow") then {
			if (_phase == 0) then {
				[_u, _kind, false] call LL_lock;
				_u doFollow _new;
				_lane set ["go", time];
				_lane set ["phase", 3];
			};
		} else {
			if (_phase == 0) then { doStop _u; _lane set ["phase", 1]; };
			if (_phase == 1 && { _since > 0.5 }) then {
				_lane set ["stopcmd", currentCommand _u + "."];
				[_u, _kind, false] call LL_lock;
				_lane set ["phase", 2];
			};
			if (_phase == 2 && { _since > 5.5 }) then {
				_lane set ["after", _u distance2D (_lane get "at2")];
				_lane set ["at2", getPosATL _u];
				_u doFollow _new;
				_lane set ["go", time];
				_lane set ["phase", 3];
			};
		};
		if (_phase == 3 && { _lane get "left" < 0 } && { _u distance2D (_lane get "at2") > 1 }) then { _lane set ["left", time - (_lane get "go")]; };
	} forEach LL_lanes;
};
LL_lanes = _lanes;
LL_t0 = _t0;
private _pfh = [{ call LL_tick; }, 0] call CBA_fnc_addPerFrameHandler;
waitUntil { sleep 1; time - _t0 > 110 || { (_lanes findIf { _x get "go" < 0 || { time - (_x get "go") < 12 } }) < 0 } };
[_pfh] call CBA_fnc_removePerFrameHandler;
{
	["lock %1, leader %2 m | task %3, locked after %4 s, %5 m short, command %6 | until the promotion after %7 s: drift %8 m, towards the dead man %9 m, turned after %10 s, shots %11 | %12: command under the lock %13, moved in 5 s %14 m, left 1 m after %15 s",
		_x get "kind", _x get "far", _x get "ok", ((_x get "locked") - _t0) toFixed 1, (_x getOrDefault ["short", -1]) toFixed 1, _x get "cmd",
		([-1, (_x get "named") - _dies] select (_x get "named" >= 0)) toFixed 1, (_x get "drift") toFixed 2, (_x get "towards") toFixed 1, (_x get "turned") toFixed 1, _x getOrDefault ["shots", -1],
		_x get "back", _x get "stopcmd", (_x get "after") toFixed 2, (_x get "left") toFixed 1] call CM_say;
} forEach _lanes;
[_all] call BCT_cleanup;
bcombat_allow_smoke_grenades = _saved select 0;
bcombat_degradation_distance = _saved select 1;
["lock"] call CM_reply;
