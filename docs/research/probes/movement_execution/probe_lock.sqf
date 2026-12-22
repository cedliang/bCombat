// A mission lock in the middle of a walk to cover: how far does he run on? "path" or "move" in the case name is the
// feature switched off. Arms: stock, steered, and steered with a last write that sends him to where he stands.
// "contact": an enemy turns hostile in the frame of the order. 3 s later the lock is lifted and a new doMove sends him the other way, which must work in every arm.
MX_begin = bcombat_fnc_steer_begin;
bcombat_fnc_steer_begin = { if ((_this select 0) getVariable ["MX_arm", 1] > 0) then { _this call MX_begin } };
MX_end = bcombat_fnc_steer_end;
bcombat_fnc_steer_end = {
	params ["_u"];
	private _was = [_u] call bcombat_fnc_steer_active;
	if (_was) then { _u setVariable ["MX_why", (_u getVariable ["MX_why", []]) + [_this param [1, ""]]] };
	_this call MX_end;
	if (_was && { (_u getVariable ["MX_arm", 1]) == 2 } && { !(_u checkAIFeature "PATH") || { !(_u checkAIFeature "MOVE") } }) then {
		_u setDestination [getPosATL _u, "DoNotPlan", false];
	};
};
// Lock him while he is steered.
bcombat_steer_first_wait = 0;
bcombat_steer_wait = 0;
private _feature = ["MOVE", "PATH"] select ("path" in _case);
private _all = [];
private _recs = [];
for "_i" from 0 to 23 do {
	private _start = [900 + (_i mod 6) * 900, 900 + floor (_i / 6) * 900, 0];
	private _u = [west, _start] call BCT_spawnUnit;
	_u setPosATL _start;
	_u setVariable ["MX_arm", (_i + _rotation) mod 3];
	_all pushBack _u;
	private _s = objNull;
	if ("contact" in _case) then {
		_s = [east, _start vectorAdd [0, 18, 0]] call BCT_spawnUnit;
		_s setPosATL (_start vectorAdd [0, 18, 0]);
		_s setCaptive true;
		{ _s disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FIREWEAPON"];
		_all pushBack _s;
		(group _u) setBehaviour "COMBAT";
	};
	_recs pushBack createHashMapFromArray [["u", _u], ["s", _s], ["start", _start], ["feature", _feature], ["cut", -1], ["cutAt", -1], ["peak", 0], ["speed", 0], ["stopped", -1]];
};
sleep 3;
isNil {
	{
		private _u = _x get "u";
		private _s = _x get "s";
		if (!isNull _s) then { _s setCaptive false; (group _u) reveal [_s, 4] };
		[_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[(_x get "start") vectorAdd [25, 0, 0], objNull, 2, createHashMap], _s, "hit"]] call bcombat_fnc_task_set;
		[{
			params ["_rec", "_handle"];
			private _u = _rec get "u";
			if (isNull _u || { "done" in _rec }) exitWith { [_handle] call CBA_fnc_removePerFrameHandler };
			private _dx = (getPosATL _u select 0) - ((_rec get "start") select 0);
			if ((_rec get "cut") < 0) exitWith {
				if (_dx < 3) exitWith {};
				_rec set ["cut", _dx];
				_rec set ["cutAt", time];
				_rec set ["speed", vectorMagnitude velocity _u];
				_u disableAI (_rec get "feature");
			};
			if (time >= (_rec getOrDefault ["next", 0])) then {
				_rec set ["next", time + 0.2];
				(_rec getOrDefault ["trace", [], true]) pushBack format ["%1:%2,%3 v%4 %5 %6 %7 f%8", (time - (_rec get "cutAt")) toFixed 1, _dx toFixed 1,
					((getPosATL _u select 1) - ((_rec get "start") select 1)) toFixed 1, (vectorMagnitude velocity _u) toFixed 1, animationState _u,
					(expectedDestination _u) select 1, ["-", "steer"] select ([_u] call bcombat_fnc_steer_active), getForcedSpeed _u];
			};
			if (time - (_rec get "cutAt") < 3) then { _rec set ["peak", (_rec get "peak") max _dx] };
			if ((_rec get "stopped") < 0 && { vectorMagnitude velocity _u < 0.1 }) then { _rec set ["stopped", time - (_rec get "cutAt")] };
			if (time - (_rec get "cutAt") >= 3) then {
				_rec set ["done", true];
				_u enableAI (_rec get "feature");
				_u doMove ((_rec get "start") vectorAdd [-40, 0, 0]);
				_rec set ["x", _dx];
			};
		}, 0, _x] call CBA_fnc_addPerFrameHandler;
	} forEach _recs;
};
[{ (_recs findIf { !("done" in _x) }) < 0 }, 20, 0.2] call BCT_waitUntil;
sleep 7;
{
	private _u = _x get "u";
	private _r = { (round (_this * 100)) / 100 };
	if ((_x get "peak") - (_x get "cut") > 2.2) then {
		diag_log text format ["[LONG] %1 %2 ends=%3", _u getVariable "MX_arm", (_x get "peak") - (_x get "cut"), _u getVariable ["MX_why", []]];
		{ diag_log text ("[LONG]   " + _x) } forEach (_x get "trace");
	};
	[["arm", ["stock", "steer", "stay"] select (_u getVariable "MX_arm")], ["cut", (_x get "cut") call _r], ["speed", (_x get "speed") call _r],
		["over", ((_x get "peak") - (_x get "cut")) call _r], ["stopped", (_x get "stopped") call _r],
		["back", ((_x getOrDefault ["x", 0]) - ((getPosATL _u select 0) - ((_x get "start") select 0))) call _r], ["cmd", currentCommand _u]] call MX_row;
} forEach _recs;
[_all] call BCT_cleanup;
bcombat_fnc_steer_begin = MX_begin;
bcombat_fnc_steer_end = MX_end;
true
