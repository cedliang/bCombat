// A soldier under a lock still has the path he was on before his hop. Which lock keeps Arma from putting him back on it?
// As lock.sqf, with the build before the prototype: hop into cover under a dead leader, one lock in the frame after the task ends.
//   still14, still9   he stood when he was asked, 14 or 9 m from the cover
//   run               he was running after his formation, the cover 10 m to his side
// Logged over the 20 s after the lock: how far he got, the largest step within one frame, and when.
params ["_base", "_n"];
call compile preprocessFileLineNumbers "probes\common.sqf";
if (isNil "BCT_spawnUnit") then { call compile preprocessFileLineNumbers "tests\helpers.sqf"; };
private _saved = [bcombat_allow_smoke_grenades, bcombat_degradation_distance];
bcombat_allow_smoke_grenades = false;
bcombat_degradation_distance = -1;
LL_lock = {
	params ["_u", "_kind"];
	switch (_kind) do {
		case "PATH": { _u disableAI "PATH"; };
		case "speed 0": { _u forceSpeed 0; };
		case "speed 0.01": { _u forceSpeed 0.01; };
		case "both": { _u disableAI "PATH"; _u forceSpeed 0.01; };
	};
};
private _all = [];
private _lanes = [];
{
	private _kind = _x;
	private _k = _forEachIndex;
	{
		_x params ["_how", "_way"];
		private _d = _forEachIndex;
		for "_r" from 0 to 3 do {
			private _start = _base vectorAdd [300 * (_r + 4 * _d) - 1600, 500 * _k - 1200, 0];
			private _u = [west, _start] call BCT_spawnUnit;
			_u setPosATL _start;
			private _g = group _u;
			private _l = _g createUnit ["B_Soldier_F", _start vectorAdd [0, 90, 0], [], 0, "CAN_COLLIDE"];
			private _m = _g createUnit ["B_Soldier_F", _start vectorAdd [54, 0, 0], [], 0, "CAN_COLLIDE"];
			_all pushBack createVehicle ["Land_CncWall4_F", _start vectorAdd [0, 87, 0], [], 0, "CAN_COLLIDE"];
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
			_lanes pushBack createHashMapFromArray [["u", _u], ["l", _l], ["s", _s], ["g", _g], ["kind", _kind], ["how", _how], ["way", _way],
				["asked", -1], ["locked", -1], ["last", []], ["step", 0], ["stepAt", -1], ["far", 0], ["named", -1], ["short", -1]];
		};
	} forEach [["still14", 14], ["still9", 9], ["run", 10]];
} forEach ["none", "PATH", "speed 0", "speed 0.01", "both"];
{ [[_x get "u"] call BCT_waitUnitInit, "walker initialized"] call BCT_assertTrue } forEach _lanes;
sleep 5;
LL_dies = time;
isNil { { (_x get "l") setDamage 1; } forEach _lanes; };
sleep 0.2;
isNil { { if ((_x get "how") == "run") then { (_x get "u") enableAI "PATH"; }; } forEach _lanes; };
LL_tick = {
	{
		private _lane = _x;
		private _u = _lane get "u";
		if (_lane get "asked" < 0) then {
			if (time - LL_dies < 1 || { (_lane get "how") == "run" && { vectorMagnitude velocity _u < 2.5 } && { time - LL_dies < 6 } }) then { continue };
			private _from = getPosATL _u;
			_from set [2, 0];
			private _goal = _from vectorAdd [_lane get "way", [0, 2] select ((_lane get "how") == "run"), 0];
			LL_all pushBack createVehicle ["Land_CncWall4_F", _goal vectorAdd [0, 1.45, 0], [], 0, "CAN_COLLIDE"];
			private _s = _lane get "s";
			_u enableAI "PATH";
			_s setPosATL (_from vectorAdd [0, 18, 0]);
			(_lane get "g") reveal [_s, 4];
			// Brake a runner, as no hop joins a run.
			if ((_lane get "how") == "run") then { _u forceSpeed 0.01; };
			_lane set ["asked", time];
			_lane set ["goal", _goal];
			continue;
		};
		if (isNil { _lane get "ok" }) then {
			if ((_lane get "how") == "run" && { vectorMagnitude velocity _u > 0.5 } && { time - (_lane get "asked") < 2 }) then { continue };
			_u forceSpeed -1;
			private _s = _lane get "s";
			private _meta = createHashMapFromArray [["threatASL", (getPosASL _s) vectorAdd [0, 0, 1.4]]];
			_lane set ["asked", time];
			_lane set ["ok", [_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_lane get "goal", objNull, 2, _meta], _s, "incoming fire"]] call bcombat_fnc_task_set];
			continue;
		};
		if (_lane get "locked" < 0) then {
			if (time - (_lane get "asked") > 0.5 && { !([_u] call bcombat_fnc_cover_moving) }) then {
				[_u, _lane get "kind"] call LL_lock;
				_lane set ["locked", time];
				_lane set ["at", getPosATL _u];
				_lane set ["last", getPosATL _u];
				_lane set ["short", _u distance2D (_lane get "goal")];
			};
			continue;
		};
		if (_lane get "named" < 0 && { alive leader (_lane get "g") }) then { _lane set ["named", time - LL_dies]; };
		if (time - (_lane get "locked") > 20 || { _lane get "named" >= 0 }) then { continue };
		private _step = _u distance2D (_lane get "last");
		_lane set ["last", getPosATL _u];
		if (_step > (_lane get "step")) then { _lane set ["step", _step]; _lane set ["stepAt", time - (_lane get "locked")]; };
		_lane set ["far", (_lane get "far") max (_u distance2D (_lane get "at"))];
	} forEach LL_lanes;
};
LL_all = _all;
LL_lanes = _lanes;
private _pfh = [{ call LL_tick; }, 0] call CBA_fnc_addPerFrameHandler;
waitUntil { sleep 1; time - LL_dies > 36 };
[_pfh] call CBA_fnc_removePerFrameHandler;
{
	["snap %1, %2 | %3 m short when locked %4 s after the death, leader named after %5 s | got %6 m away, largest step %7 m after %8 s",
		_x get "kind", _x get "how", (_x get "short") toFixed 1, ((_x get "locked") - LL_dies) toFixed 1, (_x get "named") toFixed 1, (_x get "far") toFixed 1,
		(_x get "step") toFixed 2, (_x get "stepAt") toFixed 1] call CM_say;
} forEach _lanes;
[LL_all] call BCT_cleanup;
bcombat_allow_smoke_grenades = _saved select 0;
bcombat_degradation_distance = _saved select 1;
["snap"] call CM_reply;
