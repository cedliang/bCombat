// Mission-only timing and identity links. No extra searches, orders or
// changes to the options. Hold seconds run from first hold_begin until
// release, replacement, death or the end of the action stretch.
CP_log = { diag_log text ("[PLACE] " + str _this); };
CP_settings = {
	["settings",bcombat_dev_body,bcombat_dev_cover,bcombat_cover_corner_worth,bcombat_cover_end_spots,
		bcombat_cover_corner_fire,bcombat_cover_corner_bonus,bcombat_cover_lane_bonus,bcombat_cover_corner_fire_share,
		bcombat_cover_corner_finalists,bcombat_corner_aim,bcombat_halt_squad_date,bcombat_halt_own] call CP_log;
};
CP_mark = {
	params ["_u","_mode","_ms","_looks","_meta"];
	["solve",time,_u getVariable ["BTF_uid",-1],_mode,_ms,_looks,
		_meta getOrDefault ["endSpot",false],_meta getOrDefault ["corner",""]] call CP_log;
};
CP_close = {
	private _h = CP_holds deleteAt _this;
	if (!isNil "_h") then { ["release",_h select 0,time] call CP_log; };
};
CP_current = {
	private _h = CP_holds get _this;
	if (isNil "_h") exitWith { 0 };
	if (!(([_h select 1] call bcombat_fnc_cover_hold) isEqualRef (_h select 2))) exitWith { 0 };
	_h select 0
};
CP_walk = {
	_this params ["_u","_last","_distance"];
	if (_last isEqualTo [] || { isNull _u }) exitWith {};
	private _pos = getPosASL _u;
	_this set [1,_pos];
	_this set [2,_distance + (_last distance2D _pos)];
};
CP_finish = {
	private _leg = CP_trips deleteAt _this;
	if (!isNil "_leg") then {
		_leg call CP_walk;
		["way",_this,(_leg select 1) isNotEqualTo [],_leg select 2] call CP_log;
	};
};
CP_frame = {
	if (!CP_live) exitWith {};
	{
		private _h = CP_holds get _x;
		if (!alive (_h select 1) || { (_x call CP_current) == 0 }) then { _x call CP_close; };
	} forEach keys CP_holds;
	{ _y call CP_walk; } forEach CP_trips;
};
CP_line = {
	_this params ["_tag","_id"];
	if (_tag == "DEF") exitWith { CP_live = true; ["start",time,BTF_t0] call CP_log; };
	if (!CP_live) exitWith {};
	if (_tag == "END") exitWith {
		CP_live = false;
		{ _x call CP_finish; } forEach keys CP_trips;
		{ _x call CP_close; } forEach keys CP_holds;
		["end",time,CP_count] call CP_log;
	};
	if (_tag == "CLOSE") exitWith { _id call CP_finish; };
	if (_tag == "LEG") exitWith {
		private _leg = CP_trips get _id;
		if (!isNil "_leg" && { _leg select 1 isEqualTo [] } && { _this select 4 != "taken over" }) then {
			_leg set [1,getPosASL (_leg select 0)];
		};
	};
	if (_tag != "OPEN") exitWith {};
	private _u = objectFromNetId (_this select 3);
	private _uid = _u getVariable ["BTF_uid",-1];
	private _how = _this select 5;
	if (_how in ["corner turn","corner seat"]) exitWith {
		["action",_id,_uid,_uid call CP_current] call CP_log;
	};
	// The voluntary comparison is still in scope on OPEN. A position
	// without a prior hold borrows the halt trigger for the journey.
	private _meta = createHashMap;
	if (_how == "halt" && { !isNil "_chosen" } && { _chosen isEqualType [] }) then {
		_how = _chosen select 0;
		_meta = _chosen select 2 select 3;
	};
	if (_how in ["incoming fire","hit","reconsider"] && { !isNil "_best" }
		&& { _best isEqualType [] && { _best param [0,""] == "cover" } }) then {
		_meta = _best select 2 select 3;
	};
	CP_trips set [_id,[_u,[],0]];
	["trip",_id,_uid,_how,_meta getOrDefault ["endSpot",false],_meta getOrDefault ["corner",""],
		_meta getOrDefault ["intent",""]] call CP_log;
};

TC_start = {
	call CP_settings;
	CP_live = false;
	CP_count = 0;
	CP_trips = createHashMap;
	CP_holds = createHashMap;
	CP_tap = ["bcombat_actionLine",{ isNil { _this call CP_line; }; }] call CBA_fnc_addEventHandler;
	CP_handler = addMissionEventHandler ["EachFrame",CP_frame];
	CP_find = bcombat_fnc_find_cover_pos;
	CP_choose = bcombat_fnc_cover_choose;
	CP_place = bcombat_fnc_corner_place;
	CP_consider = bcombat_fnc_corner_consider;
	CP_set = bcombat_fnc_corner_set;
	CP_end = bcombat_fnc_corner_end;
	CP_hit = bcombat_fnc_eh_hit;

	// Time the complete destination request at a halt. Under fire time
	// cover_choose when it really collected a pool, including admission
	// alternatives. Nest the look durations in the same row.
	bcombat_fnc_find_cover_pos = {
		private _cpLooks = [];
		private _cpStart = diag_tickTime;
		private _cpResult = _this call CP_find;
		private _cpMs = 1000 * (diag_tickTime - _cpStart);
		if (CP_live) then {
			private _cpMeta = if (isNil "_cpResult") then { createHashMap } else { _cpResult select 3 };
			[_this select 0,"halt",_cpMs,_cpLooks,_cpMeta] call CP_mark;
		};
		if (isNil "_cpResult") exitWith { nil };
		_cpResult
	};
	bcombat_fnc_cover_choose = {
		private _cpLooks = [];
		private _cpStart = diag_tickTime;
		private _cpResult = _this call CP_choose;
		private _cpMs = 1000 * (diag_tickTime - _cpStart);
		private _cpSituation = _this select 0;
		if (CP_live && { _cpSituation get "incoming" } && { (_cpSituation get "search") == "ready" }) then {
			private _cpBest = _cpResult select 0;
			private _cpMeta = if (_cpBest select 0 == "cover") then { _cpBest select 2 select 3 } else { createHashMap };
			[_cpSituation get "unit",_cpSituation get "intent",_cpMs,_cpLooks,_cpMeta] call CP_mark;
		};
		_cpResult
	};
	bcombat_fnc_corner_place = {
		private _cpAt = diag_tickTime;
		private _cpAnswer = _this call CP_place;
		if (!isNil "_cpLooks") then { _cpLooks pushBack [1000 * (diag_tickTime - _cpAt),_cpAnswer]; };
		_cpAnswer
	};
	// Called just once for a new hold, even a hold begun on Stay.
	bcombat_fnc_corner_consider = {
		if (CP_live) then {
			private _cpMan = _this select 0;
			private _cpUid = _cpMan getVariable ["BTF_uid",-1];
			_cpUid call CP_close;
			CP_count = CP_count + 1;
			CP_holds set [_cpUid,[CP_count,_cpMan,[_cpMan] call bcombat_fnc_cover_hold]];
			["hold",CP_count,_cpUid,time,(_cpMan getVariable ["bcombat_action",createHashMap]) getOrDefault ["id",""],
				[_cpMan,"trigger",""] call bcombat_fnc_cover_field] call CP_log;
		};
		_this call CP_consider
	};
	bcombat_fnc_corner_set = {
		if (CP_live) then {
			private _cpR = _this select 0;
			private _cpUid = (_cpR get "unit") getVariable ["BTF_uid",-1];
			["stage",_cpUid call CP_current,time,_this select 1,_cpR getOrDefault ["kind",""]] call CP_log;
		};
		_this call CP_set
	};
	bcombat_fnc_corner_end = {
		if (CP_live) then {
			private _cpR = _this select 0;
			private _cpUid = (_cpR get "unit") getVariable ["BTF_uid",-1];
			["stage",_cpUid call CP_current,time,"over",""] call CP_log;
		};
		_this call CP_end
	};
	// Observe before the hit reaction can replace a hold or a run. Include
	// lethal hits, which action_hit cannot see once the man is dead.
	bcombat_fnc_eh_hit = {
		if (CP_live && { !canSuspend } && { _this select 2 > 0.01 }) then {
			private _cpMan = _this select 0;
			private _cpUid = _cpMan getVariable ["BTF_uid",-1];
			private _cpId = (_cpMan getVariable ["bcombat_action",createHashMap]) getOrDefault ["id",""];
			private _cpLeg = CP_trips getOrDefault [_cpId,[]];
			private _cpRun = _cpLeg isNotEqualTo [] && { (_cpLeg select 1) isNotEqualTo [] };
			["hit",_cpUid,time,_cpUid call CP_current,["",_cpId] select _cpRun,alive _cpMan] call CP_log;
		};
		_this call CP_hit
	};
};
TC_stop = {
	removeMissionEventHandler ["EachFrame",CP_handler];
	["bcombat_actionLine",CP_tap] call CBA_fnc_removeEventHandler;
	bcombat_fnc_find_cover_pos = CP_find;
	bcombat_fnc_cover_choose = CP_choose;
	bcombat_fnc_corner_place = CP_place;
	bcombat_fnc_corner_consider = CP_consider;
	bcombat_fnc_corner_set = CP_set;
	bcombat_fnc_corner_end = CP_end;
	bcombat_fnc_eh_hit = CP_hit;
	call CP_settings;
};
