// Actual initiative choice and cover execution. Hold the detour behind
// a second wall constant. Compare two stopped members with two who rejoin.
// No incoming round here. Sample physical shelter separately from STOP.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
(call compile preprocessFileLineNumbers "tests\initiative_helpers.sqf") params ["_make","_quiet","_try"];
private _capacity = bcombat_owner_log_size;
bcombat_owner_log_size = 40;
private _scenarios = [
	["returning", 38, 9, true],
	["waiting", 38, 9, false]
];
private _lanes = ["single","again","edit","same","near","edge","outside","late","delayed"];
private _planned = {
	params ["_u","_point"];
	currentCommand _u == "MOVE" && { (expectedDestination _u) select 1 == "LEADER PLANNED" }
		&& { ((expectedDestination _u) select 0) distance2D _point < 0.1 }
};
private _walk = {
	params ["_u","_target","_pos"];
	private _s = createHashMapFromArray [["unit",_u],["priority",bcombat_task_prio_cover],
		["enemy",_target],["trigger","incoming fire"]];
	([_s,[_pos,objNull,2]] call bcombat_fnc_cover_dispatch) == "move"
};
private _release = {
	params ["_u"];
	if (!([_u] call bcombat_fnc_cover_owns_stop) || { [_u] call bcombat_fnc_has_task }) exitWith {};
	[_u,time - 2,time - 1] call bcombat_fnc_cover_hold_begin;
	[_u] call bcombat_fnc_task_rejoin;
};
{
	_x params ["_name","_window","_trials","_rejoin"];
	if !([_name] call BCB_runScenario) then { continue };
	call compile preprocessFileLineNumbers "tests\evidence_helpers.sqf";
	call BCB_beginIsolationCheck;
	private _cases = [];
	for "_i" from 0 to (_trials - 1) do {
		private _base = [900 + 3000 * (_i mod 3),900 + 3000 * floor (_i / 3),0];
		private _pair = [_base,[["Land_Stone_8m_F",[13,3,0]],["Land_Stone_8m_F",[10,35,0]],
			["Land_HBarrier_3_F",[7.8,-1,-0.23]],["Land_Stone_8m_F",[-8,3,0]]],
			[10.14,1.74,0],[0,120,0]] call _make;
		_pair params ["_u","_target","_walls"];
		_u disableAI "FSM";
		(group _u) enableAttack false;
		_u setPosATL (_base vectorAdd [10.14,1.74,0]);
		_u setUnitPosWeak "Middle";
		_u setVariable ["bcombat_stance","Middle"];
		private _mates = [];
		{
			private _mate = (group _u) createUnit ["B_Soldier_F",_base vectorAdd _x,[],0,"NONE"];
			{ _mate disableAI _x; } forEach ["FIREWEAPON","AUTOTARGET","FSM"];
			_mates pushBack _mate;
		} forEach [[-6,-6,0],[8,-4,0],[29,-8,0],[-25,-6,0],[14,1,0]];
		(group _u) selectLeader _u;
		{ [_x,_i] call BCB_watchTrialUnit; } forEach ([_u,_target] + _mates);
		_cases pushBack [_u,_target,_walls,_mates,_base,_lanes select _i,createHashMap];
	};
	sleep 2;
	private _start = time;
	{
		_x params ["_u","_target","","","","_lane","_r"];
		_u setVariable ["BCB_peekEvents",[]];
		(group _u) addEventHandler ["CommandChanged",{
			params ["_group","_event"];
			private _u = leader _group;
			private _events = _u getVariable "BCB_peekEvents";
			if (!isNil "_events") then {
				_events pushBack [_event,diag_frameNo,currentCommand _u,(expectedDestination _u) select 1,count formationMembers _u];
			};
		}];
		[_u] call _quiet;
		_r set ["shift",parseNumber (([_u,_target,true] call _try) == "shift")];
		private _point = ((_u getVariable ["bcombat_task",[]]) param [3,[]]) param [0,[]];
		_r set ["peek",_point];
		_r set ["sample",0];
		_r set ["screen",0];
		_r set ["near",0];
		_r set ["prior",0];
		_r set ["claims",0];
		_r set ["held",0];
	} forEach _cases;

	private _events = [0.35,0.85,1.05,1.45,2.15,11,11.5,16,17,19];
	private _next = 0;
	while { time - _start < _window } do {
		private _now = time - _start;
		if (_events isNotEqualTo [] && { _now >= (_events select 0) }) then {
			private _event = _events deleteAt 0;
			{
				_x params ["_u","_target","","_mates","_base","_lane","_r"];
				private _peek = _r get "peek";
				private _goal = _base vectorAdd [-8,0,0];
				private _west = _base vectorAdd [-300,-16,0];
				isNil {
					switch (_event) do {
						case 0.35: {
							_r set ["planned",parseNumber (_peek isNotEqualTo [] && { [_u,_peek] call _planned })];
							doStop (_mates select 1);
							doStop (_mates select 4);
							(_mates select 2) doMove (_base vectorAdd [140,-5,0]);
							(_mates select 3) doMove (_base vectorAdd [-140,-5,0]);
						};
						case 0.85: {
							_r set ["stopped",{ currentCommand _x == "STOP" } count [_mates select 1,_mates select 4]];
							if (_rejoin) then { { (_mates select _x) doFollow _u; } forEach [1,4]; };
						};
						case 1.05: {
							_r set ["active",parseNumber (([_u] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_peek")];
							_r set ["followers",{ formLeader _x == _u } count [_mates select 1,_mates select 4]];
							private _index = ["same","near","edge","outside"] find _lane;
							if (_index >= 0 && { _peek isNotEqualTo [] }) then {
								private _p = _peek vectorAdd [[0,-1,-2,-2.1] select _index,0,0];
								_r set ["private",_p];
								private _events = _u getVariable "BCB_peekEvents";
								_events pushBack ["before",diag_frameNo,currentCommand _u,expectedDestination _u];
								private _mark = count _events;
								_u doMove _p;
								_r set ["sync",(count _events) - _mark];
								_r set ["clear",parseNumber ((_events select [_mark]) findIf { (_x select 2) == "" } >= 0)];
								_events pushBack ["after",diag_frameNo,currentCommand _u,expectedDestination _u];
							};
						};
						case 1.45: {
							private _p = _r getOrDefault ["private",_peek];
							_r set ["attached",{ formLeader _x == _u } count [_mates select 1,_mates select 4]];
							diag_log text format ["[PEEK-ISSUE] %1 %2 %3",_name,_lane,_u getVariable "BCB_peekEvents"];
							_u setVariable ["BCB_peekEvents",nil];
							_r set ["ready",parseNumber (_p isNotEqualTo [] && { [_u,_p] call _planned })];
							if (_lane == "delayed") then {
								[_u] call bcombat_fnc_task_yield_initiative;
							} else {
								_r set ["admit",parseNumber ([_u,_target,_goal] call _walk)];
							};
						};
						case 2.15: {
							if (_lane == "delayed") then { _r set ["admit",parseNumber ([_u,_target,_goal] call _walk)]; };
						};
						case 11: {
							_r set ["dist",_u distance2D _goal];
							_r set ["protected",parseNumber !([_u,_target] call BCB_isExposed)];
							_r set ["stop",parseNumber ([_u] call bcombat_fnc_cover_owns_stop)];
							if (_lane == "again") then { [_u] call _release; };
						};
						case 11.5: {
							if (_lane == "again") then {
								private _free = !([_u,"move"] call bcombat_fnc_owner_holds) && { !([_u] call bcombat_fnc_has_task) };
								_r set ["again",parseNumber (_free && { [_u,_target,_goal vectorAdd [0,-6,0]] call _walk })];
							};
						};
						case 16: {
							_r set ["shelterAtTurn",parseNumber !([_u,_target] call BCB_isExposed)];
							_r set ["distAtTurn",_u distance2D ([_goal,_goal vectorAdd [0,-6,0]] select (_lane == "again"))];
							private _wp = (group _u) addWaypoint [[_west,_base vectorAdd [0,-300,0]] select (_lane == "edit"),0];
							_wp setWaypointType "MOVE";
							_wp setWaypointCompletionRadius 8;
							(group _u) setCurrentWaypoint _wp;
							if (_lane == "late") then {
								_r set ["private",_base vectorAdd [150,0,0]];
								_u doMove (_r get "private");
							};
						};
						case 17: { [_u] call _release; };
						case 19: {
							if (_lane == "edit") then { [group _u,currentWaypoint group _u] setWaypointPosition [_west,0]; };
							_r set ["mark",getPosATL _u];
						};
					};
				};
			} forEach _cases;
		};
		if (_now >= _next) then {
			{
				_x params ["_u","_target","","_mates","_base","_lane","_r"];
				([_u,_target] + _mates) call BCB_sampleTrialTargets;
				private _leg = 1 + (_r getOrDefault ["again",0]);
				if ((_r get "claims") < _leg && { [_u,"move"] call bcombat_fnc_owner_holds }
					&& { !([_u] call bcombat_fnc_cover_owns_stop) }) then {
					_r set ["claims",(_r get "claims") + 1];
					private _prior = ([_u] call bcombat_fnc_cover_hold) param [2,[]];
					private _point = _r getOrDefault ["private",_r get "peek"];
					if (_prior isNotEqualTo [] && { _point isNotEqualTo [] && { _prior distance2D _point < 0.1 } }) then {
						_r set ["prior",(_r get "prior") + 1];
					};
				};
				// A short private Move can finish before the final sample.
				if (_now >= 17 && { "private" in _r }) then {
					private _p = _r get "private";
					if ([_u,_p] call _planned) then { _r set ["resumed",1]; };
					_r set ["closest",(_r getOrDefault ["closest",1e6]) min (_u distance2D _p)];
				};
				if (_now >= 9 && { _now < 11 }) then {
					_r set ["sample",(_r get "sample") + 1];
					if ([_u] call bcombat_fnc_cover_owns_stop) then { _r set ["held",(_r get "held") + 1]; };
					if (_u distance2D (_base vectorAdd [-8,0,0]) < 3) then { _r set ["near",(_r get "near") + 1]; };
					if !([_u,_target] call BCB_isExposed) then { _r set ["screen",(_r get "screen") + 1]; };
				};
			} forEach _cases;
			_next = _now + 0.15;
		};
		sleep 0.02;
	};
	{
		_x params ["_u","_target","_walls","_mates","_base","_lane","_r"];
		private _west = _base vectorAdd [-300,-16,0];
		private _point = _r getOrDefault ["private",_r get "peek"];
		private _log = [_u] call BCT_ownerEntries;
		private _at = _r get "mark";
		private _gain = (_at distance2D _west) - (_u distance2D _west);
		private _route = [_u,_west] call _planned;
		private _prior = _point isNotEqualTo [] && { [_u,_point] call _planned };
		private _pointGain = if (_point isEqualTo []) then { 0 } else { (_at distance2D _point) - (_u distance2D _point) };
		private _n = _r get "sample";
		[_n > 0,"screening samples"] call BCT_assertTrue;
		[count _log < bcombat_owner_log_size,"uncut owner log"] call BCT_assertTrue;
		diag_log text format ["[PEEK] %1 %2 %3 %4 %5",_name,_lane,currentCommand _u,expectedDestination _u,getPosATL _u];
		diag_log text format ["[PEEK-LOG] %1 %2 %3",_name,_lane,_log];
		private _metrics = ["shift","planned","active","stopped","followers","attached","ready","admit","claims","prior","protected","stop","sample"] apply { [_x,_r get _x] };
		_metrics append [["lane",_lane],["sync",_r getOrDefault ["sync","na"]],["clear",_r getOrDefault ["clear","na"]],
			["distAtTurn",(_r get "distAtTurn") toFixed 2],["shelterAtTurn",_r get "shelterAtTurn"],
			["resumed",if ("private" in _r) then { _r getOrDefault ["resumed",0] } else { "na" }],
			["closest",if ("closest" in _r) then { (_r get "closest") toFixed 2 } else { "na" }],
			["retired",{ _x select 2 == "retired" } count _log],["entries",count _log],["again",_r getOrDefault ["again","na"]],["dist",(_r get "dist") toFixed 2],
			["screen",((_r get "screen") / (_n max 1)) toFixed 3],["near",((_r get "near") / (_n max 1)) toFixed 3],
			["held",((_r get "held") / (_n max 1)) toFixed 3],["replays",{ _x select 4 == "doMove prior move" } count _log],
			["arrivals",{ _x select 2 in ["holding","arrived"] } count _log],["route",parseNumber _route],
			["gain",_gain toFixed 2],["turned",parseNumber (_route && _gain > 10)],["point",parseNumber _prior],
			["pointGain",_pointGain toFixed 2],["continued",parseNumber (_prior && _pointGain > 10)],
			["endStop",parseNumber (currentCommand _u == "STOP")],["endClaim",parseNumber ([_u,"move"] call bcombat_fnc_owner_holds)]];
		[_name,_forEachIndex,_metrics] call BCB_emit;
		[[_u,_target] + _mates + _walls] call BCT_cleanup;
	} forEach _cases;
	[_name] call BCB_endIsolationCheck;
	call BCT_endEvidence;
} forEach _scenarios;
bcombat_owner_log_size = _capacity;
