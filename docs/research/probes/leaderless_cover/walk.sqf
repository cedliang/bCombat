// The way to cover around a leader's death, bCombat on. A follower gets the cover task as reactive cover submits it.
//   near   leader dead for 1 s, 9 m in the open: one straight hop
//   route  the same, 14 m: a hop along a route
//   run    the same, 10 m to his side while he is running after his formation
//   nohop  the same as near with direct hops switched off
//   mid    direct hops off, 14 m: a doMove under a living leader, who dies 1.5 s later
//   native as near, but his squad is outside bCombat's allowed groups: what Arma does with him by itself
//   led    as route, but the leader lives. He walks on 100 m after 10 s
// The mate who will lead stands 40 m past the cover. Logged: how each walk ended, whether he stood at the spot until the
// promotion, the way he made towards the dead man, how long the STOP took after the promotion and when he left the spot.
params ["_base", "_n"];
call compile preprocessFileLineNumbers "probes\common.sqf";
if (isNil "BCT_spawnUnit") then { call compile preprocessFileLineNumbers "tests\helpers.sqf"; };
private _saved = [bcombat_allow_smoke_grenades, bcombat_degradation_distance];
bcombat_allow_smoke_grenades = false;
bcombat_degradation_distance = -1;
// Hops off for one soldier only.
LL_eligible = bcombat_fnc_hop_eligibility;
bcombat_fnc_hop_eligibility = {
	if ((_this select 0) getVariable ["LL_nohop", false]) exitWith { ["disabled"] };
	_this call LL_eligible
};
private _all = [];
private _lanes = [];
{
	private _kind = _x;
	private _k = _forEachIndex;
	for "_r" from 0 to 5 do {
		private _start = _base vectorAdd [450 * _r - 1500, 500 * _k - 1200, 0];
		private _u = [west, _start] call BCT_spawnUnit;
		_u setPosATL _start;
		private _g = group _u;
		private _l = _g createUnit ["B_Soldier_F", _start vectorAdd [0, 90, 0], [], 0, "CAN_COLLIDE"];
		private _m = _g createUnit ["B_Soldier_F", _start vectorAdd [54, 0, 0], [], 0, "CAN_COLLIDE"];
		// Nobody sees the leader fall.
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
		_u setVariable ["LL_nohop", _kind in ["nohop", "mid"]];
		_lanes pushBack createHashMapFromArray [
			["u", _u], ["l", _l], ["m", _m], ["s", _s], ["g", _g], ["kind", _kind], ["way", [14, 9] select (_kind in ["near", "nohop", "native"])], ["asked", -1], ["dead", -1],
			["there", -1], ["held", -1], ["stood", 0], ["towards", 0], ["named", -1], ["stop", -1], ["left", -1], ["end", ""], ["speed", 0], ["seen", 0]
		];
	};
} forEach ["near", "route", "run", "nohop", "mid", "led", "native"];
private _allowed = bcombat_allowed_groups;
bcombat_allowed_groups = (_lanes select { (_x get "kind") != "native" }) apply { _x get "g" };
{ [[_x get "u"] call BCT_waitUnitInit, "walker initialized"] call BCT_assertTrue } forEach _lanes;
sleep 5;
private _dies = time;
isNil { { if !((_x get "kind") in ["mid", "led"]) then { (_x get "l") setDamage 1; _x set ["dead", time]; }; } forEach _lanes; };
sleep 0.2;
isNil { { if ((_x get "kind") == "run") then { (_x get "u") enableAI "PATH"; }; } forEach _lanes; };
LL_ask = {
	params ["_lane"];
	private _u = _lane get "u";
	private _s = _lane get "s";
	private _from = getPosATL _u;
	_from set [2, 0];
	private _goal = _from vectorAdd [_lane get "way", 0, 0];
	if ((_lane get "kind") == "run") then { _goal = _from vectorAdd [10, 2, 0]; };
	LL_all pushBack createVehicle ["Land_CncWall4_F", _goal vectorAdd [0, 1.45, 0], [], 0, "CAN_COLLIDE"];
	_u enableAI "PATH";
	_s setPosATL (_from vectorAdd [0, 18, 0]);
	(_lane get "g") reveal [_s, 4];
	private _meta = createHashMapFromArray [["threatASL", (getPosASL _s) vectorAdd [0, 0, 1.4]]];
	_lane set ["goal", _goal];
	_lane set ["asked", time];
	_lane set ["speed", vectorMagnitude velocity _u];
	_lane set ["range", _u distance2D (_lane get "l")];
	_lane set ["ok", [_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_goal, objNull, 2, _meta], _s, "incoming fire"]] call bcombat_fnc_task_set];
};
LL_tick = {
	{
		private _lane = _x;
		private _u = _lane get "u";
		private _l = _lane get "l";
		private _g = _lane get "g";
		private _kind = _lane get "kind";
		if (_lane get "asked" < 0) then {
			private _late = time - LL_dies;
			if (_late > 1 && { _kind != "run" || { vectorMagnitude velocity _u > 2.5 } || { _late > 6 } }) then { [_lane] call LL_ask; };
			continue;
		};
		private _now = time - (_lane get "asked");
		if (_kind == "mid" && { _now > 1.5 } && { alive _l }) then { _l setDamage 1; _lane set ["dead", time]; };
		if (_kind == "led" && { _now > 10 } && { _l checkAIFeature "PATH" isEqualTo false }) then {
			_l enableAI "PATH";
			(_g addWaypoint [(getPosATL _l) vectorAdd [0, 200, 0], 0]) setWaypointType "MOVE";
		};
		private _goal = _lane get "goal";
		private _near = _u distance2D _goal < 2.5;
		if (_lane get "there" < 0 && { _near }) then { _lane set ["there", _now]; };
		if (_lane get "end" == "" && { !([_u] call bcombat_fnc_cover_moving) } && { _now > 0.3 }) then {
			// The last word of the walk itself, before the end of a hold.
			private _log = ((_u getVariable ["bcombat_owner_log", []]) select { (_x select 1) == "cover" && { (_x select 2) in ["holding", "abandoned", "arrived", "moving"] } });
			_lane set ["end", if (_log isEqualTo []) then { "no log" } else { private _e = _log select -1; format ["%1 %2 %3", _e select 2, _e select 4, _e select 5] }];
			_lane set ["took", _now];
		};
		if (_lane get "end" != "" && { _lane get "held" < 0 }) then {
			_lane set ["held", 0];
			_lane set ["at", getPosATL _u];
			_lane set ["heldAt", time];
			_lane set ["near", _near];
		};
		private _led = alive leader _g;
		if (!_led) then { _lane set ["towards", (_lane get "towards") max ((_lane get "range") - (_u distance2D _l))]; };
		if (_lane get "dead" >= 0 && { _led } && { _lane get "named" < 0 }) then {
			_lane set ["named", time];
			_lane set ["away", if (_lane get "held" < 0) then { -1 } else { _u distance2D _goal }];
			_lane set ["cmd", currentCommand _u];
		};
		if (_lane get "named" >= 0 && { _lane get "stop" < 0 } && { currentCommand _u == "STOP" }) then { _lane set ["stop", time - (_lane get "named")]; };
		if (_lane get "near" isEqualTo true && { _lane get "left" < 0 } && { _u distance2D (_lane get "at") > 3 }) then { _lane set ["left", time]; };
	} forEach LL_lanes;
};
LL_all = _all;
LL_lanes = _lanes;
LL_dies = _dies;
private _pfh = [{ call LL_tick; }, 0] call CBA_fnc_addPerFrameHandler;
// To the end of any hold: 30 s to the promotion and up to 30 s of holding.
waitUntil { sleep 1; time - _dies > 100 };
[_pfh] call CBA_fnc_removePerFrameHandler;
{
	private _named = _x get "named";
	private _left = _x get "left";
	["walk %1 | speed %2, accepted %3, at the spot %4 s, over after %5 s: %6 | towards the dead man %7 m | led again after %8 s, then %9 m from the spot, STOP after %10 s | left the spot %11 s after arriving, %12 s after the promotion",
		_x get "kind", (_x get "speed") toFixed 1, _x getOrDefault ["ok", false], (_x get "there") toFixed 1, (_x getOrDefault ["took", -1]) toFixed 1, _x get "end",
		(_x get "towards") toFixed 1, ([-1, _named - (_x get "dead")] select (_named >= 0)) toFixed 1, (_x getOrDefault ["away", -1]) toFixed 1, (_x get "stop") toFixed 2,
		([-1, _left - (_x getOrDefault ["heldAt", 0])] select (_left >= 0)) toFixed 1, ([-1, _left - _named] select (_left >= 0 && { _named >= 0 })) toFixed 1] call CM_say;
	["log %1 | %2", _x get "kind", ((_x get "u") getVariable ["bcombat_owner_log", []]) apply { format ["%1 %2 %3 %4", ((_x select 0) - LL_dies) toFixed 1, _x select 2, _x select 4, _x select 5] } joinString "; "] call CM_say;
} forEach _lanes;
[LL_all] call BCT_cleanup;
bcombat_fnc_hop_eligibility = LL_eligible;
bcombat_allowed_groups = _allowed;
bcombat_allow_smoke_grenades = _saved select 0;
bcombat_degradation_distance = _saved select 1;
["walk"] call CM_reply;
