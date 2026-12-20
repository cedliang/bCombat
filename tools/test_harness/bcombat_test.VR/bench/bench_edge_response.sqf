// Natural contact before the obstacle appears. Ordinary Halt picks its
// own destination and time. No reveal or injected movement on the approach.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _saved = [bcombat_degradation_distance,bcombat_owner_log_size];
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_owner_log_size = 192;
private _scenarios = [
	["edge_encounter", 43, 9, [["inner",2.15],["outer",4],["near",3.5],["left",-2.15],["innerDuel",2.15,true],["outerDuel",4,true],["nearDuel",3.5,true],["leftDuel",-2.15,true],["deep",0]]],
	["edge_changes", 43, 9, [["short",2.15],["hidden",2.15],["pass",2.15],["order",2.15],["stop",2.15],["route",2.15],["wall",2.65],["oblique",2.35,true],["prior",2.15,true]]]
];

// FIRE-LOD first hit on the actual wall, against the opponent's actual eyes.
// Observation needs fresh, close personal knowledge and actual view together.
BCB_edgeScreen = {
	params ["_u","_e","_wall",["_shoulders",false]];
	private _from = eyePos _e;
	private _lod = ["HitPoints","Memory"] select _shoulders;
	{
		private _at = _u modelToWorldWorld (_u selectionPosition [_x,_lod]);
		_wall in ((lineIntersectsSurfaces [_from,_at,_u,_e,true,1,"FIRE","GEOM"]) param [0,[]])
	} count ([["pelvis","spine2","spine3"],["leftshoulder","rightshoulder"]] select _shoulders)
};
BCB_edgeFresh = {
	params ["_u","_e","_raw"];
	private _eyes = [_u,"VIEW",_e];
	(_raw select 1) && { (_raw select 2) > 0 && { time - (_raw select 2) < 1 } }
		&& { (_raw select 6) distance2D _e < 2 }
		&& { _eyes checkVisibility [eyePos _u,eyePos _e] > 0.5 || { _eyes checkVisibility [eyePos _u,aimPos _e] > 0.5 } }
};
{
	_x params ["_name","_window","_n","_roles"];
	if !([_name] call BCB_runScenario) then { continue };
	call BCB_beginIsolationCheck;
	private _men = [];
	private _objects = [];
	private _lanes = [];
	{
		_x params ["_role","_x0",["_opposed",false]];
		private _id = _forEachIndex;
		private _base = [1150 + 3050 * (_id mod 3),1150 + 3050 * floor (_id/3),0];
		private _start = _base vectorAdd [_x0,-6.38,0];
		private _front = _base vectorAdd [[0,6] select (_role == "oblique"),75,0];
		private _u = [west,_start] call BCT_spawnUnit;
		private _e = [east,_front] call BCT_spawnUnit;
		{
			[_x] call BCB_prepPassive;
			_x disableAI "PATH";
			[_x,_id] call BCB_watchTrialUnit;
			_men pushBack _x;
		} forEach [_u,_e];
		_u setPosATL _start;
		_u setDir 0;
		_e setPosATL _front;
		_e setDir 180;
		_e setUnitPos "UP";
		_lanes pushBack [_u,_e,_base,_role,_opposed,createHashMap];
	} forEach _roles;
	{ [[_x,8] call BCT_waitUnitInit,"edge actor initialised"] call BCT_assertTrue } forEach _men;
	sleep 8;
	private _zero = time;
	{
		_x params ["_u","_e","_base","_role","","_s"];
		private _id = _forEachIndex;
		_s set ["acquired",[0,1] select ([_u,_e,_u targetKnowledge _e] call BCB_edgeFresh)];
		private _wall = createVehicle ["Land_CncWall4_F",_base,[],0,"CAN_COLLIDE"];
		_wall setDir 0;
		_wall setPosATL _base;
		_objects pushBack _wall;
		_x pushBack _wall;
		_u setVariable ["BCB_edge",[_e,_wall,_s,_zero,_name,_id,_base]];
		_u addEventHandler ["FiredMan",{
			params ["_u","_weapon","","","","","_bullet"];
			(_u getVariable "BCB_edge") params ["_e","_wall","_s","_zero","_name","_id","_base"];
			if (_weapon != primaryWeapon _u || { isNull _e }) exitWith {};
			_s set ["shots",1 + (_s getOrDefault ["shots",0])];
			private _issue = [_name,_id,time - _zero,[_u,_e,_wall] call BCB_edgeScreen,[_u] call bcombat_fnc_cover_owns_stop,
				[_u,_e,_u targetKnowledge _e] call BCB_edgeFresh,getPosATL _u vectorDiff _base,currentCommand _u];
			_bullet setVariable ["BCB_edgeIssue",[_u,_issue]];
			diag_log format ["[edge shot] %1",_issue];
		}];
		_e addEventHandler ["HitPart",{
			(_this select 0) params ["","_from","_bullet"];
			(_bullet getVariable ["BCB_edgeIssue",[objNull]]) params ["_u","_shot"];
			if (isNull _u || { _u != _from }) exitWith {};
			_bullet setVariable ["BCB_edgeIssue",nil];
			_shot params ["","","_t","_body","_stop","_fresh"];
			private _s = (_u getVariable "BCB_edge") select 2;
			private _held = _stop && { _t >= 6 } && { _t < 27 };
			{
				if (_x != "") then { _s set [_x,1 + (_s getOrDefault [_x,0])]; };
			} forEach ["links",["","heldLinks"] select _held,["","protectedLinks"] select (_held && _body >= 2),
				["","fullLinks"] select (_held && _body == 3),["","seenLinks"] select (_held && _body >= 2 && _fresh)];
			if (_held && { _body >= 2 } && { !("first" in _s) }) then { _s set ["first",_t]; };
			diag_log format ["[edge link] %1",_shot];
		}];
		_e setVariable ["BCB_edgeOpponent",_s];
		_e addEventHandler ["FiredMan",{
			params ["_e","_weapon"];
			if (_weapon != primaryWeapon _e) exitWith {};
			private _s = _e getVariable "BCB_edgeOpponent";
			_s set ["opposition",1 + (_s getOrDefault ["opposition",0])];
		}];
		_u addEventHandler ["HitPart",{
			(_this select 0) params ["_u","_from","_bullet"];
			(_u getVariable "BCB_edge") params ["_e","","_s","_zero","_name","_id"];
			if (_from != _e || { _bullet getVariable ["BCB_counted",false] }) exitWith {};
			_bullet setVariable ["BCB_counted",true];
			_s set ["incoming",1 + (_s getOrDefault ["incoming",0])];
			diag_log format ["[edge incoming] %1",[_name,_id,time - _zero]];
		}];
		(group _u) setCombatMode "YELLOW";
		_u setUnitCombatMode "YELLOW";
		_u enableAI "PATH";
		if (_role == "prior") then { _u doMove (_base vectorAdd [-28,-12,0]); };
	} forEach _lanes;
	while { time - _zero < _window } do {
		_men call BCB_sampleTrialTargets;
		{
			_x params ["_u","_e","_base","_role","_opposed","_s","_wall"];
			private _id = _forEachIndex;
			private _t = time - _zero;
			if (_role == "hidden" && { _t >= 5 } && { !("hidden" in _s) }) then {
				private _hidden = _base vectorAdd [19,75,0];
				private _block = createVehicle ["Land_CncWall4_F",_hidden,[],0,"CAN_COLLIDE"];
				_block setDir 0;
				_block setPosATL (_base vectorAdd [18,70,0]);
				_objects pushBack _block;
				_e setPosATL _hidden;
				_s set ["hidden",true];
			};
			if (_opposed && { _t >= 7 } && { !("duel" in _s) }) then {
				_s set ["duel",true];
				(group _e) setCombatMode "YELLOW";
				_e setUnitCombatMode "YELLOW";
			};
			if (_role == "pass" && { _t >= 10 } && { !("renewed" in _s) }) then {
				_s set ["renewed",true];
				[_u,_e] call BCB_closePass;
			};
			if (_role == "stop" && { _t >= 11.3 } && { !("stop" in _s) }) then {
				_s set ["stop",getPosATL _u];
				doStop _u;
			};
			if (_role == "route" && { _t >= 11.3 } && { !("waypoint" in _s) }) then {
				private _wp = (group _u) addWaypoint [_base vectorAdd [0,-25,0],0];
				_wp setWaypointType "MOVE";
				(group _u) setCurrentWaypoint _wp;
				_s set ["waypoint",_wp];
			};
			if (_role == "route" && { _t >= 15 } && { !("edited" in _s) }) then {
				(_s get "waypoint") setWaypointPosition [_base vectorAdd [-28,-8,0],0];
				_s set ["edited",true];
			};
			if (!isNull _e && { _t >= ([27,11] select (_role == "short")) }) then { deleteVehicle _e; };
			private _at = switch (_role) do { case "order": {11.3}; case "prior": {0}; case "route": {15}; default {28}; };
			private _goal = _base vectorAdd (switch (_role) do { case "route": {[-28,-8,0]}; case "prior": {[-28,-12,0]}; default {[0,-23,0]}; });
			if (_t >= _at && { !("gap" in _s) }) then {
				_s set ["gap",_u distance2D _goal];
				if !(_role in ["route","prior"]) then { _u doMove _goal; };
			};
			if ("gap" in _s && { !("obey" in _s) } && { (_s get "gap") - (_u distance2D _goal) >= 3 }) then { _s set ["obey",_t - _at]; };
			if ("stop" in _s && { _t >= 12 } && { _t < 27 }) then {
				_s set ["stopDrift",(_s getOrDefault ["stopDrift",0]) max (_u distance2D (_s get "stop"))];
			};
			private _p = getPosATL _u vectorDiff _base;
			private _stop = [_u] call bcombat_fnc_cover_owns_stop;
			private _task = [_u] call bcombat_fnc_task_get_name;
			private _speed = vectorMagnitude velocity _u;
			private _point = [];
			private _true = [];
			private _age = -1;
			private _body = -1;
			private _shoulders = -1;
			private _fresh = false;
			if (!isNull _e) then {
				private _raw = _u targetKnowledge _e;
				_age = if (_raw select 2 > 0) then { time - (_raw select 2) } else {-1};
				_point = (_raw select 6) vectorDiff ATLToASL _base;
				_true = getPosATL _e vectorDiff _base;
				_body = [_u,_e,_wall] call BCB_edgeScreen;
				_shoulders = [_u,_e,_wall,true] call BCB_edgeScreen;
				_fresh = [_u,_e,_raw] call BCB_edgeFresh;
				if (_stop && { !("landing" in _s) }) then { _s set ["landing",_p]; _s set ["arrival",_t]; };
				if (_t >= 6) then {
					{
						_x params ["_metric","_count"];
						if (_count) then { _s set [_metric,1 + (_s getOrDefault [_metric,0])]; };
					} forEach [
						["samples",true],["full",_body == 3],["partial",_body >= 2],["both",_body == 3 && _shoulders == 2],
						["joint",_stop && _fresh && _body == 3],["usable",_stop && _fresh && _body >= 2],
						["open",_body == 0],["stillOpen",_speed < 0.3 && _body == 0],["exposed",[_u,_e] call BCB_isExposed],
						["holding",_stop],["walking",_stop && _task == "bcombat_fnc_task_peek"],
						["drift",_stop && { _p distance2D (_s get "landing") > 3 }]
					];
				};
			};
			(expectedDestination _u) params ["_goalNow","_mode"];
			diag_log format ["[edge poll] %1",[_name,_id,_role,_t,_p,stance _u,_body,_fresh,_speed,currentCommand _u,_stop,
				_task,_u getVariable ["bcombat_suppression_level",0],_age,_point,_true,_u getVariable ["bcombat_initiative",[]],
				time,_mode,_goalNow vectorDiff _base,_shoulders,animationState _u]];
		} forEach _lanes;
		sleep 0.1;
	};
	{
		_x params ["_u","","_base","_role","","_s"];
		private _n = _s getOrDefault ["samples",0];
		[_n > 0 && "gap" in _s,"edge observation complete"] call BCT_assertTrue;
		private _entries = _u getVariable ["bcombat_owner_log",[]];
		private _steps = { _x select 1 == "edge" && { _x select 2 == "moving" } } count _entries;
		private _offers = { _x select 1 == "edge" && { _x select 2 == "requested" } } count _entries;
		private _pairs = [["role",_role],["samples",_n],["acquired",_s get "acquired"],["choices",_offers],["steps",_steps],
			["responded",[0,1] select ("first" in _s)],["obeyed",[0,1] select ("obey" in _s)],
			["claimed",[0,1] select ([_u,"move"] call bcombat_fnc_owner_holds)],["stopEnd",[0,1] select (currentCommand _u == "STOP")]];
		{ _pairs pushBack [_x,_s getOrDefault [_x,"na"]]; } forEach ["arrival","first","obey","stopDrift"];
		{ _pairs pushBack [_x,_s getOrDefault [_x,0]]; } forEach ["shots","links","heldLinks","protectedLinks","fullLinks","seenLinks","opposition","incoming"];
		{ _pairs pushBack [_x,(_s getOrDefault [_x,0]) / (_n max 1)]; } forEach ["full","partial","both","joint","usable","open","stillOpen","exposed","holding","walking","drift"];
		[_name,_forEachIndex,_pairs] call BCB_emit;
		diag_log format ["[edge journal] %1",[_name,_forEachIndex,_entries]];
		// A long journal can exceed one RPT line. Keep a compact copy too.
		diag_log format ["[edge actions] %1",[_name,_forEachIndex,_entries select { _x select 1 == "edge" }]];
	} forEach _lanes;
	[_men + _objects] call BCT_cleanup;
	[_name] call BCB_endIsolationCheck;
} forEach _scenarios;
BCB_edgeScreen = nil;
BCB_edgeFresh = nil;
bcombat_degradation_distance = _saved select 0;
bcombat_owner_log_size = _saved select 1;
