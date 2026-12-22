// Does a soldier jump back onto an old path once a hop to cover under an engine ATTACK gives MOVE back? The scene is G9 of
// test_c3_hop_guards, twelve times over. "side" in the case puts the cover off to the side, so that he turns on the way.
bcombat_allowed_sides = [west];
private _all = [];
private _lanes = [];
for "_i" from 0 to 11 do {
	private _base = [1500 + (_i mod 4) * 1500, 1500 + floor (_i / 4) * 1500, 0];
	private _g = createGroup [west, true];
	private _l = _g createUnit ["B_Soldier_F", _base, [], 0, "NONE"];
	private _u = _g createUnit ["B_Soldier_F", _base vectorAdd [0, 4, 0], [], 0, "NONE"];
	{ _x allowDamage false; _x allowFleeing 0; _x setDir 90; _all pushBack _x } forEach [_l, _u];
	_g setBehaviour "COMBAT";
	_g setCombatMode "RED";
	_g enableAttack true;
	_l disableAI "PATH";
	_lanes pushBack createHashMapFromArray [["g", _g], ["u", _u], ["base", _base], ["state", 0], ["max", 0], ["at", []], ["way", [[8, 0, 0], [6, [-5, 5] select (_i mod 2), 0]] select ("side" in _case)]];
};
sleep 3;
{
	private _e = [east, (_x get "base") vectorAdd [75, 4, 0]] call BCT_spawnUnit;
	_all pushBack _e;
	_e allowDamage false;
	removeAllMagazines _e;
	_e disableAI "ALL";
	(_x get "g") reveal [_e, 4];
	(_x get "u") commandTarget _e;
	_x set ["e", _e];
} forEach _lanes;
{
	[{
		params ["_l", "_handle"];
		private _u = _l get "u";
		if (isNull _u) exitWith { [_handle] call CBA_fnc_removePerFrameHandler };
		private _p = getPosASL _u;
		if (_l get "state" == 0) exitWith {
			if ([_u] call bcombat_fnc_in_engine_attack && { vectorMagnitude velocity _u < 1.2 }) then {
				_l set ["state", 1];
				_l set ["t0", time];
				_l set ["was", _p];
				_u setVariable ["bcombat_owner_log", []];
				_u setVariable ["bcombat_move_to_cover_checktime", time + 60];
				private _dest = (getPosATL _u) vectorAdd (_l get "way");
				[_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_dest, objNull, 2, createHashMap], objNull, "incoming fire"]] call bcombat_fnc_task_set;
			};
		};
		if ([_u] call bcombat_fnc_hop_active) then { _l set ["hopped", time - (_l get "t0")] };
		private _s = _p distance2D (_l get "was");
		if (_s > (_l get "max")) then { _l set ["max", _s]; _l set ["at", [(time - (_l get "t0")) toFixed 2, animationState _u, currentCommand _u, (_u getVariable ["bcombat_task", []]) param [1, ""]]] };
		_l set ["was", _p];
	}, 0, _x] call CBA_fnc_addPerFrameHandler;
} forEach _lanes;
sleep _window;
{
	private _u = _x get "u";
	[["max", (_x get "max") toFixed 2], ["hopEnd", (_x getOrDefault ["hopped", -1]) toFixed 2], ["at", str (_x get "at")], ["cmd", currentCommand _u], ["fps", round diag_fps]] call MX_row;
} forEach _lanes;
[_all] call BCT_cleanup;
true
