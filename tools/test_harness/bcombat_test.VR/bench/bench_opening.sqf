// Ordinary opportunities after natural acquisition. No test reveal,
// forced destination or fake ATTACK. Each trial is one assigned rifleman.
// Observer truth and hit links stay in the fixture. No damage.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _saved = [bcombat_degradation_distance, bcombat_owner_log_size];
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_owner_log_size = 192;
private _scenarios = [
	["opening_hold", 40, 9, ["rise","short","lower","sealed","hidden","turn","pressure","move","higher"]],
	["opening_recovery", 40, 6, ["reopen","brief","late","lost","pressureGap","lowGap"]],
	["opening_attack", 40, 8, ["red","redWall","redMove","redFlank","stop","stopWall","stopMove","stopFlank"]]
];

BCB_openingBody = {
	params ["_u","_e","_wall"];
	private _from = eyePos _e;
	{
		private _at = _u modelToWorldWorld (_u selectionPosition [_x,"HitPoints"]);
		_wall in ((lineIntersectsSurfaces [_from,_at,_u,_e,true,1,"FIRE","GEOM"]) param [0,[]])
	} count ["pelvis","spine2","spine3"]
};
{
	_x params ["_name","_window","_trials","_roles"];
	if !([_name] call BCB_runScenario) then { continue };
	call BCB_beginIsolationCheck;
	private _red = _name == "opening_attack";
	private _lanes = [];
	private _men = [];
	private _objects = [];
	{
		private _id = _forEachIndex;
		private _base = [1150 + 3050 * (_id mod 3),1150 + 3050 * floor (_id / 3),0];
		private _start = _base vectorAdd [0,[-6.8,-2.25] select (_red && _id >= 4),0];
		private _leader = [west,_start vectorAdd [-5,0,0]] call BCT_spawnUnit;
		private _actor = _leader;
		private _group = group _actor;
		if (_red) then {
			_actor = _group createUnit ["B_Soldier_F",_start,[],0,"NONE"];
			_group createUnit ["B_Soldier_F",_start vectorAdd [6,0,0],[],0,"NONE"];
			_group selectLeader _leader;
		};
		private _e = [east,_base vectorAdd [0,75,0]] call BCT_spawnUnit;
		private _flank = objNull;
		if (_x in ["redFlank","stopFlank"]) then {
			_flank = [east,_base vectorAdd [75,5,0]] call BCT_spawnUnit;
			_flank setDir 270;
		};
		{
			if (isNull _x) then { continue };
			[_x] call BCB_prepPassive;
			_x disableAI "PATH";
			[_x,_id] call BCB_watchTrialUnit;
			_men pushBack _x;
		} forEach (units _group + [_e,_flank]);
		_actor setPosATL _start;
		_actor setDir 0;
		_e setPosATL (_base vectorAdd [0,75,0]);
		_e setDir 180;
		_e setUnitPos "UP";
		_lanes pushBack [_actor,_e,_base,_x,createHashMap,_flank];
	} forEach _roles;
	{ [[_x,8] call BCT_waitUnitInit,"opening actor initialised"] call BCT_assertTrue } forEach _men;
	sleep 8;
	private _zero = time;
	{
		_x params ["_u","_e","_base","_role","_s"];
		private _sealed = _role in ["sealed","redWall","stopWall"];
		private _z = switch (_role) do {
			case "lowGap": { -0.56 };
			case "lower": { -0.56 };
			case "higher": { -0.17 };
			default { -0.23 };
		};
		private _wall = createVehicle [["Land_HBarrier_3_F","Land_CncWall4_F"] select _sealed,_base,[],0,"CAN_COLLIDE"];
		_wall setDir 0;
		_wall setPosATL (_base vectorAdd [0,0,[_z,0] select _sealed]);
		_objects pushBack _wall;
		_x pushBack _wall;
		_u setVariable ["BCB_opening",[_e,_wall,_s,_zero,_name,_forEachIndex]];
		_u addEventHandler ["FiredMan",{
			params ["_u","_weapon","","","","","_bullet"];
			(_u getVariable "BCB_opening") params ["_e","_wall","_s","_zero","_name","_id"];
			if (_weapon != primaryWeapon _u || { isNull _e }) exitWith {};
			private _body = [_u,_e,_wall] call BCB_openingBody;
			_s set ["shots",1 + (_s getOrDefault ["shots",0])];
			_bullet setVariable ["BCB_openingIssue",[_u,_body,time - _zero,[_u] call bcombat_fnc_cover_owns_stop,currentCommand _u,
				"reopenedAt" in _s]];
			diag_log format ["[opening shot] %1",[_name,_id,time - _zero,_body]];
		}];
		_e addEventHandler ["HitPart",{
			(_this select 0) params ["","_from","_bullet"];
			(_bullet getVariable ["BCB_openingIssue",[objNull]]) params ["_u","_body","_t","_stop","_cmd","_reopened"];
			if (isNull _u || { _u != _from }) exitWith {};
			_bullet setVariable ["BCB_openingIssue",nil];
			(_u getVariable "BCB_opening") params ["","","_s","","_name","_id"];
			{
				if (_x != "") then { _s set [_x,1 + (_s getOrDefault [_x,0])]; };
			} forEach ["links",["","fullLinks"] select (_body == 3),["","protectedLinks"] select (_body >= 2),
				["","recoveredLinks"] select (_reopened && _stop && _body >= 2),
				["","earlyLinks"] select (_body >= 2 && _t < 11),["","heldLinks"] select _stop,["","attackLinks"] select (_cmd == "ATTACK")];
			if !("firstLink" in _s) then { _s set ["firstLink",_t]; };
			diag_log format ["[opening link] %1",[_name,_id,_t,_body]];
		}];
		// Second RED panel starts with an owned STOP as in test_cover_hold.
		// The engine alone can give ATTACK or displace the actor.
		if (_red && _forEachIndex >= 4) then {
			isNil {
				[_u,leader _u,getPosATL _u,[]] call bcombat_fnc_cover_claim_move;
				doStop _u;
				[_u,"move",["STOP",getPosATL _u]] call bcombat_fnc_owner_note_issued;
				[_u,time + 5,time + 30,5,_e] call bcombat_fnc_cover_hold_begin;
			};
		};
		private _mode = ["YELLOW","RED"] select _red;
		(group _u) setCombatMode _mode;
		_u setUnitCombatMode _mode;
		_u enableAI "PATH";
	} forEach _lanes;
	while { time - _zero < _window } do {
		private _t = time - _zero;
		_men call BCB_sampleTrialTargets;
		{
			_x params ["_u","_e","_base","_role","_s","_flank","_wall"];
			private _id = _forEachIndex;
			private _orderAt = [28,7] select (_role in ["move","redMove","stopMove"]);
			private _goal = _base vectorAdd [0,-26,0];
			if (_t >= _orderAt && { !("gap" in _s) }) then {
				_s set ["gap",_u distance2D _goal];
				_u doMove _goal;
			};
			if ("gap" in _s && { !("obey" in _s) } && { (_s get "gap") - (_u distance2D _goal) >= 3 }) then {
				_s set ["obey",_t - _orderAt];
			};
			private _end = switch (_role) do {
				case "short": { 11 };
				case "brief": { 19 };
				default { 25 };
			};
			if (_name == "opening_recovery" && { _t >= 4 } && { !("shutter" in _s) }) then {
				// A remote screen denies even a standing view. The near
				// barrier and all actual landing positions remain untouched.
				private _at = _base vectorAdd [0,57,0];
				private _screen = createVehicle ["Land_CncWall4_F",_at,[],0,"CAN_COLLIDE"];
				_screen setDir 0;
				_screen setPosATL _at;
				_objects pushBack _screen;
				_s set ["shutter",_screen];
				if (_role == "pressureGap") then { [_u,_e] call BCB_closePass; };
			};
			if (_name == "opening_recovery" && { _t >= ([12,15] select (_role == "late")) }
				&& { _role != "lost" && { !isNull (_s get "shutter") } }) then {
				deleteVehicle (_s get "shutter");
				_s set ["reopenedAt",_t];
			};
			if (!isNull _e && { _t >= _end }) then {
				deleteVehicle _e;
				if (!isNull _flank) then { deleteVehicle _flank; };
			};
			if (!isNull _e && { _t >= 4 } && { !("changed" in _s) }) then {
				_s set ["changed",true];
				if (_role == "hidden") then {
					private _at = _base vectorAdd [18,70,0];
					private _screen = createVehicle ["Land_CncWall4_F",_at,[],0,"CAN_COLLIDE"];
					_screen setDir 0;
					_screen setPosATL _at;
					_objects pushBack _screen;
					_e setPosATL (_base vectorAdd [19,75,0]);
				};
				if (_role == "pressure") then { [_u,_e] call BCB_closePass; };
			};
			if (!isNull _e && { _t >= 11 } && { !("renewed" in _s) }) then {
				_s set ["renewed",true];
				if (_role == "turn") then { _e setPosATL (_base vectorAdd [-32,60,0]); };
				if (_role == "pressure") then {
					[_u,_e] call BCB_closePass;
					(group _e) setCombatMode "YELLOW";
					_e setUnitCombatMode "YELLOW";
				};
				if (!isNull _flank) then {
					(group _flank) setCombatMode "YELLOW";
					_flank setUnitCombatMode "YELLOW";
				};
			};
			private _hold = [_u] call bcombat_fnc_cover_hold;
			private _stop = (_hold param [3,-1]) > 0 && { [_u] call bcombat_fnc_cover_owns_stop };
			private _cmd = currentCommand _u;
			private _peek = _u getVariable ["bcombat_peek_stance",""];
			private _p = getPosATL _u vectorDiff _base;
			private _body = -1;
			private _fresh = false;
			private _raw = [];
			private _point = [];
			private _speed = vectorMagnitude velocity _u;
			private _stance = stance _u;
			private _fire = _u getVariable "bcombat_fire_state";
			private _look = !isNil "_fire" && { "opening" in _fire };
			private _direct = !isNil "_fire" && { _fire getOrDefault ["directActive",false] };
			if (!isNull _e) then {
				_body = [_u,_e,_wall] call BCB_openingBody;
				_raw = _u targetKnowledge _e;
				_point = (_raw select 6) vectorDiff (ATLToASL _base);
				private _view = [_u,"VIEW",_e];
				_fresh = ([_u,_raw,time] call bcombat_fnc_sight_fix) isNotEqualTo []
					&& { (_raw select 6) distance2D _e < 2 }
					&& { _view checkVisibility [eyePos _u,eyePos _e] > 0.5 || { _view checkVisibility [eyePos _u,aimPos _e] > 0.5 } };
				if (_stop && { !("landing" in _s) }) then { _s set ["landing",_p]; _s set ["arrive",_t]; };
				if (_peek != "" && { !("offer" in _s) }) then { _s set ["offer",_t]; };
				if (_stop && _fresh && { !("sight" in _s) }) then { _s set ["sight",_t]; };
				if (_peek != "" && { (_s getOrDefault ["peek",""]) == "" }) then { _s set ["entry",_t]; };
				if (_peek != "" && _stance == "STAND" && { !("riseDelay" in _s) }) then { _s set ["riseDelay",_t - (_s get "entry")]; };
				{
					_x params ["_k","_yes"];
					if (_yes) then { _s set [_k,1 + (_s getOrDefault [_k,0])]; };
				} forEach [
					["samples",true],["joint",_body == 3 && _fresh],["usable",_body >= 2 && _fresh],
					["full",_body == 3],["open",_body == 0],["stillOpen",_body == 0 && _speed < 0.3],
					["exposed",[_u,_e] call BCB_isExposed],["blind",_stop && !_fresh && (_raw select 1) && (_raw select 2) > 0 && time - (_raw select 2) < 10],
					["looking",_look],["attackLook",_look && _cmd == "ATTACK"],["direct",_direct],
					["attack",_cmd == "ATTACK"],["attackHold",_cmd == "ATTACK" && _stop],
					["drift",_stop && { _p distance2D (_s get "landing") > 3 }],["standing",_stance == "STAND"],
					["switches",_stance != (_s getOrDefault ["pose",_stance])],["entries",_peek != "" && (_s getOrDefault ["peek",""]) == ""]
				];
				_s set ["pose",_stance];
				_s set ["peek",_peek];
			};
			private _who = {
				if (isNull _this) exitWith { "-" };
				if (_this == _e) exitWith { "front" };
				if (_this == _flank) exitWith { "flank" };
				"other"
			};
			diag_log format ["[opening poll] %1",[_name,_id,_role,_t,_p,_stance,_peek,_body,_fresh,_speed,_cmd,_stop,
				(assignedTarget _u) call _who,(getAttackTarget _u) call _who,(_hold param [6,objNull]) call _who,
				([_u,_u findNearestEnemy _u] call bcombat_fnc_initiative_target) call _who,
				_u getVariable ["bcombat_suppression_level",0],[_u] call bcombat_fnc_task_get_name,_point,
				if (isNull _e) then { [] } else { getPosATL _e vectorDiff _base },_u getVariable ["bcombat_initiative",[]],
				(eyePos _u select 2) - (getPosASL _u select 2),_raw param [2,-1],time,_look,_direct]];
		} forEach _lanes;
		sleep 0.1;
	};
	{
		_x params ["_u","","","_role","_s"];
		private _n = _s getOrDefault ["samples",0];
		[_n > 0 && "gap" in _s,"all assignments observed"] call BCT_assertTrue;
		private _pairs = [["role",_role],["samples",_n],["progress",(_s get "gap") - (_u distance2D ((_x select 2) vectorAdd [0,-26,0]))],
			["claimed",[0,1] select ([_u,"move"] call bcombat_fnc_owner_holds)],["stopEnd",[0,1] select (currentCommand _u == "STOP")],["leak",[0,1] select (!isNil { _u getVariable "bcombat_peek_stance" })]];
		{ _pairs pushBack [_x,_s getOrDefault [_x,"na"]]; } forEach ["arrive","offer","riseDelay","sight","firstLink","obey"];
		{ _pairs pushBack [_x,_s getOrDefault [_x,0]]; } forEach ["switches","entries","shots","links","fullLinks","protectedLinks","recoveredLinks","earlyLinks","heldLinks","attackLinks"];
		{ _pairs pushBack [_x,(_s getOrDefault [_x,0]) / (_n max 1)]; } forEach ["joint","usable","full","open","stillOpen","exposed","blind","attack","attackHold","drift","standing","looking","attackLook","direct"];
		[_name,_forEachIndex,_pairs] call BCB_emit;
		diag_log format ["[opening journal] %1",[_name,_forEachIndex,[_u] call BCT_ownerEntries]];
	} forEach _lanes;
	[_men + _objects] call BCT_cleanup;
	[_name] call BCB_endIsolationCheck;
} forEach _scenarios;
BCB_openingBody = nil;
bcombat_degradation_distance = _saved select 0;
bcombat_owner_log_size = _saved select 1;
