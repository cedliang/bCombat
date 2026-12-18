// Holds just inside the end of a concrete wall, with the native lean switched on where the build has it.
// lean_settled: a settled Halt hold at a fixed offset from the wall end (the edge-fixture recipe) after a
//   personal sighting in the open. The wall's ends are at x = +-2.68. Offsets 2.25-2.45 m are within the
//   lean's reach; 2.0 m is beyond it and serves as the control. Duel lanes face a returning opponent.
// lean_encounter: ordinary Halt picks its own destination behind the same wall after natural contact, to
//   show how often a hold lands within the lean's reach and that nothing else changes.
// Both: the opponent is removed at 27 s and a personal Move follows at 28 s. The residual shift from the
// landing is read just before the Move.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _saved = [bcombat_degradation_distance, bcombat_owner_log_size, missionNamespace getVariable ["bcombat_allow_lean", false]];
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_owner_log_size = 192;
bcombat_allow_lean = true;
private _scenarios = [
	["lean_settled", 40, 9, [["right225",2.25],["right235",2.35],["right245",2.45],["right200",2.0],["left235",-2.35],["left200",-2.0],["right235Duel",2.35,true],["left235Duel",-2.35,true],["right200Duel",2.0,true]]],
	["lean_encounter", 43, 9, [["inner",2.15],["near",3.5],["left",-2.15],["deep",0],["outerRight",2.5],["outerLeft",-2.5],["innerDuel",2.15,true],["leftDuel",-2.15,true],["nearDuel",3.5,true]]]
];

// FIRE-LOD first hit on the actual wall, against the opponent's actual eyes.
BCB_leanScreen = {
	params ["_u","_e","_wall"];
	private _from = eyePos _e;
	{
		private _at = _u modelToWorldWorld (_u selectionPosition [_x,"HitPoints"]);
		_wall in ((lineIntersectsSurfaces [_from,_at,_u,_e,true,1,"FIRE","GEOM"]) param [0,[]])
	} count ["pelvis","spine2","spine3"]
};
BCB_leanFresh = {
	params ["_u","_e","_raw"];
	private _eyes = [_u,"VIEW",_e];
	(_raw select 1) && { (_raw select 2) > 0 && { time - (_raw select 2) < 1 } }
		&& { (_raw select 6) distance2D _e < 2 }
		&& { _eyes checkVisibility [eyePos _u,eyePos _e] > 0.5 || { _eyes checkVisibility [eyePos _u,aimPos _e] > 0.5 } }
};
{
	_x params ["_name","_window","_n","_roles"];
	if !([_name] call BCB_runScenario) then { continue };
	private _settled = _name == "lean_settled";
	call BCB_beginIsolationCheck;
	private _men = [];
	private _objects = [];
	private _lanes = [];
	{
		_x params ["_role","_x0",["_opposed",false]];
		private _id = _forEachIndex;
		private _base = [1150 + 3050 * (_id mod 3),1150 + 3050 * floor (_id/3),0];
		private _start = _base vectorAdd [_x0,[-6.38,-1.9] select _settled,0];
		private _u = [west,_start] call BCT_spawnUnit;
		private _e = [east,_base vectorAdd [0,75,0]] call BCT_spawnUnit;
		{
			[_x] call BCB_prepPassive;
			_x disableAI "PATH";
			[_x,_id] call BCB_watchTrialUnit;
			_men pushBack _x;
		} forEach [_u,_e];
		_u setPosATL _start;
		_u setDir 0;
		_e setDir 180;
		_e setUnitPos "UP";
		if (_settled) then {
			_u enableAI "PATH";
			_u setUnitPosWeak "Middle";
			_u setVariable ["bcombat_stance","Middle"];
			doStop _u;
			[group _u] call bcombat_fnc_group_halt_state;
		};
		_lanes pushBack [_u,_e,_base,_role,_opposed,createHashMap];
	} forEach _roles;
	{ [[_x,8] call BCT_waitUnitInit,"lean actor initialised"] call BCT_assertTrue } forEach _men;
	sleep 8;
	if (_settled) then {
		[[{ _lanes findIf { animationState (_x select 0) != "amovpknlmstpsraswrfldnon" } < 0 },8] call BCT_waitUntil,"settled actors kneel"] call BCT_assertTrue;
	};
	private _zero = time;
	isNil {
		{
			_x params ["_u","_e","_base","_role","","_s"];
			private _id = _forEachIndex;
			_s set ["acquired",[0,1] select ([_u,_e,_u targetKnowledge _e] call BCB_leanFresh)];
			private _wall = createVehicle ["Land_CncWall4_F",_base,[],0,"CAN_COLLIDE"];
			_wall setDir 0;
			_wall setPosATL _base;
			_objects pushBack _wall;
			_x pushBack _wall;
			if (_settled) then {
				// The edge-fixture hold: an owned STOP on the spot, a live hold, and the spot itself not a cover candidate.
				private _epoch = ([group _u] call bcombat_fnc_group_halt_state) select 1;
				private _at = getPosATL _u;
				[_u,_at,"halt",_epoch] call bcombat_fnc_cover_begin;
				[_u,_u,_at,[]] call bcombat_fnc_cover_claim_move;
				[_u,"move",["STOP",_at]] call bcombat_fnc_owner_note_issued;
				[_u] call bcombat_fnc_cover_end_move;
				[_u,time + 4,time + 60,4,_e] call bcombat_fnc_cover_hold_begin;
				[_u,_at,30] call bcombat_fnc_cover_blacklist_add;
			};
			_u setVariable ["BCB_lean",[_e,_wall,_s,_zero,_name,_id,[6,0] select _settled]];
			_u addEventHandler ["FiredMan",{
				params ["_u","_weapon","","","","","_bullet"];
				(_u getVariable "BCB_lean") params ["_e","_wall","_s","_zero","_name","_id"];
				if (_weapon != primaryWeapon _u || { isNull _e }) exitWith {};
				_s set ["shots",1 + (_s getOrDefault ["shots",0])];
				private _leaned = (animationState _u) find "aadj" == 0;
				if (_leaned) then { _s set ["leanShots",1 + (_s getOrDefault ["leanShots",0])]; };
				private _issue = [_name,_id,time - _zero,[_u,_e,_wall] call BCB_leanScreen,[_u] call bcombat_fnc_cover_owns_stop,
					[_u,_e,_u targetKnowledge _e] call BCB_leanFresh,getPosATL _u vectorDiff (_u getVariable "BCB_leanBase"),currentCommand _u,animationState _u];
				_bullet setVariable ["BCB_leanIssue",[_u,_issue]];
				diag_log format ["[lean shot] %1",_issue];
			}];
			_u setVariable ["BCB_leanBase",_base];
			_e addEventHandler ["HitPart",{
				(_this select 0) params ["","_from","_bullet"];
				(_bullet getVariable ["BCB_leanIssue",[objNull]]) params ["_u","_shot"];
				if (isNull _u || { _u != _from }) exitWith {};
				_bullet setVariable ["BCB_leanIssue",nil];
				_shot params ["","","_t","_body","_stop","_fresh"];
				(_u getVariable "BCB_lean") params ["","","_s","","","","_heldFrom"];
				private _held = _stop && { _t >= _heldFrom } && { _t < 27 };
				{
					if (_x != "") then { _s set [_x,1 + (_s getOrDefault [_x,0])]; };
				} forEach ["links",["","heldLinks"] select _held,["","protectedLinks"] select (_held && _body >= 2),
					["","fullLinks"] select (_held && _body == 3),["","seenLinks"] select (_held && _body >= 2 && _fresh)];
				if (_held && { _body >= 2 } && { !("first" in _s) }) then { _s set ["first",_t]; };
				diag_log format ["[lean link] %1",_shot];
			}];
			_e setVariable ["BCB_leanOpponent",_s];
			_e addEventHandler ["FiredMan",{
				params ["_e","_weapon"];
				if (_weapon != primaryWeapon _e) exitWith {};
				private _s = _e getVariable "BCB_leanOpponent";
				_s set ["opposition",1 + (_s getOrDefault ["opposition",0])];
			}];
			_u addEventHandler ["HitPart",{
				(_this select 0) params ["_u","_from","_bullet"];
				(_u getVariable "BCB_lean") params ["_e","","_s","_zero","_name","_id"];
				if (_from != _e || { _bullet getVariable ["BCB_counted",false] }) exitWith {};
				_bullet setVariable ["BCB_counted",true];
				_s set ["incoming",1 + (_s getOrDefault ["incoming",0])];
				diag_log format ["[lean incoming] %1",[_name,_id,time - _zero]];
			}];
			(group _u) setCombatMode "YELLOW";
			_u setUnitCombatMode "YELLOW";
			_u enableAI "PATH";
		} forEach _lanes;
	};
	while { time - _zero < _window } do {
		_men call BCB_sampleTrialTargets;
		{
			_x params ["_u","_e","_base","_role","_opposed","_s","_wall"];
			private _id = _forEachIndex;
			private _t = time - _zero;
			if (_opposed && { _t >= 7 } && { !("duel" in _s) }) then {
				_s set ["duel",true];
				(group _e) setCombatMode "YELLOW";
				_e setUnitCombatMode "YELLOW";
			};
			if (!isNull _e && { _t >= 27 }) then { deleteVehicle _e; };
			// After the last restore (the look ends with the opponent) and before the order.
			if (_t >= 27.95 && { !("shift" in _s) }) then {
				private _here = getPosATL _u vectorDiff _base;
				_s set ["shift",_here vectorDiff (_s getOrDefault ["landing",_here])];
			};
			private _goal = _base vectorAdd [0,-23,0];
			if (_t >= 28 && { !("gap" in _s) }) then {
				_s set ["gap",_u distance2D _goal];
				_u doMove _goal;
			};
			if ("gap" in _s && { !("obey" in _s) } && { (_s get "gap") - (_u distance2D _goal) >= 3 }) then { _s set ["obey",_t - 28]; };
			private _p = getPosATL _u vectorDiff _base;
			private _stop = [_u] call bcombat_fnc_cover_owns_stop;
			private _task = [_u] call bcombat_fnc_task_get_name;
			private _speed = vectorMagnitude velocity _u;
			private _anim = animationState _u;
			private _leaned = _anim find "aadj" == 0;
			if (_leaned && { _t >= 28 }) then { _s set ["orderLeaned",1]; };
			private _body = -1;
			private _fresh = false;
			if (!isNull _e) then {
				private _raw = _u targetKnowledge _e;
				_body = [_u,_e,_wall] call BCB_leanScreen;
				_fresh = [_u,_e,_raw] call BCB_leanFresh;
				if (_stop && { !("landing" in _s) }) then { _s set ["landing",_p]; _s set ["arrival",_t]; };
				if (_t >= ((_u getVariable "BCB_lean") select 6)) then {
					{
						_x params ["_metric","_count"];
						if (_count) then { _s set [_metric,1 + (_s getOrDefault [_metric,0])]; };
					} forEach [
						["samples",true],["full",_body == 3],["partial",_body >= 2],
						["joint",_stop && _fresh && _body == 3],["usable",_stop && _fresh && _body >= 2],
						["open",_body == 0],["stillOpen",_speed < 0.3 && _body == 0],["exposed",[_u,_e] call BCB_isExposed],
						["holding",_stop],["leaned",_leaned],["seenLeaned",_leaned && _fresh],
						["drift",_stop && { _p distance2D (_s get "landing") > 3 }]
					];
				};
			};
			diag_log format ["[lean poll] %1",[_name,_id,_role,_t,_p,stance _u,_body,_fresh,_speed,currentCommand _u,_stop,
				_task,_u getVariable ["bcombat_suppression_level",0],_u getVariable ["bcombat_initiative",[]],_anim,
				_u getVariable ["bcombat_peek_stance",""]]];
		} forEach _lanes;
		sleep 0.1;
	};
	{
		_x params ["_u","","_base","_role","","_s"];
		private _n = _s getOrDefault ["samples",0];
		[_n > 0 && "gap" in _s,"lean observation complete"] call BCT_assertTrue;
		private _entries = _u getVariable ["bcombat_owner_log",[]];
		private _count = { params ["_activity","_phase"]; { _x select 1 == _activity && { _x select 2 == _phase } } count _entries };
		private _shift = _s getOrDefault ["shift",[0,0,0]];
		private _pairs = [["role",_role],["samples",_n],["acquired",_s get "acquired"],
			["leans",["lean","entered"] call _count],["restores",["lean","restored"] call _count],
			["edgeSteps",["edge","moving"] call _count],
			["responded",[0,1] select ("first" in _s)],["obeyed",[0,1] select ("obey" in _s)],
			["orderLeaned",_s getOrDefault ["orderLeaned",0]],["shiftX",_shift select 0],["shiftY",_shift select 1]];
		{ _pairs pushBack [_x,_s getOrDefault [_x,"na"]]; } forEach ["arrival","first","obey"];
		{ _pairs pushBack [_x,_s getOrDefault [_x,0]]; } forEach ["shots","leanShots","links","heldLinks","protectedLinks","fullLinks","seenLinks","opposition","incoming"];
		{ _pairs pushBack [_x,(_s getOrDefault [_x,0]) / (_n max 1)]; } forEach ["full","partial","joint","usable","open","stillOpen","exposed","holding","leaned","seenLeaned","drift"];
		[_name,_forEachIndex,_pairs] call BCB_emit;
		diag_log format ["[lean journal] %1",[_name,_forEachIndex,_entries select { (_x select 1) in ["lean","edge","peek"] }]];
	} forEach _lanes;
	[_men + _objects] call BCT_cleanup;
	[_name] call BCB_endIsolationCheck;
} forEach _scenarios;
BCB_leanScreen = nil;
BCB_leanFresh = nil;
bcombat_degradation_distance = _saved select 0;
bcombat_owner_log_size = _saved select 1;
bcombat_allow_lean = _saved select 2;
