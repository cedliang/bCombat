// Holds just inside the end of a concrete wall, with the native lean switched on where the build has it.
// lean_settled: a settled Halt hold at a fixed offset from the wall end (the edge-fixture recipe) after a
//   personal sighting in the open. The wall's ends are at x = +-2.68. Offsets 2.25-2.45 m are within the
//   lean's reach; 2.0 m is beyond it and serves as the control. Duel lanes face a returning opponent. The wall
//   and the permission to fire arrive in the same frame, after which about half the soldiers fire into the wall.
// lean_settled_lead: the same lanes with the wall standing 2 s before the permission to fire. Nobody fires into it.
// lean_encounter: ordinary Halt picks its own destination behind the same wall after natural contact, to
//   show how often a hold lands within the lean's reach and that nothing else changes.
// lean_crossing: the wall stands before acquisition. A settled hold (the edge-fixture recipe) at natural and band
//   offsets engages an opponent 40 m out who is visible past the wall end, then walks behind the cover line
//   (from 4 s), waits hidden and walks back (from 46 s). His bearing crosses the band where a lean sees and the
//   neutral kneel does not, both ways. bCombat leaves the opponent alone (allowed sides) and his own reactions are
//   locked, so he walks his path under fire.
// lean_settled and lean_encounter: the opponent is removed at 27 s and a personal Move follows at 28 s;
// lean_crossing: at 82 and 83 s. The residual shift from the landing is read just before the Move. Observer
// only: shots whose first strike is the soldier's own wall within 3 m of the muzzle (wallShots), and at 2 Hz in a
// held neutral kneel the lean opportunities against the opponent's actual position (see the poll loop).
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _saved = [bcombat_degradation_distance, bcombat_owner_log_size, missionNamespace getVariable ["bcombat_allow_lean", false]];
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_owner_log_size = 192;
bcombat_allow_lean = true;
private _scenarios = [
	["lean_settled", 40, 9, [["right225",2.25],["right235",2.35],["right245",2.45],["right200",2.0],["left235",-2.35],["left200",-2.0],["right235Duel",2.35,true],["left235Duel",-2.35,true],["right200Duel",2.0,true]]],
	// [..., removal time, seconds the wall stands before the permission to fire].
	["lean_settled_lead", 40, 9, [["right225",2.25],["right235",2.35],["right245",2.45],["right200",2.0],["left235",-2.35],["left200",-2.0],["right235Duel",2.35,true],["left235Duel",-2.35,true],["right200Duel",2.0,true]], 27, 2],
	["lean_encounter", 43, 9, [["inner",2.15],["near",3.5],["left",-2.15],["deep",0],["outerRight",2.5],["outerLeft",-2.5],["innerDuel",2.15,true],["leftDuel",-2.15,true],["nearDuel",3.5,true]]],
	// [role, x, duel, depth]. The opponent walks from 42 m to the soldier's side of centre to 6 m beyond it.
	["lean_crossing", 90, 9, [["rDeep",1.1,false,-1.9],["r150",1.5,false,-1.9],["r170Near",1.7,false,-1.2],["r190",1.9,false,-1.9],["r235",2.35,false,-1.9],["l150",-1.5,false,-1.9],["l235",-2.35,false,-1.9],["r190Duel",1.9,true,-1.9],["l150Duel",-1.5,true,-1.9]], 82]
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
	_x params ["_name","_window","_n","_roles",["_removeAt",27],["_lead",0]];
	if !([_name] call BCB_runScenario) then { continue };
	private _crossing = _name == "lean_crossing";
	private _settled = _name in ["lean_settled","lean_settled_lead"] || _crossing;
	private _sides = bcombat_allowed_sides;
	if (_crossing) then { bcombat_allowed_sides = [west]; };
	call BCB_beginIsolationCheck;
	private _men = [];
	private _objects = [];
	private _lanes = [];
	{
		_x params ["_role","_x0",["_opposed",false],["_depth",-1.9]];
		private _id = _forEachIndex;
		private _base = [1150 + 3050 * (_id mod 3),1150 + 3050 * floor (_id/3),0];
		private _start = _base vectorAdd [_x0,[-6.38,_depth] select _settled,0];
		private _u = [west,_start] call BCT_spawnUnit;
		private _side = [1,-1] select (_x0 < 0);
		private _from = _base vectorAdd ([[0,75,0],[42 * _side,40,0]] select _crossing);
		private _e = [east,_from] call BCT_spawnUnit;
		{
			[_x] call BCB_prepPassive;
			_x disableAI "PATH";
			[_x,_id] call BCB_watchTrialUnit;
			_men pushBack _x;
		} forEach [_u,_e];
		_u setPosATL _start;
		_u setDir 0;
		_e setPosATL _from;
		_e setDir 180;
		_e setUnitPos "UP";
		if (_crossing) then {
			private _wall = createVehicle ["Land_CncWall4_F",_base,[],0,"CAN_COLLIDE"];
			_wall setDir 0;
			_wall setPosATL _base;
			_objects pushBack _wall;
			// Upright at a walk, not the tactical pace of COMBAT, and no stop or hide under fire.
			(group _e) setBehaviour "AWARE";
			{ _e disableAI _x } forEach ["FSM", "COVER", "SUPPRESSION"];
			_e enableAI "PATH";
			_e forceSpeed 1.6;
			_e setVariable ["BCB_leanPath",[_from,_base vectorAdd [-6 * _side,40,0]]];
		};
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
	if (_lead > 0) then {
		{
			private _wall = createVehicle ["Land_CncWall4_F",_x select 2,[],0,"CAN_COLLIDE"];
			_wall setDir 0;
			_wall setPosATL (_x select 2);
			_objects pushBack _wall;
		} forEach _lanes;
		sleep _lead;
	};
	private _zero = time;
	isNil {
		{
			_x params ["_u","_e","_base","_role","","_s"];
			private _id = _forEachIndex;
			_s set ["acquired",[0,1] select ([_u,_e,_u targetKnowledge _e] call BCB_leanFresh)];
			private _wall = objNull;
			if (_crossing || { _lead > 0 }) then {
				_wall = (nearestObjects [_base,["Land_CncWall4_F"],3]) select 0;
			} else {
				_wall = createVehicle ["Land_CncWall4_F",_base,[],0,"CAN_COLLIDE"];
				_wall setDir 0;
				_wall setPosATL _base;
				_objects pushBack _wall;
			};
			_x pushBack _wall;
			if (_settled) then {
				// The edge-fixture hold: an owned STOP on the spot, a live hold, and the spot itself not a cover candidate.
				private _epoch = ([group _u] call bcombat_fnc_group_halt_state) select 1;
				private _at = getPosATL _u;
				[_u,_at,"halt",_epoch] call bcombat_fnc_cover_begin;
				[_u,_u,_at,[]] call bcombat_fnc_cover_claim_move;
				[_u,"move",["STOP",_at]] call bcombat_fnc_owner_note_issued;
				[_u] call bcombat_fnc_cover_end_move;
				[_u,time + 4,time + (60 max (_window + 10)),4,_e] call bcombat_fnc_cover_hold_begin;
				[_u,_at,30] call bcombat_fnc_cover_blacklist_add;
			};
			_u setVariable ["BCB_lean",[_e,_wall,_s,_zero,_name,_id,[6,0] select _settled,_removeAt]];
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
				_bullet setVariable ["BCB_leanFrom",[_u,getPosASL _bullet]];
				_bullet addEventHandler ["HitPart",{
					params ["_bullet","_hit","","_pos"];
					(_bullet getVariable ["BCB_leanFrom",[]]) params [["_u",objNull],["_at",[]]];
					if (isNull _u) exitWith {};
					_bullet setVariable ["BCB_leanFrom",nil];
					(_u getVariable "BCB_lean") params ["","_wall","_s"];
					if (_hit == _wall && { _at distance2D _pos <= 3 }) then { _s set ["wallShots",1 + (_s getOrDefault ["wallShots",0])]; };
				}];
				diag_log format ["[lean shot] %1",_issue];
			}];
			_u setVariable ["BCB_leanBase",_base];
			_e addEventHandler ["HitPart",{
				(_this select 0) params ["","_from","_bullet"];
				(_bullet getVariable ["BCB_leanIssue",[objNull]]) params ["_u","_shot"];
				if (isNull _u || { _u != _from }) exitWith {};
				_bullet setVariable ["BCB_leanIssue",nil];
				_shot params ["","","_t","_body","_stop","_fresh"];
				(_u getVariable "BCB_lean") params ["","","_s","","","","_heldFrom","_removeAt"];
				private _held = _stop && { _t >= _heldFrom } && { _t < _removeAt };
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
			if (_crossing && { !isNull _e }) then {
				(_e getVariable "BCB_leanPath") params ["_out","_hide"];
				if (_t >= 4 && { !("walk" in _s) }) then { _s set ["walk",true]; _e doMove _hide; };
				if (_t >= 46 && { !("back" in _s) }) then { _s set ["back",true]; _e doMove _out; };
			};
			if (!isNull _e && { _t >= _removeAt }) then { deleteVehicle _e; };
			// After the last restore (the look ends with the opponent) and before the order.
			if (_t >= _removeAt + 0.95 && { !("shift" in _s) }) then {
				private _here = getPosATL _u vectorDiff _base;
				_s set ["shift",_here vectorDiff (_s getOrDefault ["landing",_here])];
			};
			private _goal = _base vectorAdd [0,-23,0];
			if (_t >= _removeAt + 1 && { !("gap" in _s) }) then {
				_s set ["gap",_u distance2D _goal];
				_u doMove _goal;
			};
			if ("gap" in _s && { !("obey" in _s) } && { (_s get "gap") - (_u distance2D _goal) >= 3 }) then { _s set ["obey",_t - (_removeAt + 1)]; };
			private _p = getPosATL _u vectorDiff _base;
			private _stop = [_u] call bcombat_fnc_cover_owns_stop;
			private _task = [_u] call bcombat_fnc_task_get_name;
			private _speed = vectorMagnitude velocity _u;
			private _anim = animationState _u;
			private _leaned = _anim find "aadj" == 0;
			if (_leaned && { _t >= _removeAt + 1 }) then { _s set ["orderLeaned",1]; };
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
					// Lean opportunities, observer only: a lean from this held neutral kneel would see the opponent's
					// actual position by the lean's own clearance and screening rules while the kneel does not (opp,
					// and runs of it: oppEpisodes). At those moments: a personal sighting young enough for a lean
					// (oppFresh) and a lean the mechanism itself offers against his estimate (oppEligible). eligible
					// counts that offer at every check, oppChecks the checks.
					if (_stop && { _anim == "amovpknlmstpsraswrfldnon" } && { _t - (_s getOrDefault ["oppAt",-1]) >= 0.5 }) then {
						_s set ["oppAt",_t];
						_s set ["oppChecks",1 + (_s getOrDefault ["oppChecks",0])];
						private _age = [_u,_raw] call bcombat_fnc_opening_age;
						([_u,[_raw,time] call bcombat_fnc_knowledge_from_raw] call bcombat_fnc_anchor_from_knowledge) params ["_known","_estimate"];
						private _offered = _known && { (([_u,_e,_estimate,"Middle",0,_age] call bcombat_fnc_cover_leans) select 0) isNotEqualTo [] };
						if (_offered) then { _s set ["eligible",1 + (_s getOrDefault ["eligible",0])]; };
						private _aim = aimPos _e;
						private _pose = "";
						if (([_u,"VIEW",_e] checkVisibility [eyePos _u,_aim]) <= bcombat_visibility_threshold) then {
							{
								([_u,_x] call bcombat_fnc_lean_projection) params ["_eye","_muzzle","_leanBody","_kneelBody"];
								if ([_u,_e,_aim,_eye,_muzzle] call bcombat_fnc_lean_clear
									&& { ([_u,_e,_aim,_leanBody] call bcombat_fnc_lean_screen) >= bcombat_lean_min_screen }
									&& { ([_u,_e,_aim,_kneelBody] call bcombat_fnc_lean_screen) >= bcombat_lean_min_screen }) exitWith { _pose = _x; };
							} forEach ["LeanR","LeanL"];
						};
						if (_pose == "") then { _s deleteAt "oppOn"; } else {
							if !("oppOn" in _s) then { _s set ["oppOn",true]; _s set ["oppEpisodes",1 + (_s getOrDefault ["oppEpisodes",0])]; };
							{
								_x params ["_metric","_count"];
								if (_count) then { _s set [_metric,1 + (_s getOrDefault [_metric,0])]; };
							} forEach [["opp",true],["oppFresh",_age >= 0 && { _age <= bcombat_lean_sight_age }],["oppEligible",_offered]];
							// [scenario, lane, t, pose, opening age, offered, the opponent's actual and the soldier's estimated
							// position, both relative to the wall]
							diag_log format ["[lean opp] %1",[_name,_id,_t,_pose,_age,_offered,(getPosATL _e) vectorDiff _base,
								if (_known) then { (ASLToATL _estimate) vectorDiff _base } else { [] }]];
						};
					};
				};
			};
			// The last fields: his facing, and his own knowledge of the opponent (personal, seconds since seen, error).
			private _knowledge = if (isNull _e) then { [] } else { (_u targetKnowledge _e) select [1,6] };
			diag_log format ["[lean poll] %1",[_name,_id,_role,_t,_p,stance _u,_body,_fresh,_speed,currentCommand _u,_stop,
				_task,_u getVariable ["bcombat_suppression_level",0],_u getVariable ["bcombat_initiative",[]],_anim,
				_u getVariable ["bcombat_peek_stance",""],[(getPosATL _e) vectorDiff _base,[]] select isNull _e,
				round getDir _u,_knowledge param [0,false],[-1,time - (_knowledge param [1,-1e6])] select ((_knowledge param [1,-1]) > 0),
				_knowledge param [4,-1]]];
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
			["struckLooks",["look","considered"] call _count],
			["struckLeans",{ _x select 1 == "lean" && { _x select 2 == "entered" } && { _x select 3 == "struck" } } count _entries],
			["edgeSteps",["edge","moving"] call _count],
			["responded",[0,1] select ("first" in _s)],["obeyed",[0,1] select ("obey" in _s)],
			["orderLeaned",_s getOrDefault ["orderLeaned",0]],["shiftX",_shift select 0],["shiftY",_shift select 1]];
		{ _pairs pushBack [_x,_s getOrDefault [_x,"na"]]; } forEach ["arrival","first","obey"];
		{ _pairs pushBack [_x,_s getOrDefault [_x,0]]; } forEach ["shots","leanShots","wallShots","links","heldLinks","protectedLinks","fullLinks","seenLinks","opposition","incoming",
			"oppChecks","opp","oppEpisodes","oppFresh","oppEligible","eligible"];
		{ _pairs pushBack [_x,(_s getOrDefault [_x,0]) / (_n max 1)]; } forEach ["full","partial","joint","usable","open","stillOpen","exposed","holding","leaned","seenLeaned","drift"];
		[_name,_forEachIndex,_pairs] call BCB_emit;
		diag_log format ["[lean journal] %1",[_name,_forEachIndex,_entries select { (_x select 1) in ["lean","edge","peek","look","cover"] }]];
	} forEach _lanes;
	[_men + _objects] call BCT_cleanup;
	[_name] call BCB_endIsolationCheck;
	bcombat_allowed_sides = _sides;
} forEach _scenarios;
BCB_leanScreen = nil;
BCB_leanFresh = nil;
bcombat_degradation_distance = _saved select 0;
bcombat_owner_log_size = _saved select 1;
bcombat_allow_lean = _saved select 2;
