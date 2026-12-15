// One real cover dispatch, then a fresh measured pass through bullet_incoming.
// Even trials have no request. Odd twins get the same edit or lock as the
// control plus the request. Keep the historical fixed dispatch and delays.
// The short-window panel runs a real search before the lock, removes that
// wall and presents a second shooter. Never write either search timestamp.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
call compile preprocessFileLineNumbers "tests\cover_launch_helpers.sqf";
call compile preprocessFileLineNumbers "tests\cover_waypoint_helpers.sqf";
private _saved = [bcombat_degradation_distance, bcombat_allow_halt_cover, bcombat_allow_initiative,
	bcombat_allow_smoke_grenades, bcombat_cover_radius, bcombat_debug_enable];
bcombat_degradation_distance = -1;
bcombat_allow_halt_cover = false;
bcombat_allow_initiative = false;
bcombat_allow_smoke_grenades = true;
bcombat_cover_radius = [40,25];
bcombat_debug_enable = true;
call compile preprocessFileLineNumbers "bench\launch_observe.sqf";
private _scenarios = [
	["refusal_path", 34, 8, false],
	["refusal_waypoint", 34, 8, true],
	["refusal_budget", 23, 8, false, true]
];
{
	_x params ["_name", "_window", "_trials", "_turn", ["_budget", false]];
	if !([_name] call BCB_runScenario) then { continue };
	call BCB_beginIsolationCheck;
	call BCB_launchObserve;
	private _firstSite = [];
	private _lane = _forEachIndex;
	private _actors = [];
	private _targets = [];
	private _objects = [];
	private _target = {
		params ["_u","_i"];
		private _v = [east,(getPosATL _u) vectorAdd [0,120,0]] call BCT_spawnUnit;
		_targets pushBack _v;
		_objects pushBack _v;
		[_v, _i] call BCB_watchTrialUnit;
		[_v] call BCB_prepUnarmed;
		_v disableAI "ALL";
		_v setDir 180;
		_u reveal [_v, 4];
	};
	for "_i" from 0 to (_trials - 1) do {
		// Smoke can still block VIEW in the next scenario on the same server.
		private _base = [1050 + 3100 * (_i mod 3), 950 + 3100 * floor (_i / 3) + ([0,480,-480] select _lane), 0];
		private _u = [west, _base] call BCT_spawnUnit;
		_objects pushBack _u;
		[_u, _i] call BCB_watchTrialUnit;
		[_u] call BCB_prepPassive;
		_u setDir 0;
		_u setUnitPos "UP";
		_u addMagazine "SmokeShell";
		_u selectThrowable "SmokeShell";
		_u addEventHandler ["FiredMan", {
			params ["_man", "_weapon", "", "", "_ammo", "", "_shell"];
			if (_weapon == "Throw" && { _ammo isKindOf "SmokeShell" }) then {
				_man setVariable ["BCB_shell", _shell];
				_man setVariable ["BCB_smokeAt", time];
			};
		}];
		_actors pushBack _u;
		if (_budget) then {
			// Personal knowledge for a smoke proposal can take longer than
			// the short budget. Give both threats time to be seen.
			[_u,_i] call _target;
			private _first = [east,_base vectorAdd [-8,145,0]] call BCT_spawnUnit;
			[_first,_i] call BCB_watchTrialUnit;
			[_first] call BCB_prepUnarmed;
			_first disableAI "ALL";
			private _stone = createVehicle ["Land_Stone_8m_F",_base vectorAdd [-22,0,0],[],0,"CAN_COLLIDE"];
			_stone setDir 0;
			_u setVariable ["BCB_first",_first];
			_firstSite append [_first,_stone];
		};
	};
	{ [[_x] call BCT_waitUnitInit, "reaction subject initialized"] call BCT_assertTrue; } forEach _actors;
	if (_turn) then {
		{ group _x addWaypoint [(getPosATL _x) vectorAdd [0,300,0], 0]; } forEach _actors;
		[[{
			_actors findIf { !([_x, waypointPosition [group _x, 1]] call BCT_routePlan) } < 0
		}, 6] call BCT_waitUntil, "active routes before dispatch"] call BCT_assertTrue;
	};
	if (_budget) then {
		{
			_x reveal [_x getVariable "BCB_first",4];
			_x reveal [_targets select _forEachIndex,4];
		} forEach _actors;
		sleep 4;
	};
	private _at = time;
	isNil {
		_at = time;
		{
			if (_forEachIndex mod 2 == 0) then { continue };
			private _u = _x;
			if (_turn) then {
				_u setVariable ["BCB_twin", _actors select (_forEachIndex - 1)];
				_u setVariable ["BCT_launchCase", ["ordinary", "edit", {
					params ["_actor"];
					// Let both finish a short edited leg before the next threat.
					isNil {
						{
							private _g = group _x;
							[_g, currentWaypoint _g] setWaypointPosition [(getPosATL _x) vectorAdd [0,5,0], 0];
						} forEach [_actor, _actor getVariable "BCB_twin"];
					};
				}]];
			};
			if (_budget) then {
				_u setVariable ["bcombat_suppression_level",100];
				[[_u,_u getVariable "BCB_first"] call bcombat_fnc_react_cover,"real first search admitted"] call BCT_assertTrue;
				continue
			};
			private _s = [_u, objNull, false, "request", 0, bcombat_task_prio_cover] call bcombat_fnc_cover_situation;
			private _spot = (getPosATL _u) vectorAdd [19,0,0];
			[[_s, [_spot,objNull,2,createHashMap]] call bcombat_fnc_cover_dispatch, "move", "initial dispatch admitted"] call BCT_assertEqual;
		} forEach _actors;
		if (!_turn) then { { _x disableAI "PATH"; } forEach _actors; };
	};
	waitUntil { time - _at >= ([1.5,0.25] select _budget) };
	if (!_turn) then { { _x enableAI "PATH"; } forEach _actors; };
	[_firstSite] call BCT_cleanup;
	private _runs = [];
	{
		if (_turn && { _forEachIndex mod 2 == 1 }) then {
			[(_x getVariable ["BCT_launchSeen", []]) param [0, false], "route edited before movement"] call BCT_assertTrue;
		};
		private _started = ([_x,"moving"] call BCT_ownerEntries) isNotEqualTo [];
		private _reason = ([_x,"abandoned"] call BCT_ownerLastEntry) param [5, ""];
		private _state = createHashMapFromArray [
			["initialSearch", _x getVariable ["BCB_searches",0]], ["initialIssue",count (_x getVariable ["BCB_issues",[]])],
			["started", _started], ["veto", !_started && { _reason != "" }],
			["alignment", _reason == "waypoint alignment changed"], ["clean", [_x] call BCT_routeClean]
		];
		private _delays = [[9,11.5],[0.65,1.3]] select _budget;
		_runs pushBack [_x, objNull, _forEachIndex mod 4 < 2, _delays select (_forEachIndex >= 4), _state];
	} forEach _actors;

	// Same opportunity relative to each soldier. The old builds can still be
	// executing the first move here. Report those separately from a veto.
	if (!_budget) then { waitUntil { time - _at >= 4 }; };
	{
		_x params ["_u", "", "_wall"];
		private _here = getPosATL _u;
		if (!_budget) then { [_u,_forEachIndex] call _target; };
		_x set [1, _targets select _forEachIndex];
		if (_wall) then {
			private _pos = _here vectorAdd [22,0,0];
			private _stone = createVehicle ["Land_Stone_8m_F", _pos, [], 0, "CAN_COLLIDE"];
			_stone setDir 0;
			_stone setPosATL _pos;
			_objects pushBack _stone;
		};
	} forEach _runs;
	private _watch = _actors + _targets;
	while { time - _at < _window - 1 } do {
		_watch call BCB_sampleTrialTargets;
		{
			_x params ["_u", "_v", "_wall", "_delay", "_st"];
			if (time - _at < _delay) then { continue };
			if !("pass" in _st) then {
				isNil {
					_u setVariable ["bcombat_suppression_level", 100];
					private _s = [_u, _v, true, "incoming fire", 1, bcombat_task_prio_cover] call bcombat_fnc_cover_situation;
					_st set ["pass", time];
					_st set ["origin", getPosATL _u];
					_st set ["before", _u getVariable ["BCB_searches",0]];
					private _stamp = _u getVariable "bcombat_move_to_cover_checktime";
					_st set ["stamp", if (isNil "_stamp") then { "na" } else { _stamp - _at }];
					_st set ["eligible", _s get "canMove"];
					_st set ["open", [_u, _v] call BCB_isExposed];
					_st set ["speed", vectorMagnitude velocity _u];
					// Check the smoke opportunity without dispatching or spending
					// either cooldown. A FIRE ray alone cannot detect old smoke.
					private _visible = [_u,_v] call bcombat_fnc_is_visible;
					private _view = [_v,"VIEW",_u] checkVisibility [eyePos _v, eyePos _u];
					_st set ["clearView", _visible && { _view > 0.5 }];
					if (!_wall) then {
						if (_st get "clean") then { [_st get "clearView", "clear smoke site before pass"] call BCT_assertTrue; };
						private _status = [];
						private _proposal = [_u, _v, [_v, _u targetKnowledge _v, _visible], [_u] call bcombat_fnc_order_snapshot, _status]
							call bcombat_fnc_smoke_proposal;
						_st set ["smokeCheck",_status];
						_st set ["canSmoke", parseNumber (_proposal isNotEqualTo [])];
					};
					[_u,_v] call BCB_closePass;
					_st set ["searches",(_u getVariable ["BCB_searches",0]) - (_st get "before")];
					private _event = _u getVariable ["bcombat_bullet_last_window", []];
					private _note = _u getVariable ["bcombat_cover_decision", []];
					[_event select [0,3], [time,_v,1], "fresh pass reached the opener"] call BCT_assertEqual;
					[_note param [0,-1], time, "recorded an incoming reaction"] call BCT_assertEqual;
					_st set ["throttled", ((_note param [5,[]]) param [3,""]) == "throttled"];
					_st set ["move", (_note param [1,""]) == "cover" && { ([_u] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_move_to_cover" }];
					_st set ["smoke", (_note param [1,""]) == "smoke" && { ([_u] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_throw" }];
					diag_log format ["[BCOMBAT_TEST] INFO reaction %1 trial %2 after %3 s, %4, decision %5",
						_name, _forEachIndex, time - _at, _st, _note param [5,[]]];
				};
			};
			if (time - (_st get "pass") >= 18) then { continue };
			_st set ["distance",(_st getOrDefault ["distance",0]) max (_u distance2D (_st get "origin"))];
			if ([_u, _v] call BCB_isExposed) then {
				_st deleteAt "screen";
				if ([_v,"VIEW",_u] checkVisibility [eyePos _v, eyePos _u] <= 0.5
					&& { [_v,"VIEW",_u] checkVisibility [aimPos _v, aimPos _u] <= 0.5 }) then {
					private _since = _st getOrDefault ["blind", time, true];
					if (time - _since >= 1) then { _st set ["denied",true]; };
				} else { _st deleteAt "blind"; };
			} else {
				_st deleteAt "blind";
				private _since = _st getOrDefault ["screen", time, true];
				if (time - _since >= 1) then { _st set ["shelter",true]; };
			};
		} forEach _runs;
		sleep ([0.1,0.025] select (_budget && { time - _at < 1.5 }));
	};
	{
		_x params ["_u", "", "_wall", "_delay", "_st"];
		private _issue = (_u getVariable ["BCB_issues",[]]) select { (_x select 1) >= (_st get "pass") };
		private _metrics = [
			["initialSearch", _st get "initialSearch"], ["initialIssue", _st get "initialIssue"],
			["searches", _st get "searches"], ["issued",count _issue], ["method", (_issue param [0,[]]) param [0,"none"]],
			["progress",_st get "distance"], ["moved",parseNumber ((_st get "distance") > 3)],
			["offered", _forEachIndex mod 2], ["wall", parseNumber _wall], ["wait", _delay],
			["actualWait", (_st get "pass") - _at], ["stamp", _st get "stamp"], ["speed", _st get "speed"],
			["clearView", parseNumber (_st get "clearView")], ["canSmoke", _st getOrDefault ["canSmoke","na"]],
			["released", parseNumber ((_u getVariable ["BCB_smokeAt",-1]) >= (_st get "pass"))]
		];
		_metrics append (["started","veto","alignment","clean","eligible","open","throttled","move","smoke","shelter","denied"] apply {
			[_x, parseNumber (_st getOrDefault [_x,false])]
		});
		[_name, _forEachIndex, _metrics] call BCB_emit;
		_objects pushBack (_u getVariable ["BCB_shell",objNull]);
		[_u] call bcombat_fnc_task_clear;
	} forEach _runs;
	call BCB_launchRestore;
	[_name] call BCB_endIsolationCheck;
	[_objects] call BCT_cleanup;
} forEach _scenarios;
bcombat_degradation_distance = _saved select 0;
bcombat_allow_halt_cover = _saved select 1;
bcombat_allow_initiative = _saved select 2;
bcombat_allow_smoke_grenades = _saved select 3;
bcombat_cover_radius = _saved select 4;
bcombat_debug_enable = _saved select 5;
