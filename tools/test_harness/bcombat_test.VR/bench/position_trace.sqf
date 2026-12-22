// Mission-only observer. Keep world truth outside the addon. All timing
// includes observation overhead and is quantised by diag_tickTime.
BCB_positionBegin = {
	BCB_positionClaim = bcombat_fnc_cover_claim_move;
	bcombat_fnc_cover_claim_move = {
		_this call BCB_positionClaim;
		_this params ["_u","","_pos"];
		private _id = _u getVariable ["BCB_position",[]];
		if (_id isNotEqualTo []) then {
			diag_log format ["[angle claim] %1",[_id,time - (_id select 3),[_u,"trigger",""] call bcombat_fnc_cover_field,getPosATL _u,_pos]];
		};
	};
	BCB_positionMoves = bcombat_fnc_position_moves;
	bcombat_fnc_position_moves = {
		private _t = diag_tickTime;
		private _list = _this select 5;
		private _n = count _list;
		_this call BCB_positionMoves;
		private _ms = 1000 * (diag_tickTime - _t);
		private _u = _this select 0;
		private _id = _u getVariable ["BCB_position",[]];
		if (_id isNotEqualTo []) then {
			diag_log format ["[angle search] %1",[_id,time - (_id select 3),_this select 3,count _list - _n,_ms,_this param [6,[]]]];
		};
	};
	BCB_positionOwner = bcombat_fnc_owner_log;
	bcombat_fnc_owner_log = {
		_this call BCB_positionOwner;
		private _u = _this select 0;
		private _id = _u getVariable ["BCB_position",[]];
		if (_id isNotEqualTo []) then {
			private _last = (_u getVariable "bcombat_owner_log") select -1;
			diag_log format ["[angle event] %1",[_id,time - (_id select 3),_last select [1]]];
		};
	};
	if (!isNil "bcombat_fnc_voluntary_commit") then {
		BCB_positionChoose = bcombat_fnc_voluntary_commit;
		bcombat_fnc_voluntary_commit = {
			_this params ["_s","_choice"];
			private _out = _this call BCB_positionChoose;
			private _u = _s get "unit";
			private _id = _u getVariable ["BCB_position",[]];
			if (_id isNotEqualTo []) then {
				private _meta = if (_choice select 0 == "position") then { (_choice select 2) select 3 } else { createHashMap };
				diag_log format ["[angle choice] %1",[_id,time - (_id select 3),_s get "held",_s get "seen",_s get "level",
					(_s get "options") apply { _x select [0,2] },_choice select 0,_out,_meta getOrDefault ["projection",[]],_s get "source"]];
			};
			_out
		};
	};
};

BCB_positionEnd = {
	bcombat_fnc_cover_claim_move = BCB_positionClaim;
	BCB_positionClaim = nil;
	bcombat_fnc_owner_log = BCB_positionOwner;
	bcombat_fnc_position_moves = BCB_positionMoves;
	if (!isNil "BCB_positionChoose") then {
		bcombat_fnc_voluntary_commit = BCB_positionChoose;
		BCB_positionChoose = nil;
	};
	BCB_positionMoves = nil;
	BCB_positionOwner = nil;
};

BCB_positionSample = {
	params ["_u","_others","_base","_idle","_exposed"];
	private _id = _u getVariable "BCB_position";
	private _enemy = _u findNearestEnemy _u;
	private _personal = false;
	private _view = false;
	private _screen = -1;
	private _age = -1;
	if (!isNull _enemy && { _enemy in _others }) then {
		private _k = _u targetKnowledge _enemy;
		_age = if (_k select 2 > 0) then { time - (_k select 2) } else { -1 };
		_personal = _k select 1 && { _age >= 0 && { _age < 30 } } && { (_k select 5) <= 2 && { !(_k select 7) } };
		_view = _personal && { _age <= 1 && { ([_u,"VIEW",_enemy] checkVisibility [eyePos _u,aimPos _enemy]) > 0.5 } };
		_screen = {
			private _at = _u modelToWorldWorld (_u selectionPosition [_x,"HitPoints"]);
			(lineIntersectsSurfaces [eyePos _enemy,_at,_u,_enemy,true,1,"FIRE","GEOM"]) isNotEqualTo []
		} count ["pelvis","spine2","spine3"];
	};
	private _move = [_u] call bcombat_fnc_cover_target;
	if (_move isNotEqualTo []) then { _move = _move vectorDiff _base; };
	private _held = [_u] call bcombat_fnc_cover_at_hold;
	private _still = vectorMagnitude velocity _u < 0.5;
	private _level = _u getVariable ["bcombat_suppression_level",0];
	private _opportunity = _personal && { !_view } && { _still && { _level <= 25 } }
		&& { time - (_u getVariable ["bcombat_suppression_time",-1e6]) >= 2 }
		&& { time - (_u getVariable ["bcombat_fire_time",-1e6]) >= 2 }
		&& { !([_u] call bcombat_fnc_has_task) && { currentCommand _u in ["","STOP"] } };
	diag_log format ["[angle frame] %1",[_id,time - (_id select 3),(getPosATL _u) vectorDiff _base,_move,
		[_u,"trigger",""] call bcombat_fnc_cover_field,currentCommand _u,_held,_view,_screen,_exposed,stance _u,
		BCB_shots getOrDefault [netId _u,0],_age,_level,_idle,_personal,_opportunity,_u distance2D leader _u,damage _u]];
};

