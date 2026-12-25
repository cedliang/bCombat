// As snap.sqf, with forceSpeed 0.01 in every lane: what done to him in the frame the hop ends, just before MOVE comes back,
// keeps Arma from putting him back on his old path?
params ["_base", "_n"];
call compile preprocessFileLineNumbers "probes\common.sqf";
if (isNil "BCT_spawnUnit") then { call compile preprocessFileLineNumbers "tests\helpers.sqf"; };
private _saved = [bcombat_allow_smoke_grenades, bcombat_degradation_distance];
bcombat_allow_smoke_grenades = false;
bcombat_degradation_distance = -1;
LL_fix = {
	params ["_u", "_kind"];
	switch (_kind) do {
		case "setPos": { _u setPosASL (getPosASL _u); };
		case "do not plan";
		case "do not plan, no cap";
		case "do not plan, lifted": { _u setDestination [getPosATL _u, "DoNotPlan", true]; };
		case "leader planned": { _u setDestination [getPosATL _u, "LEADER PLANNED", true]; };
		case "formation planned": { _u setDestination [getPosATL _u, "FORMATION PLANNED", true]; };
	};
};
LL_restore = bcombat_fnc_restore_ai_state;
bcombat_fnc_restore_ai_state = {
	params ["_u", "_key"];
	private _kind = if (_key == "bcombat_hop_ai_state") then { _u getVariable ["LL_kind", ""] } else { "" };
	if (_kind == "" || { isNil { _u getVariable _key } }) exitWith { _this call LL_restore };
	if (_kind == "late") exitWith {
		_u forceSpeed 0.01;
		[{ _this call LL_restore; (_this select 0) forceSpeed 0.01; }, _this, 1] call CBA_fnc_waitAndExecute;
	};
	[_u, _kind] call LL_fix;
	_this call LL_restore;
	if (_kind != "do not plan, no cap") then { _u forceSpeed 0.01; };
};
// "do not plan, no cap" goes without the speed cap, "do not plan, lifted" loses it after 8 s.
if (isNil "LL_kinds") then { LL_kinds = ["none", "setPos", "do not plan", "leader planned", "formation planned", "late"]; };
private _all = [];
private _lanes = [];
{
	private _kind = _x;
	private _k = _forEachIndex;
	{
		_x params ["_how", "_way"];
		private _d = _forEachIndex;
		for "_r" from 0 to 5 do {
			private _start = _base vectorAdd [280 * (_r + 6 * _d) - 1600, 450 * _k - 1200, 0];
			private _u = [west, _start] call BCT_spawnUnit;
			_u setPosATL _start;
			private _g = group _u;
			private _l = _g createUnit ["B_Soldier_F", _start vectorAdd [0, 90, 0], [], 0, "CAN_COLLIDE"];
			private _m = _g createUnit ["B_Soldier_F", _start vectorAdd [54, 0, 0], [], 0, "CAN_COLLIDE"];
			_all pushBack createVehicle ["Land_CncWall4_F", _start vectorAdd [0, 87, 0], [], 0, "CAN_COLLIDE"];
			_u setVariable ["LL_kind", _kind];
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
	} forEach [["still9", 9], ["run", 10]];
} forEach LL_kinds;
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
			_lane set ["from", getPosATL _u];
			_lane set ["ok", [_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_lane get "goal", objNull, 2, _meta], _s, "incoming fire"]] call bcombat_fnc_task_set];
			continue;
		};
		if (_lane get "locked" < 0) then {
			if (time - (_lane get "asked") > 0.5 && { !([_u] call bcombat_fnc_cover_moving) }) then {
				if ((_lane get "kind") != "do not plan, no cap") then { _u forceSpeed 0.01; };
				_lane set ["locked", time];
				_lane set ["at", getPosATL _u];
				_lane set ["last", getPosATL _u];
				_lane set ["short", _u distance2D (_lane get "goal")];
			};
			continue;
		};
		if (_lane get "named" < 0 && { alive leader (_lane get "g") }) then { _lane set ["named", time - LL_dies]; };
		if (time - (_lane get "locked") > 20 || { _lane get "named" >= 0 }) then { continue };
		private _held = time - (_lane get "locked");
		if ((_lane get "kind") == "do not plan, lifted" && { _held > 8 } && { getForcedSpeed _u != -1 }) then { _u forceSpeed -1; };
		{
			if (_held > _x && { !(_x in (_lane getOrDefault ["seen", [], true])) }) then {
				(_lane get "seen") pushBack _x;
				(_lane getOrDefault ["plans", [], true]) pushBack [_x, currentCommand _u, (expectedDestination _u) select 1, (_u distance2D (_lane get "at")) toFixed 1];
			};
		} forEach [1, 5, 7.5, 10, 19];
		private _step = _u distance2D (_lane get "last");
		_lane set ["last", getPosATL _u];
		if (_step > 3) then {
			["jump %1, %2 | %3 m in one frame, now %4 m from where he was asked, %5 | plan %6", _lane get "kind", _lane get "how", _step toFixed 1,
				(_u distance2D (_lane get "from")) toFixed 1, animationState _u, expectedDestination _u] call CM_say;
		};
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
	["fix %1, %2 | %3 m short when locked %4 s after the death, leader named after %5 s | got %6 m away, largest step %7 m after %8 s | %9",
		_x get "kind", _x get "how", (_x get "short") toFixed 1, ((_x get "locked") - LL_dies) toFixed 1, (_x get "named") toFixed 1, (_x get "far") toFixed 1,
		(_x get "step") toFixed 2, (_x get "stepAt") toFixed 1, _x get "plans"] call CM_say;
} forEach _lanes;
[LL_all] call BCT_cleanup;
bcombat_allow_smoke_grenades = _saved select 0;
bcombat_degradation_distance = _saved select 1;
bcombat_fnc_restore_ai_state = LL_restore;
["snap_fix"] call CM_reply;
