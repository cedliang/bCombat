// A fixed sound or supplied personal sight, then a real search and cover task.
// Native attacks are off in these movement controls. The second cover is either a replacement
// from STOP (chain) or a new capture after a real hand-back (again).
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _scenarios = [
	["investigation", 39, 9, false, false],
	["pursuit", 39, 9, true, false],
	["scout_member", 39, 9, false, true],
	["pursuit_member", 39, 9, true, true],
	["concealment", 43, 6, false, true]
];
private _lanes = ["free","direct","resume","during","late","same","distinct","again","chain"];
private _planned = {
	params ["_u","_point"];
	private _dest = expectedDestination _u;
	currentCommand _u == "MOVE" && { _dest param [1,""] == "LEADER PLANNED" }
		&& { (_dest select 0) distance2D _point < 0.1 }
};
private _release = {
	params ["_u"];
	if (!([_u] call bcombat_fnc_cover_owns_stop) || { [_u] call bcombat_fnc_has_task }) exitWith {};
	[_u, time - 2, time - 1] call bcombat_fnc_cover_hold_begin;
	[_u] call bcombat_fnc_task_rejoin;
};
private _walk = {
	params ["_u", "_offset"];
	[_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover,
		[[(getPosATL _u) vectorAdd [_offset,0,0], objNull, 2]]] call bcombat_fnc_task_set;
};
private _turn = {
	params ["_u","_west"];
	private _wp = (group _u) addWaypoint [_west, 0];
	_wp setWaypointType "MOVE";
	_wp setWaypointCompletionRadius 8;
	(group _u) setCurrentWaypoint _wp;
};
{
	_x params ["_name","_window","_trials","_chase","_member"];
	if !([_name] call BCB_runScenario) then { continue };
	call compile preprocessFileLineNumbers "tests\evidence_helpers.sqf";
	call BCB_beginIsolationCheck;
	if (_name == "concealment") then {
		[_name,_window,_trials] call compile preprocessFileLineNumbers "bench\search_mask.sqf";
		[_name] call BCB_endIsolationCheck;
		call BCT_endEvidence;
		continue;
	};
	private _cases = [];
	for "_i" from 0 to (_trials - 1) do {
		private _base = [920 + 3000 * (_i mod 3), 940 + 3000 * floor (_i / 3), 0];
		private _pair = [_base,90] call BCT_screened;
		_pair params ["_u","_e"];
		{ [_x,_i] call BCB_watchTrialUnit; _x allowDamage false; } forEach [_u,_e];
		_u allowFleeing 0;
		(group _u) enableAttack false;
		if (_member) then {
			private _ldr = (group _u) createUnit ["B_Soldier_F", _base vectorAdd [-6,-5,0], [], 0, "NONE"];
			_ldr disableAI "FIREWEAPON";
			_ldr disableAI "FSM";
			_ldr disableAI "AUTOTARGET";
			(group _u) selectLeader _ldr;
			[_ldr,_i] call BCB_watchTrialUnit;
			_pair pushBack _ldr;
		};
		if (_chase) then { _u reveal [_e,4]; _u doTarget _e; };
		private _lane = _lanes select _i;
		private _north = _base vectorAdd [65,130,0];
		private _private = [_north, _base vectorAdd [135,0,0]] select (_lane == "distinct");
		_cases pushBack [_pair,_lane,_north,_private,_base vectorAdd [-300,0,0]];
	};
	sleep 1;
	private _start = time;
	{
		_x params ["_pair","_lane","_north","_private"];
		_pair params ["_u","_e"];
		if (_chase) then {
			isNil {
				_u setVariable ["bcombat_last_sight",[_e,group _u,time,ATLToASL _north,1,false]];
				[_u,_north,_e,[_u] call bcombat_fnc_order_snapshot,time] call bcombat_fnc_move_team;
			};
		} else {
			private _ldr = leader _u;
			if (_member) then { _ldr disableAI "PATH"; };
			[_ldr,_north,0,_e] call bcombat_fnc_investigate;
			if (_member) then { _ldr enableAI "PATH"; };
		};
		_x pushBack ((_u getVariable ["bcombat_debug_last_move",[]]) param [0,""] == (["investigate","chase"] select _chase));
	} forEach _cases;
	sleep 1;
	{
		_x params ["_pair","_lane","_north","_private"];
		private _u = _pair select 0;
		_x pushBack ([_u,_north] call _planned);
		if (_lane in ["same","distinct"]) then { _u doMove _private; };
	} forEach _cases;
	sleep 1;
	{
		_x params ["_pair","_lane","","_private"];
		private _u = _pair select 0;
		_x pushBack ([_u,_private] call _planned);
		if !(_lane in ["free","direct"]) then { [_u,6] call _walk; };
	} forEach _cases;
	sleep 8;
	{
		_x params ["_pair","_lane","","_private"];
		private _u = _pair select 0;
		private _hold = [_u] call bcombat_fnc_cover_hold;
		_x pushBack (currentCommand _u == "STOP" && { (_hold param [2,[]]) isNotEqualTo [] && { (_hold select 2) distance2D _private < 0.1 } });
		if (_lane == "chain") then { [_u,6] call _walk; };
		if (_lane == "again") then { [_u] call _release; };
	} forEach _cases;
	sleep 1;
	{
		_x params ["_pair","_lane"];
		if (_lane == "again") then { [_pair select 0,6] call _walk; };
	} forEach _cases;
	sleep 9;
	{
		_x params ["_pair","_lane","","_private","_west"];
		[_pair select 0] call bcombat_fnc_scout_expire;
		private _u = _pair select 0;
		private _hold = [_u] call bcombat_fnc_cover_hold;
		_x pushBack (currentCommand _u == "STOP" && { (_hold param [2,[]]) isNotEqualTo [] && { (_hold select 2) distance2D _private < 0.1 } });
		if !(_lane in ["free","resume","late"]) then { [_u,_west] call _turn; };
	} forEach _cases;
	sleep 1;
	{
		_x params ["_pair","_lane"];
		if !(_lane in ["free","direct"]) then { [_pair select 0] call _release; };
	} forEach _cases;
	sleep ([0.1,3] select _member);
	{
		_x params ["_pair","_lane","","_private","_west"];
		private _u = _pair select 0;
		if (_lane == "late") then { [_u,_west] call _turn; };
		_x pushBack (getPosATL _u);
	} forEach _cases;
	private _next = time + 1;
	while { time - _start < _window } do {
		if (time >= _next) then {
			call (BCT_evidenceSaved select 0);
			_next = time + 3;
		};
		{ ((_x select 0) select { _x isKindOf "CAManBase" }) call BCB_sampleTrialTargets; } forEach _cases;
		sleep 0.25;
	};
	{
		_x params ["_pair","_lane","_north","_private","_west","_sent","_initial","_ready","_first","_held","_at"];
		private _u = _pair select 0;
		private _log = (_u getVariable ["bcombat_owner_log",[]]) select { (_x select 1) == "cover" };
		private _last = _log select { (_x select 2) == "released" };
		private _search = [_u,"search"] call bcombat_fnc_owner_log_last;
		_last = if (_last isEqualTo []) then { [] } else { _last select -1 };
		private _prior = [_u,_private] call _planned;
		private _leader = [leader _u,_west] call _planned;
		private _route = _leader && { !_member || { leader _u != _u && { [_u] call bcombat_fnc_in_formation }
			&& { formationLeader _u == leader _u } && { formLeader _u == leader _u } } };
		private _gain = (_at distance2D _west) - (_u distance2D _west);
		private _kept = (_at distance2D _private) - (_u distance2D _private);
		diag_log text format ["[RETURN] %1 %2 %3 %4 %5 %6",_name,_lane,_log,currentCommand _u,expectedDestination _u,getPosATL _u];
		[_name,_forEachIndex,[["lane",_lane],["issued",parseNumber _sent],["initial",parseNumber _initial],
			["ready",parseNumber _ready],["firstHold",parseNumber _first],["held",parseNumber _held],
			["holds",{ (_x select 2) == "holding" } count _log],["replayed",parseNumber ((_last param [4,""]) == "doMove prior move")],
			["follow",parseNumber ((_last param [4,""]) in ["doFollow self","doFollow leader"])],
			["sweep",parseNumber ((_search param [4,""]) in ["doFollow self","doFollow leader"])],["attack",parseNumber ([_u] call bcombat_fnc_in_engine_attack)],["leaderRoute",parseNumber _leader],["route",parseNumber _route],
			["prior",parseNumber _prior],["routeGain",_gain toFixed 1],["pointGain",_kept toFixed 1],
			["turned",parseNumber (_route && _gain > 10)],["continued",parseNumber (_prior && _kept > 10)],
			["endStop",parseNumber (currentCommand _u == "STOP")]]] call BCB_emit;
		[_pair] call BCT_cleanup;
	} forEach _cases;
	[_name] call BCB_endIsolationCheck;
	call BCT_endEvidence;
} forEach _scenarios;
