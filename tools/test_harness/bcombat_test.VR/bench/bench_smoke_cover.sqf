// A measured pass followed by a 20 s observation. No assertion about what either build chooses.
// Scripted cases pin the old random gates. Live pairs keep normal skill, load and reciprocal fire.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _saved = [bcombat_degradation_distance, bcombat_cover_radius, bcombat_allow_smoke_grenades, bcombat_allow_cover];
bcombat_degradation_distance = -1;
bcombat_cover_radius = [40,25];
private _scenarios = [
	["open", 20, 2, true],
	["open_off", 20, 2, false],
	["screened", 20, 2, true],
	["screened_off", 20, 2, false],
	["empty", 20, 2, true],
	["empty_off", 20, 2, false],
	["throttled", 20, 2, true],
	["cover_off", 20, 2, true],
	["protected", 20, 2, true],
	["burst", 20, 2, true],
	["group", 20, 2, true],
	["replace", 10, 2, false],
	["ignore", 10, 2, true],
	["live_hold", 25, 2, true],
	["live_hold_off", 25, 2, false],
	["live_move", 25, 2, true],
	["live_move_off", 25, 2, false],
	["live_damage", 25, 2, true],
	["live_damage_off", 25, 2, false],
	["late", 20, 2, true],
	["late_off", 20, 2, false]
];
private _lost = {
	params ["_from","_to"];
	private _view = [_from,"VIEW",_to];
	_view checkVisibility [eyePos _from, eyePos _to] <= 0.5 && {
		_from distanceSqr _to >= 22500 || { _view checkVisibility [aimPos _from, aimPos _to] <= 0.5 }
	}
};
{
	_x params ["_name","_window","_trials","_enabled"];
	if !([_name] call BCB_runScenario) then { continue };
	private _case = (_name splitString "_") select 0;
	private _live = _case == "live";
	private _damage = "damage" in _name;
	// Isolate the late benefit. Use a non-firing subject, one live opponent
	// and an identical eight-second invulnerable lead-in in both arms.
	private _late = _case == "late";
	private _walk = "move" in _name;
	bcombat_allow_smoke_grenades = _enabled;
	bcombat_allow_cover = _case != "cover";
	call BCB_beginIsolationCheck;
	private _cases = [];
	for "_i" from 0 to (_trials - 1) do {
		private _base = [1600+3000*_i, 1300+280*_forEachIndex, 0];
		private _u = [west,_base] call BCT_spawnUnit;
		private _v = [east,_base vectorAdd [0,120,0]] call BCT_spawnUnit;
		private _objects = [_u,_v];
		private _mate = objNull;
		if (_case == "group") then {
			_mate = (group _u) createUnit ["B_Soldier_F",_base vectorAdd [6,0,0],[],0,"CAN_COLLIDE"];
			_objects pushBack _mate;
		};
		{
			[_x,_i] call BCB_watchTrialUnit;
			[_x] call BCB_prepPassive;
			_x setDir 0;
			_x setUnitPos "UP";
			if (!_live && { _x != _v }) then {
				_x setSkill ["general",1];
				private _man = _x;
				{ _man removeMagazines _x; } forEach ((magazines _man) select {isThrowable _x});
				_man addMagazine "SmokeShell";
				_man selectThrowable "SmokeShell";
			};
			_x addEventHandler ["FiredMan", {
				params ["_man","_weapon","","","_ammo","","_shell"];
				if (_weapon == "Throw") exitWith {
					if (_ammo isKindOf "SmokeShell") then {
						_man setVariable ["BCB_release",time];
						_man setVariable ["BCB_shell",_shell];
					};
				};
				_man setVariable ["BCB_rounds",1+(_man getVariable ["BCB_rounds",0])];
			}];
			_x addEventHandler ["Hit", { private _man = _this select 0; _man setVariable ["BCB_hits",1+(_man getVariable ["BCB_hits",0])]; }];
			_x addEventHandler ["Suppressed", { private _man = _this select 0; _man setVariable ["BCB_passes",1+(_man getVariable ["BCB_passes",0])]; }];
		} forEach _objects;
		_v setDir 180;
		if (_damage || _late) then {
			// Isolate the defender's screen. The invulnerable controls cannot report hits.
			{ _v removeMagazines _x; } forEach ((magazines _v) select { isThrowable _x });
		};
		if (!_live && { !_late }) then { [_v] call BCB_prepUnarmed; _v disableAI "ALL"; };
		if (_case in ["open","screened","throttled","replace","protected"]) then {
			private _offset = [[22,0,0],[0,1,0]] select (_case == "protected");
			private _wall = createVehicle ["Land_Stone_8m_F",_base vectorAdd _offset,[],0,"CAN_COLLIDE"];
			_wall setDir ([0,90] select (_case == "protected"));
			_wall setPosATL (_base vectorAdd _offset);
			_objects pushBack _wall;
		};
		if (_case == "screened") then {
			private _screen = createVehicle ["B_MBT_01_cannon_F",_base vectorAdd [7.5,3,0],[],0,"CAN_COLLIDE"];
			_screen setDir 90;
			_screen setPosATL (_base vectorAdd [7.5,3,0]);
			_screen lock 2;
			_objects pushBack _screen;
		};
		[[_u] call BCT_waitUnitInit && { [_v] call BCT_waitUnitInit }, "smoke pair ready"] call BCT_assertTrue;
		_u reveal [_v,4];
		_cases pushBack [_u,_v,_base,_objects,_mate,createHashMap];
	};
	sleep 4;
	private _start = time;
	private _prev = time;
	private _next = 0;
	private _mateDue = true;
	while {time - _start < _window} do {
		private _t = time - _start;
		private _dt = time - _prev;
		_prev = time;
		{
			_x params ["_u","_v","_base","_objects","_mate","_st"];
			[_u,_v] call BCB_sampleTrialTargets;
			if (_next == 0) then {
				_st set ["origin",eyePos _u];
				_st set ["cmd",currentCommand _u];
				_st set ["startView",[0,1] select !([_u,_v] call _lost)];
				_st set ["inventory",[0,1] select (([_u,"smoke"] call bcombat_fnc_find_throwable_muzzle) != "")];
				if (!_live) then {
					[(_st get "inventory") == 1, "scripted smoke load"] call BCT_assertTrue;
					_u setVariable ["bcombat_suppression_level",100];
					if (_late) then {
						doStop _u;
						_v disableAI "PATH";
						_v reveal [_u,4];
						(group _v) setCombatMode "YELLOW";
					};
				} else {
					if (_damage) then { _u allowDamage true; _v allowDamage true; };
					_v reveal [_u,4];
					_v disableAI "PATH";
					if (_walk) then { _u doMove (_base vectorAdd [100,0,0]); } else { doStop _u; };
					{ (group _x) setCombatMode "YELLOW"; } forEach [_u,_v];
				};
				_u setVariable ["bcombat_move_to_cover_checktime",[-99,time] select (_case=="throttled")];
			};
			if (_t >= _next) then {
				isNil {
					private _begin = diag_tickTime;
					[_u,_v] call BCB_closePass;
					_st set ["ms",(_st getOrDefault ["ms",0])+1000*(diag_tickTime-_begin)];
					_st set ["passes",1+(_st getOrDefault ["passes",0])];
					if (_next == 0) then {
						private _note = _u getVariable ["bcombat_cover_decision",[]];
						private _task = [_u] call bcombat_fnc_task_get_name;
						private _target = ([_u] call bcombat_fnc_cover_target);
						_st set ["endpoint", if (_target isEqualTo []) then { -1 } else { _target distance2D _base }];
						_st set ["choice",_note param [1,"none"]];
						_st set ["throw",[0,1] select (_task == "bcombat_fnc_task_throw")];
						_st set ["move",[0,1] select (_task == "bcombat_fnc_task_move_to_cover")];
						_st set ["refund",(_note param [3,createHashMap]) getOrDefault ["path",0]];
						if (_case == "replace") then { _u doMove (_base vectorAdd [-50,0,0]); };
						if (_case == "ignore") then { (group _u) ignoreTarget _v; };
					};
				};
			};
			if (!isNull _mate && { _mateDue } && { _t >= 0.25 }) then {
				_mate setVariable ["bcombat_suppression_level",100];
				[_mate,_v] call BCB_closePass;
			};
			// First observed smoke task, including admissions after the opener.
			// The executor can already have paused the unit at this sample.
			if (_live && { !("atMove" in _st) } && { ([_u] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_throw" }) then {
				private _args = (_u getVariable ["bcombat_task",[]]) param [3,[]];
				if ((_args param [1,""]) == "smoke") then {
					private _order = (_args param [3,[]]) param [2,[]];
					private _cmd = _order param [2,currentCommand _u];
					private _plan = _order param [3,expectedDestination _u];
					private _xy = _plan param [0,[]];
					_st set ["atMove",[0,1] select (_cmd == "MOVE")];
					_st set ["atEast", (getPosATL _u select 0) - (_base select 0)];
					_st set ["planEast", if (_xy isEqualTo [] || { (_xy select [0,2]) isEqualTo [0,0] }) then { "na" } else { (_xy select 0) - (_base select 0) }];
					diag_log format ["[BCB_SMOKE] %1 %2 command=%3 plan=%4 current=%5",_name,_t,_cmd,_plan,expectedDestination _u];
				};
			};
			if (_late && { _t >= 8 } && { !("earlyShots" in _st) }) then {
				_st set ["earlyShots",_v getVariable ["BCB_rounds",0]];
				_u allowDamage true;
			};
			if (!alive _u || { !alive _v }) then {
				_st getOrDefault ["contactEnd",_t,true];
				continue
			};
			private _open = [_u,_v] call BCB_isExposed;
			private _blind = [_v,_u] call _lost;
			private _moving = vectorMagnitude velocity _u > 0.5;
			private _add = { _st set [_this,_dt+(_st getOrDefault [_this,0])]; };
			if (_open) then {
				"open" call _add;
				if (_moving) then { "moving" call _add; };
				if (_blind) then { "denied" call _add; };
				_st deleteAt "since";
			} else {
				_st getOrDefault ["first",_t,true];
				private _since = _st getOrDefault ["since",_t,true];
				if (_t-_since >= 1) then { _st getOrDefault ["sustained",_since,true]; };
			};
			if (_blind) then { _st getOrDefault ["blind",_t,true]; };
			if ([_u,_v] call _lost) then { "ownLost" call _add; };
			if ([_v,"VIEW",_u] checkVisibility [eyePos _v,_st get "origin"] <= 0.5) then { "originLost" call _add; };
			if (_moving) then { _st getOrDefault ["started",_t,true]; } else { "still" call _add; };
			if ((_st get "cmd") != currentCommand _u) then {
				_st set ["churn",1+(_st getOrDefault ["churn",0])];
				_st set ["cmd",currentCommand _u];
			};
		} forEach _cases;
		if (_t >= 0.25) then { _mateDue = false; };
		if (_t >= _next) then { _next = [1e6,_next+1.5] select (_case == "burst" && { _t < 9 }); };
		sleep 0.1;
	};
	{
		_x params ["_u","_v","_base","_objects","_mate","_st"];
		private _release = _u getVariable ["BCB_release",-1];
		private _log = [_u] call BCT_ownerEntries;
		// These counts are lower bounds if the bounded owner history filled.
		// Preserve timestamps and cancellation reasons for multi-attempt trials.
		private _smokeLog = _log select { (_x select 1) == "smoke" };
		if (_smokeLog isNotEqualTo []) then {
			diag_log format ["[BCB_SMOKE] %1 trial=%2 start=%3 events=%4",_name,_forEachIndex,_start,_smokeLog];
		};
		private _pairs = [
			["logFull",[0,1] select (count _log >= bcombat_owner_log_size)],
			["canceled",{ (_x select 2) == "canceled" } count _smokeLog],
			["expired",{ (_x select 2) == "expired" } count _smokeLog],
			["launches",{ (_x select 1) == "cover" && { (_x select 2) == "moving" } } count _log],
			["arrivals",{ (_x select 1) == "cover" && { (_x select 2) in ["arrived","holding"] } } count _log],
			["windups",{ (_x select 1) == "smoke" && { (_x select 2) == "windup" } } count _log],
			["issued",{ (_x select 1) == "smoke" && { (_x select 2) == "command" } } count _log],
			["matched",{ (_x select 1) == "smoke" && { (_x select 2) == "fired" } } count _log],
			["earlyShots",_st getOrDefault ["earlyShots","na"]],
			["atMove",_st getOrDefault ["atMove","na"]], ["atEast",_st getOrDefault ["atEast","na"]],
			["planEast",_st getOrDefault ["planEast","na"]],
			["endpoint",_st get "endpoint"], ["noNote",[0,1] select ((_st get "choice") == "none")],
			["mismatch",[0,1] select ((_st get "choice") != "none" && {
				(((_st get "choice")=="cover") != ((_st get "move")==1)) || { (((_st get "choice")=="smoke") != ((_st get "throw")==1)) }
			})],
			["chosenCover",[0,1] select ((_st get "choice")=="cover")], ["chosenSmoke",[0,1] select ((_st get "choice")=="smoke")],
			["released",[0,1] select (_release >= 0)], ["tRelease",["na",_release-_start] select (_release >= 0)],
			["mateReleased",[0,1] select (!isNull _mate && { !isNil { _mate getVariable "BCB_release" } })],
			["protected",[0,1] select ("first" in _st)], ["tHard",_st getOrDefault ["first","na"]],
			["endOpen",[0,1] select ([_u,_v] call BCB_isExposed)], ["stopped",[0,1] select (currentCommand _u == "STOP")],
			["moved",_u distance2D _base], ["east",(getPosATL _u select 0)-(_base select 0)],
			["enemySmoke",[0,1] select (!isNil { _v getVariable "BCB_release" })],
			["alive",[0,1] select (alive _u)], ["enemyAlive",[0,1] select (alive _v)], ["contactEnd",_st getOrDefault ["contactEnd",_window]],
			["enemyShots",_v getVariable ["BCB_rounds",0]], ["ownShots",_u getVariable ["BCB_rounds",0]],
			["incoming",_u getVariable ["BCB_passes",0]], ["hits",_u getVariable ["BCB_hits",0]],
			["wind",vectorMagnitude wind], ["openerMs",(_st get "ms")/(_st get "passes")]
		];
		{ _pairs pushBack [_x,_st getOrDefault [_x,0]]; } forEach ["inventory","startView","throw","move","refund","open","moving","denied","ownLost","originLost","still","churn"];
		{ _pairs pushBack [_x,_st getOrDefault [_x,_window]]; } forEach ["first","sustained","blind","started"];
		[_name,_forEachIndex,_pairs] call BCB_emit;
		{ deleteVehicle (_x getVariable ["BCB_shell",objNull]); } forEach _objects;
		[_objects] call BCT_cleanup;
	} forEach _cases;
	[_name] call BCB_endIsolationCheck;
} forEach _scenarios;
bcombat_degradation_distance = _saved select 0;
bcombat_cover_radius = _saved select 1;
bcombat_allow_smoke_grenades = _saved select 2;
bcombat_allow_cover = _saved select 3;
