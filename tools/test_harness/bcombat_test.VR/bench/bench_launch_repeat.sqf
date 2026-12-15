// First panel allows ordinary engagement and repeats measured passes through
// the real coalescer. Second panel isolates the next mission turn after a
// renewed detour with a common first refusal. No cooldown edits in either.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
call compile preprocessFileLineNumbers "tests\cover_launch_helpers.sqf";
call compile preprocessFileLineNumbers "tests\cover_waypoint_helpers.sqf";
call compile preprocessFileLineNumbers "bench\launch_observe.sqf";
private _saved = [bcombat_degradation_distance,bcombat_allow_halt_cover,bcombat_debug_enable];
bcombat_degradation_distance = -1;
bcombat_allow_halt_cover = false;
bcombat_debug_enable = true;
private _scenarios = [
	["repeat_engagement", 43, 9, false],
	["renewed_route", 60, 9, true],
	["renewed_isolated", 60, 3, true, true]
];
{
	_x params ["_name","_window","_trials","_route",["_isolated",false]];
	if !([_name] call BCB_runScenario) then { continue };
	call BCB_beginIsolationCheck;
	private _people = [];
	private _objects = [];
	private _rows = [];
	for "_i" from 0 to (_trials - 1) do {
		private _base = [920 + 3100 * (_i mod 3), 820 + 3100 * floor (_i / 3), 0];
		private _u = [west,_base] call BCT_spawnUnit;
		private _g = group _u;
		private _team = [_u];
		private _v = [east,_base vectorAdd [0,150,0]] call BCT_spawnUnit;
		[_v] call BCB_prepUnarmed;
		_v disableAI "ALL";
		_v setDir 180;
		private _role = ["stable","conflict","lift"] select (_i mod 3);
		if (_route) then {
			_role = if (_isolated) then { "isolated" } else { ["edit","split","pointSplit"] select floor (_i / 3) };
			_team pushBack (_g createUnit ["B_Soldier_F",_base vectorAdd [5,-5,0],[],0,"NONE"]);
			{ [_x] call BCB_prepPassive; _x setUnitPos "UP"; } forEach _team;
			_g setBehaviour "AWARE";
		} else {
			_u allowDamage false;
			_u allowFleeing 0;
			_u setSkill 0.9;
			_g setCombatMode "YELLOW";
			_g setBehaviour "COMBAT";
			_u addEventHandler ["FiredMan",{
				params ["_man","_weapon"];
				if (_weapon != primaryWeapon _man) exitWith {};
				private _state = _man getVariable "BCB_response";
				if (isNil "_state") exitWith {};
				_state set ["shots",1 + (_state getOrDefault ["shots",0])];
				_state set ["lastShot",time];
				_state set ["shotTask",(_man getVariable ["bcombat_task",[]]) param [0,scriptNull]];
				_state getOrDefault ["shot",time,true];
				if ("interrupted" in _state) then { _state getOrDefault ["nextShot",time,true]; };
			}];
		};
		{ [_x,_i] call BCB_watchTrialUnit; } forEach (_team + [_v]);
		_people append (_team + [_v]);
		_u setDir 0;
		private _goal = _base vectorAdd [0,340,0];
		private _turn = _base vectorAdd [-300,80,0];
		_u setVariable ["BCT_routePair",[[_u,_team,_goal,_base vectorAdd [-80,300,0]]]];
		_rows pushBack [_u,_v,_team,_goal,_turn,_role,createHashMap];
	};
	{ [[_x] call BCT_waitUnitInit,"response actor initialized"] call BCT_assertTrue; } forEach _people;
	{
		_x params ["_u","_v","","_goal"];
		_u reveal [_v,4];
		group _u addWaypoint [_goal,0];
	} forEach _rows;
	if (_route) then {
		[[{ _rows findIf { !([_x select 0,_x select 3] call BCT_routePlan) } < 0 },6] call BCT_waitUntil,"initial MOVE routes"] call BCT_assertTrue;
		{ _x params ["_u","","_team","_goal","","_role"]; [_u,_team,_goal,_role] call BCT_routeSetup; } forEach _rows;
	};
	sleep 3;
	call BCB_launchObserve;
	private _wall = {
		params ["_u"];
		private _spot = (getPosATL _u) vectorAdd [10,3,0];
		private _stone = createVehicle ["Land_Stone_8m_F",_spot,[],0,"CAN_COLLIDE"];
		_stone setDir 0;
		_stone setPosATL _spot;
		_objects pushBack _stone;
	};
	// A general suppression stance can remain long after travel ends.
	private _free = {
		params ["_man"];
		!([_man,"move"] call bcombat_fnc_owner_holds) && { !([_man] call bcombat_fnc_cover_moving) }
			&& { ([_man] call bcombat_fnc_task_get_name) != "bcombat_fnc_task_move_to_cover" }
			&& { (["bcombat_hop","bcombat_hop_ai_state","bcombat_task_ai_state"] findIf { !isNil { _man getVariable _x } }) < 0 }
			&& { ((group _man) getVariable ["bcombat_cover_blacklist",[]]) isEqualTo [] }
			&& { getForcedSpeed _man == -1 }
	};
	private _start = time;
	isNil {
		_start = time;
		{
			_x params ["_u","_v","_team","_goal","","_role","_st"];
			_st set ["origin",getPosATL _u];
			if (_route) then {
				[[_u,_goal] call BCT_routePlan,_role + " active before refusal"] call BCT_assertTrue;
				_u setVariable ["BCT_launchCase",["ordinary",_role,BCT_routeEdit]];
				private _s = [_u,objNull,false,"request",-1,bcombat_task_prio_cover] call bcombat_fnc_cover_situation;
				[[_s,[(getPosATL _u) vectorAdd [19,0,0],objNull,2,createHashMap]] call bcombat_fnc_cover_dispatch,"move","first request admitted"] call BCT_assertEqual;
				_st set ["delay",[-1,1.5,11.5] select (_forEachIndex mod 3)];
			} else {
				[_u] call _wall;
				_u setVariable ["bcombat_suppression_level",20];
				_u setVariable ["BCB_response",_st];
			};
		} forEach _rows;
	};
	private _last = _start;
	waitUntil {
		private _elapsed = time - _start;
		_people call BCB_sampleTrialTargets;
		{
			_x params ["_u","_v","_team","_goal","_turn","_role","_st"];
			private _inc = { _st set [_this,1 + (_st getOrDefault [_this,0])]; };
			if (_route) then {
				if (_elapsed >= 1 && { !("refused" in _st) }) then {
					_st set ["refused", ([_u,"abandoned"] call BCT_ownerEntries) isNotEqualTo [] && { isNil { _u getVariable "BCB_issues" } }];
					_st set ["clean",[_u] call _free];
				};
				if (_elapsed >= (_st get "delay") && { (_st get "delay") > 0 } && { !("offer" in _st) }) then {
					isNil {
						[_u] call _wall;
						_st set ["offer",time];
						_st set ["alone",count formationMembers _u == 1];
						_st set ["aligned",[_u,waypointPosition [group _u,currentWaypoint group _u]] call BCT_routePlan];
						_u setVariable ["bcombat_suppression_level",100];
						[_u,_v] call BCB_closePass;
						_st set ["admitted",parseNumber (([_u] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_move_to_cover"
							&& { ((_u getVariable ["bcombat_cover_decision",[]]) param [1,""]) == "cover" })];
					};
				};
				if (_elapsed >= 35 && { !("from" in _st) }) then {
					_st set ["from",getPosATL _u];
					_st set ["released",!([_u,"move"] call bcombat_fnc_owner_holds)];
					[group _u,currentWaypoint group _u] setWaypointPosition [_turn,0];
				};
			} else {
				if (_st getOrDefault ["locked",false] && { ([_u] call bcombat_fnc_task_get_name) != "bcombat_fnc_task_move_to_cover" }) then {
					_u enableAI "COVER";
					_st set ["locked",false];
					if (([_u,"abandoned"] call BCT_ownerLastEntry) param [0,-1] >= (_st get "lockAt")) then { "refusals" call _inc; };
				};
				// Two cues per window. Do not reset suppression, task identity or
				// the opener clock between volleys. Count only new admissions.
				private _cue = _st getOrDefault ["cues",0];
				if (_cue < 16 && { _elapsed >= 0.55 * _cue }) then {
					isNil {
						private _old = (_u getVariable ["bcombat_task",[]]) param [0,scriptNull];
						private _fire = ([_u] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_fire";
						private _active = _fire && { (_st getOrDefault ["shotTask",scriptNull]) isEqualTo _old }
							&& { time - (_st getOrDefault ["lastShot",-10]) <= 1 };
						private _previous = _u getVariable ["BCB_searches",0];
						for "_n" from 1 to 2 do {
							[_u,_v,getPosATL _v,2] call bcombat_fnc_bullet_incoming;
						};
						"cues" call _inc;
						if (((_u getVariable ["bcombat_bullet_last_window",[]]) param [0,-1]) == time) then { "openers" call _inc; };
						if ((_u getVariable ["BCB_searches",0]) > _previous) then {
							if (time - (_st getOrDefault ["search",-10]) <= 1) then { "early" call _inc; };
							_st set ["search",time];
						};
						if (([_u] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_move_to_cover"
							&& { ((_u getVariable "bcombat_task") select 0) isNotEqualTo _old }) then {
							"admitted" call _inc;
							if (_fire) then { "displaced" call _inc; };
							if (_active) then {
								"cutShot" call _inc;
								_st getOrDefault ["interrupted",time,true];
							};
							// A mission changes permission after admission. The lift
							// group has the same conflicts only through the first 2 s.
							if (_role == "conflict" || { _role == "lift" && { _elapsed < 2 } }) then {
								_u disableAI "COVER";
								_st set ["locked",true];
								_st set ["lockAt",time];
							};
						};
						_st set ["level",_u getVariable ["bcombat_suppression_level",0]];
					};
				};
				if (_elapsed >= 11 && { !("from" in _st) }) then {
					_st set ["from",getPosATL _u];
					_u setVariable ["BCB_response",nil];
					deleteVehicle _v;
				};
			};
			if (_elapsed < ([11,30] select _route)) then {
				private _issue = (_u getVariable ["BCB_issues",[]]) param [0,[]];
				if (_issue isNotEqualTo []) then {
					_issue params ["","","_origin","_dest"];
					private _gain = (_origin distance2D _dest) - (_u distance2D _dest);
					_st set ["gain",(_st getOrDefault ["gain",0]) max _gain];
					if (_gain >= 2) then { _st getOrDefault ["progress",time,true]; };
				};
				if ([_u,_v] call BCB_isExposed) then { _st deleteAt "since"; } else {
					private _since = _st getOrDefault ["since",time,true];
					_st set ["screen",(_st getOrDefault ["screen",0]) + (time - _last)];
					if (time - _since >= 1) then { _st getOrDefault ["safe",time,true]; };
				};
			};
		} forEach _rows;
		_last = time;
		sleep 0.075;
		_elapsed >= _window - 2
	};
	call BCB_launchRestore;
	{
		_x params ["_u","_v","_team","_goal","_turn","_role","_st"];
		private _issues = _u getVariable ["BCB_issues",[]];
		private _keep = !_route || { _role == "pointSplit" };
		private _expected = [_turn,_goal] select _keep;
		private _gain = ((_st get "from") distance2D _expected) - (_u distance2D _expected);
		private _plan = [_u,_expected] call BCT_routePlan;
		private _release = ([_u,"released"] call BCT_ownerEntries) select { (_x select 1) == "cover" };
		private _metrics = [
			["role",_role],["searches",_u getVariable ["BCB_searches",0]],["admitted",_st getOrDefault ["admitted",0]],
			["starts",count _issues],["gain",_st getOrDefault ["gain",0]],["progress",parseNumber ("progress" in _st)],
			["shelter",parseNumber ("safe" in _st)],["screen",_st getOrDefault ["screen",0]],
			["advance",_gain],["plan",parseNumber _plan],["obeyed",parseNumber (_plan && { _gain > 10 })],
			["replay",parseNumber (_release findIf { (_x select 4) == "doMove prior move" } >= 0)]
		];
		if (_route) then {
			_metrics append [["wait",_st get "delay"],["requestedAt",(_st getOrDefault ["offer",_start]) - _start],
				["shared",parseNumber ((_issues param [0,[]]) param [5,false])],["turnClean",parseNumber ([_u] call _free)],
				["stanceTag",parseNumber (!isNil { _u getVariable "bcombat_stance" })],["suppressed",parseNumber ([_u] call bcombat_fnc_suppression_is_active)],
				["oldPlan",parseNumber ([_u,_goal] call BCT_routePlan)],["firstTurn",parseNumber ([_u,(_u getVariable "BCT_routePair") select 0 select 3] call BCT_routePlan)],["partnerStop",parseNumber (currentCommand (_team select 1) == "STOP")]];
			{ _metrics pushBack [_x,if (_x in _st) then { parseNumber (_st get _x) } else { "na" }]; } forEach ["refused","clean","released","aligned","alone"];
		} else {
			private _responses = (["shot","progress","safe"] select { _x in _st }) apply { (_st get _x) - _start };
			_metrics pushBack ["useful", if (_responses isEqualTo []) then { "na" } else { selectMin _responses }];
			_metrics pushBack ["afterCut", if ("nextShot" in _st) then { (_st get "nextShot") - (_st get "interrupted") } else { "na" }];
			_metrics pushBack ["firstShot", if ("shot" in _st) then { (_st get "shot") - _start } else { "na" }];
			{ _metrics pushBack [_x,_st getOrDefault [_x,0]]; } forEach ["cues","openers","early","refusals","shots","displaced","cutShot","level"];
		};
		diag_log format ["[BCOMBAT_TEST] INFO %1 %2 state=%3 issues=%4 log=%5 plan=%6 roster=%7",_name,_forEachIndex,_st,_issues,[_u] call BCT_ownerEntries,expectedDestination _u,[_team] call BCT_routeRoster];
		[_name,_forEachIndex,_metrics] call BCB_emit;
		[_u] call bcombat_fnc_task_clear;
	} forEach _rows;
	[_name] call BCB_endIsolationCheck;
	[_people + _objects] call BCT_cleanup;
} forEach _scenarios;
bcombat_degradation_distance = _saved select 0;
bcombat_allow_halt_cover = _saved select 1;
bcombat_debug_enable = _saved select 2;
