// The two callbacks timed by CBA and judged on time, through the mod's own scheduling functions.
//   retry    bcombat_fnc_cover_retry_schedule on soldiers for whom every other condition holds. "acted" is a call of
//            evasive_cover with "reconsider".
//   landing  bcombat_fnc_cover_hold_begin on a staged cover hold that has already changed position once. "due" is
//            time >= the episode's "next" when bcombat_fnc_position_landing arrives, which the review requires.
// Arms: no long frame, and one of 0.2 or 0.5 s in the middle of each cycle. Eight soldiers a cycle, started 0.2 s apart
// (retry) or 0.04 s apart (landing), so that one long frame meets them at different moments of their wait.
params ["_base", "_cycles"];
call compile preprocessFileLineNumbers "probes\common.sqf";
private _men = [];
for "_i" from 0 to 7 do {
	private _g = createGroup [west, true];
	private _u = _g createUnit ["B_Soldier_F", _base vectorAdd [12 * _i, 0, 0], [], 0, "NONE"];
	_u allowDamage false;
	_g setCombatMode "BLUE";
	_u disableAI "PATH";
	_men pushBack _u;
};
private _until = diag_tickTime + 15;
waitUntil { sleep 0.1; (_men findIf { !(_x getVariable ["bcombat_init_done", false]) }) < 0 || { diag_tickTime > _until } };
{ _x enableAI "PATH"; } forEach _men;
CM_men = _men;
CM_enemy = (createGroup [east, true]) createUnit ["O_Soldier_F", _base vectorAdd [0, 400, 0], [], 0, "NONE"];
CM_enemy disableAI "MOVE";
CM_enemy allowDamage false;
(group CM_enemy) setCombatMode "BLUE";

private _names = ["bcombat_fnc_in_engine_attack", "bcombat_fnc_get_target_knowledge", "bcombat_fnc_evasive_cover", "bcombat_fnc_cover_retry_check", "bcombat_fnc_position_landing"];
CM_saved = createHashMap;
{ CM_saved set [_x, missionNamespace getVariable _x]; } forEach _names;
bcombat_fnc_in_engine_attack = { (_this select 0) in CM_men || { _this call (CM_saved get "bcombat_fnc_in_engine_attack") } };
bcombat_fnc_get_target_knowledge = {
	if ((_this select 0) in CM_men) exitWith { [true, 1, 1, (getPosASL CM_enemy) vectorAdd [0, 0, 1.5]] };
	_this call (CM_saved get "bcombat_fnc_get_target_knowledge")
};
bcombat_fnc_evasive_cover = {
	params ["_u"];
	if (_u in CM_men) exitWith { if ((_this param [5, ""]) == "reconsider") then { CM_acted pushBack _u; }; };
	_this call (CM_saved get "bcombat_fnc_evasive_cover")
};
bcombat_fnc_cover_retry_check = {
	params ["_u", "_token"];
	CM_margins pushBack (1000 * (time - (_token select 0)));
	_this call (CM_saved get "bcombat_fnc_cover_retry_check")
};
bcombat_fnc_position_landing = {
	params ["_u", "_hold"];
	private _episode = [_u, "episode", createHashMap] call bcombat_fnc_cover_field;
	CM_margins pushBack (1000 * (time - (_episode getOrDefault ["next", 1e6])));
	CM_same pushBack (([_u] call bcombat_fnc_cover_hold) isEqualRef _hold);
};
private _f0 = diag_frameNo;
private _t0 = diag_tickTime;
{
	_x params ["_len", "_n"];
	// The retry.
	CM_acted = [];
	CM_margins = [];
	private _asked = 0;
	for "_c" from 1 to _n do {
		private _start = time;
		{
			waitUntil { time >= _start + 0.2 * _forEachIndex };
			sleep (random 0.02);
			isNil {
				_x setVariable ["bcombat_move_to_cover_checktime", time + 1];
				[_x, CM_enemy, "hit", (getPosATL _x) vectorAdd [20, 0, 0], true] call bcombat_fnc_cover_retry_schedule;
				if (!isNil { _x getVariable "bcombat_cover_retry" }) then { _asked = _asked + 1; };
			};
		} forEach _men;
		sleep 0.2;
		if (_len > 0) then { isNil { [_len] call CM_hitch; }; };
		sleep 2.4;
	};
	private _m = +CM_margins;
	_m sort true;
	["retry len=%1 asked=%2 called=%3 early=%4 acted=%5 margin ms min=%6 median=%7 max=%8", _len, _asked, count _m, { _x < 0 } count _m, count CM_acted,
		(_m param [0, -1e6]) toFixed 2, (_m param [floor (count _m / 2), -1e6]) toFixed 2, (_m param [count _m - 1, -1e6]) toFixed 2] call CM_say;
	// The landing. A squad on a MOVE waypoint, so that the staged hold gets an episode as after a real landing.
	{
		private _wp = (group _x) addWaypoint [(getPosATL _x) vectorAdd [0, -300, 0], 0];
		_wp setWaypointType "MOVE";
		(group _x) setCurrentWaypoint _wp;
	} forEach _men;
	CM_margins = [];
	CM_same = [];
	_asked = 0;
	for "_c" from 1 to (_n * 2) do {
		private _start = time;
		{
			waitUntil { time >= _start + 0.04 * _forEachIndex };
			sleep (random 0.02);
			isNil {
				private _at = getPosATL _x;
				[_x, _at, "incoming fire"] call bcombat_fnc_cover_begin;
				[_x, objNull, _at, ((group _x) call bcombat_fnc_group_get_waypoint) select 0, true] call bcombat_fnc_cover_claim_move;
				[_x, _at, "STOP"] call bcombat_fnc_owner_move_order;
				private _episode = [_x, "episode"] call bcombat_fnc_cover_field;
				if (!isNil "_episode") then {
					_episode set ["legs", 1];
					_asked = _asked + 1;
				};
				[_x, time + 20, time + 30, 20, CM_enemy] call bcombat_fnc_cover_hold_begin;
				[_x] call bcombat_fnc_cover_end_move;
			};
		} forEach _men;
		sleep 0.05;
		if (_len > 0) then { isNil { [_len] call CM_hitch; }; };
		sleep 1.1;
		{ [_x, "move"] call bcombat_fnc_owner_release; } forEach _men;
		sleep 0.05;
	};
	{ for "_i" from count waypoints group _x - 1 to 1 step -1 do { deleteWaypoint [group _x, _i]; }; doStop _x; _x doFollow _x; } forEach _men;
	sleep 1;
	_m = +CM_margins;
	_m sort true;
	["landing len=%1 asked=%2 called=%3 samehold=%4 early=%5 margin ms min=%6 median=%7 max=%8", _len, _asked, count _m, { _x } count CM_same, { _x < 0 } count _m,
		(_m param [0, -1e6]) toFixed 2, (_m param [floor (count _m / 2), -1e6]) toFixed 2, (_m param [count _m - 1, -1e6]) toFixed 2] call CM_say;
} forEach [[0, _cycles], [0.2, _cycles], [0.5, _cycles]];
["fps %1", ((diag_frameNo - _f0) / (diag_tickTime - _t0)) toFixed 1] call CM_say;
{ missionNamespace setVariable [_x, CM_saved get _x]; } forEach _names;
{ private _g = group _x; deleteVehicle _x; deleteGroup _g; } forEach (_men + [CM_enemy]);
["callbacks"] call CM_reply;
