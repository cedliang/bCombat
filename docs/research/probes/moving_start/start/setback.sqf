// Does Arma set a soldier back along his old way after a hop that ends under an engine ATTACK? Forty-nine copies a mission of
// the scene of test_c3_hop_guards, one man a lane, with a trace of every step. In every second lane setDestination with
// DoNotPlan is given where MOVE comes back (arm 1). Read with setback.py: a step of more than 1.15 m in one frame counts.
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_smoke_grenades = false;
bcombat_allow_direct_hop = true;
bcombat_allowed_sides = [west];
if (isNil "G9_cols") then { G9_cols = 7; };
G9_restore = bcombat_fnc_restore_ai_state;
bcombat_fnc_restore_ai_state = {
	params ["_unit", "_key"];
	if (_key == "bcombat_hop_ai_state" && { (_unit getVariable ["G9_arm", 0]) == 1 } && { !isNil { _unit getVariable _key } } && { [_unit] call bcombat_fnc_in_engine_attack }) then {
		_unit setDestination [getPosATL _unit, "DoNotPlan", false];
	};
	_this call G9_restore
};
private _lanes = [];
for "_i" from 0 to (G9_cols * G9_cols - 1) do {
	private _b = [600 + 1000 * (_i mod G9_cols), 600 + 1000 * floor (_i / G9_cols), 0];
	private _g = createGroup [west, true];
	private _l = _g createUnit ["B_Soldier_F", _b, [], 0, "NONE"];
	private _s = _g createUnit ["B_Soldier_F", _b vectorAdd [0, 4, 0], [], 0, "NONE"];
	{ _x allowDamage false; _x allowFleeing 0; _x setDir 90; } forEach [_l, _s];
	_g setBehaviour "COMBAT"; _g setCombatMode "RED"; _g enableAttack true;
	_l disableAI "PATH"; _s setVariable ["G9_arm", (_i + MS_mission) mod 2];
	_lanes pushBack createHashMapFromArray [["i", _i], ["b", _b], ["g", _g], ["u", _s], ["phase", 0], ["trace", []], ["max", 0], ["prev", [0,0,0]], ["at", -1], ["jumps", []]];
};
{ [[_x get "u"] call BCT_waitUnitInit, "init"] call BCT_assertTrue; } forEach _lanes;
sleep 2;
{
	private _e = [east, (_x get "b") vectorAdd [75, 4, 0]] call BCT_spawnUnit;
	_e allowDamage false; _e allowFleeing 0; removeAllMagazines _e; _e disableAI "ALL";
	(_x get "g") reveal [_e, 4];
	(_x get "u") commandTarget _e;
	_x set ["e", _e]; _x set ["prev", getPosASL (_x get "u")]; _x set ["born", time];
} forEach _lanes;
G9_lanes = _lanes;
private _eh = addMissionEventHandler ["EachFrame", {
	{
		private _r = _x; private _u = _r get "u"; private _phase = _r get "phase";
		private _p = getPosASL _u;
		private _step = _p distance2D (_r get "prev");
		_r set ["prev", _p];
		switch (_phase) do {
			case 0: {
				if ([_u] call bcombat_fnc_in_engine_attack && { vectorMagnitude velocity _u < 1.2 }) then {
					_r set ["phase", 1]; _r set ["at", time]; _r set ["p0", _p]; _r set ["cmd0", currentCommand _u];
					private _dest = (getPosATL _u) vectorAdd [8, 0, 0];
					_r set ["dest", _dest];
					_u setVariable ["bcombat_owner_log", []];
					_u setVariable ["bcombat_move_to_cover_checktime", time + 60];
					_r set ["ok", [_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_dest, objNull, 2, createHashMap], objNull, "incoming fire"]] call bcombat_fnc_task_set];
				} else { if (time - (_r get "born") > 25) then { _r set ["phase", 3]; }; };
			};
			case 1: {
				private _t = time - (_r get "at");
				private _hop = _u getVariable "bcombat_hop";
				if (_step > (_r get "max")) then { _r set ["max", _step]; };
				private _row = [_t toFixed 3, ((_p select 0) - (_r get "p0" select 0)) toFixed 2, ((_p select 1) - (_r get "p0" select 1)) toFixed 2, (vectorMagnitude velocity _u) toFixed 2, round getDir _u,
					animationState _u, currentCommand _u, parseNumber (_u checkAIFeature "MOVE"), if (isNil "_hop") then {"-"} else { if ((_hop get "braking") != "") then {"brake"} else {"hop"} },
					(expectedDestination _u) param [1, ""], ((expectedDestination _u) param [0, [0,0,0]]) distance2D (_r get "dest"), [_u] call bcombat_fnc_task_get_name];
				private _tr = _r get "trace";
				if (_step > 0.001 || { _tr isEqualTo [] } || { (_tr select -1 select [5, 5]) isNotEqualTo (_row select [5, 5]) }) then { _tr pushBack _row; };
				if (_step > 1.15) then { (_r get "jumps") pushBack [_t toFixed 3, _step toFixed 2]; };
				if (_t > 14) then { _r set ["phase", 3]; };
			};
		};
	} forEach G9_lanes;
}];
waitUntil { sleep 0.5; (_lanes findIf { (_x get "phase") < 3 }) < 0 };
removeMissionEventHandler ["EachFrame", _eh];
{
	private _r = _x;
	["LANE %1 arm=%7 end=%8 away=%9 at=%2 max=%3 jumps=%4 cmd0=%5 log=%6", _r get "i", _r get "at", (_r get "max") toFixed 2, _r get "jumps", _r getOrDefault ["cmd0", "never"], ((_r get "u") getVariable ["bcombat_owner_log", []]) apply { format ["%1~%2~%3~%4", (_x select 0) toFixed 2, _x select 2, _x select 4, _x select 5] }, (_r get "u") getVariable "G9_arm", currentCommand (_r get "u"), ((_r get "u") distance2D (_r getOrDefault ["dest", [0,0,0]])) toFixed 1] call MS_log;
	if ((_r get "jumps") isNotEqualTo [] || { (_r get "i") < 2 }) then { { ["TR %1 %2", _r get "i", _x joinString ","] call MS_log; } forEach (_r get "trace"); };
} forEach _lanes;
true
