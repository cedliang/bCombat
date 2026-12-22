// Long wall cases add 25-31 m openings, an exposed shortcut,
// a free start, a second shutter, renewed passes and a reduced range.
// The open variant has no low receiving wall. Count issue events
// separately from claims because a snap belongs to the same journey.
// One rifleman per lane. Natural sight before the wall appears. No
// reveal or installed claim. Halt acquires the first wall in free lanes.
// The route lanes send an ordinary travel task towards that same wall.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
call compile preprocessFileLineNumbers "bench\position_trace.sqf";
private _saved = [bcombat_degradation_distance, bcombat_owner_log_size];
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_owner_log_size = 128;
if (!isNil "bcombat_fnc_position_moves") then {
	BCB_originalPositionMoves = bcombat_fnc_position_moves;
	bcombat_fnc_position_moves = {
		private _start = diag_tickTime;
		_this call BCB_originalPositionMoves;
		private _ms = 1000 * (diag_tickTime - _start);
		private _data = (_this select 0) getVariable ["BCB_fence", []];
		if (_data isNotEqualTo []) then {
			private _stats = _data select 0;
			_stats set ["searches", 1 + (_stats getOrDefault ["searches",0])];
			_stats set ["searchMs", _ms + (_stats getOrDefault ["searchMs",0])];
			_stats set ["maxMs", _ms max (_stats getOrDefault ["maxMs",0])];
		};
	};
};
private _scenarios = [
	["wall_yellow", 48, 9, "YELLOW"],
	["wall_red", 48, 9, "RED"],
	["wall_open", 48, 9, "YELLOW"],
	["wall_limited", 48, 9, "YELLOW"],
	["fence_yellow", 34, 9, "YELLOW"],
	["fence_red", 34, 9, "RED"],
	["fence_once", 34, 9, "YELLOW"],
	["fence_no_memory", 34, 9, "YELLOW"]
];
private _original = ["single", "second", "working", "sealed", "lost", "order", "route", "edit", "short"];
private _body = {
	params ["_u", "_e"];
	{
		private _at = _u modelToWorldWorld (_u selectionPosition [_x, "HitPoints"]);
		(lineIntersectsSurfaces [eyePos _e, _at, _u, _e, true, 1, "FIRE", "GEOM"]) isNotEqualTo []
	} count ["pelvis", "spine2", "spine3"]
};
{
	_x params ["_name", "_window", "_trials", "_mode"];
	if !([_name] call BCB_runScenario) then { continue };
	private _long = _name find "wall_" == 0;
	private _roles = if (_long) then {
		["shelter","shortcut","free","working","second","lost","order","edit","renew"]
	} else { _original };
	private _bare = _name == "wall_open";
	private _radii = +bcombat_cover_radius;
	if (_name == "wall_limited") then { bcombat_cover_radius = [12,0]; };
	private _limit = missionNamespace getVariable ["bcombat_position_limit", -1];
	private _memory = missionNamespace getVariable ["bcombat_position_memory", false];
	if (_limit >= 0) then {
		if (_name == "fence_once") then { bcombat_position_limit = 1; };
		if (_name == "fence_no_memory") then { bcombat_position_memory = false; };
	};
	call BCB_beginIsolationCheck;
	call BCB_positionBegin;
	private _lanes = [];
	private _men = [];
	private _objects = [];
	private _wall = {
		params ["_type", "_pos"];
		private _object = createVehicle [_type, _pos, [], 0, "CAN_COLLIDE"];
		_object setDir 0;
		_object setPosATL _pos;
		_objects pushBack _object;
		_object
	};
	{
		private _id = _forEachIndex;
		private _base = [1100 + 3050 * (_id mod 3),1100 + 3050 * floor (_id / 3),0];
		private _start = _base vectorAdd [0,[-5.5,-1.55] select (_x == "free"),0];
		private _u = [west, _start] call BCT_spawnUnit;
		private _e = [east, _base vectorAdd [0,75,0]] call BCT_spawnUnit;
		{
			[_x] call BCB_prepPassive;
			_x disableAI "PATH";
			[_x, _id] call BCB_watchTrialUnit;
			_men pushBack _x;
		} forEach [_u, _e];
		_u setDir 0;
		_u setPosATL _start;
		_e setDir 180;
		_e setUnitPos "UP";
		_e setPosATL (_base vectorAdd [0,75,0]);
		_lanes pushBack [_u, _e, _base, _x, createHashMap];
	} forEach _roles;
	{ [[_x, 8] call BCT_waitUnitInit, "fence unit initialised"] call BCT_assertTrue } forEach _men;
	sleep 7;
	{
		_x params ["_u", "_e", "_base", "_role", "_s"];
		private _working = _role == "working";
		private _a = [["Land_CncWall4_F","Land_HBarrier_3_F"] select _working, _base vectorAdd [0,0,[0,-0.54] select _working]] call _wall;
		_s set ["saw", parseNumber (([_u, _u targetKnowledge _e, time] call bcombat_fnc_sight_fix) isNotEqualTo [])];
		_s set ["wall", _a];
		if (_long && { !_working && { _role != "second" } }) then {
			{ ["Land_Stone_8m_F",_base vectorAdd [_x,0,0]] call _wall; } forEach [5.8,13.6,21.4];
			if (_bare) then {
				{ ["Land_Stone_8m_F",_base vectorAdd [_x,0,0]] call _wall; } forEach [-5.8,-13.6,-21.4,-29.2,-37];
			};
			if (_role == "free" && { !_bare }) then {
				["Land_Stone_8m_F",_base vectorAdd [-5.8,0,0]] call _wall;
				["Land_HBarrier_3_F",_base vectorAdd [30,-1,-0.23]] call _wall;
			};
		};
		_u enableAI "AUTOCOMBAT";
		_u enableAI "PATH";
		if (_role in ["route", "edit"]) then {
			private _wp = (group _u) addWaypoint [_base vectorAdd [0,-100,0],0];
			_wp setWaypointType "MOVE";
			(group _u) setCurrentWaypoint _wp;
			_s set ["wp", _wp];
		};
	} forEach _lanes;
	[{ _lanes findIf { "wp" in (_x select 4) && { currentCommand (_x select 0) != "MOVE" } } < 0 }, 1, 0.02] call BCT_waitUntil;
	private _zero = time;
	{
		_x params ["_u","_e","_base","_role","_s"];
		_s set ["zero",_zero];
		_u setVariable ["BCB_position",[_name,_role,0,_zero]];
		_s set ["label",[_name,_role]];
		_u setVariable ["BCB_fence", [_s, _e, _body]];
		_u addEventHandler ["FiredMan", {
			params ["_u", "_weapon", "", "", "", "", "_bullet"];
			if (_weapon != primaryWeapon _u) exitWith {};
			(_u getVariable "BCB_fence") params ["_s", "_e", "_body"];
			_s set ["shots", 1 + (_s getOrDefault ["shots",0])];
			private _view = ([_u,"VIEW",_e] checkVisibility [eyePos _u, aimPos _e]) > 0.5;
			_bullet setVariable ["BCB_fence", [_u, [_u, _e] call _body, _view, time, ([_u] call bcombat_fnc_cover_at_hold)]];
		}];
		_e addEventHandler ["HitPart", {
			(_this select 0) params ["", "_from", "_bullet"];
			(_bullet getVariable ["BCB_fence", [objNull]]) params ["_u", "_screen", "_view", "_time", "_held"];
			if (isNull _u || { _u != _from }) exitWith {};
			_bullet setVariable ["BCB_fence", nil];
			private _s = (_u getVariable "BCB_fence") select 0;
			_s set ["hits", 1 + (_s getOrDefault ["hits",0])];
			if (_view && _held) then {
				private _key = format ["hitView%1",_screen];
				_s set [_key, 1 + (_s getOrDefault [_key,0])];
			};
			diag_log format ["[fence hit] %1", [_s get "label", _time - (_s get "zero"), _screen, _view, _held]];
			if (_screen >= 2) then { _s set ["protectedHits", 1 + (_s getOrDefault ["protectedHits",0])]; };
		}];
		// Free lane uses the start of observation instead of an arrival.
		if (_role == "free") then { _s set ["first",0]; _s set ["cap",1e9]; };
		if ("wp" in _s) then {
			private _meta = createHashMapFromArray [["threatASL", ([_u, _e] call bcombat_fnc_get_threat_anchor) select 1]];
			private _cover = [_base vectorAdd [0,-1.45,0], _s get "wall", 2, _meta];
			[_u,"bcombat_fnc_task_move_to_cover",bcombat_task_prio_cover,[_cover,_e,"incoming fire"]] call bcombat_fnc_task_set;
		};
		(group _u) setCombatMode _mode;
		_u setUnitCombatMode _mode;
	} forEach _lanes;
	while { time - _zero < _window } do {
		private _t = time - _zero;
		_men call BCB_sampleTrialTargets;
		{
			_x params ["_u", "_e", "_base", "_role", "_s"];
			private _hold = [_u] call bcombat_fnc_cover_hold;
			private _held = count _hold >= 9;
			private _episode = [_u, "episode", createHashMap] call bcombat_fnc_cover_field;
			private _last = _episode getOrDefault ["last", []];
			if (_last isNotEqualTo [] && { _s getOrDefault ["last",-1] != (_last select 0) }) then {
				_s set ["last", _last select 0];
				_s set ["checks", 1 + (_s getOrDefault ["checks",0])];
				diag_log format ["[fence decision] %1", [_name, _role, _t, _last, _episode get "area"]];
			};
			if (_held && { !("first" in _s) }) then {
				_s set ["first", _t];
				_s set ["cap", _hold select 4];
				_s set ["return", parseNumber (([_u,"routeGroup",grpNull] call bcombat_fnc_cover_field) == group _u)];
				if (_role != "sealed" && { !_bare || { _role in ["second","working"] } }) then {
					private _offset = [5,-1,-0.23];
					if (_long && { _role != "second" }) then { _offset = [30,-1,-0.23]; };
					if (_role == "shortcut") then { ["Land_HBarrier_3_F",_base vectorAdd [-16,-1,-0.23]] call _wall; };
					if (_role == "short") then { _offset = [4.32,-1.2,-0.23]; };
					["Land_HBarrier_3_F", _base vectorAdd _offset] call _wall;
				};
				if (_role == "lost") then { _e setDamage 1; };
			};
			if (_held && { ([_u, "trigger",""] call bcombat_fnc_cover_field) == "position" }
				&& { (_hold select 1) isNotEqualTo (_s getOrDefault ["landing", []]) }) then {
				private _spot = _hold select 1;
				private _from = AGLToASL _spot;
				private _usable = {
					private _eye = _this vectorAdd [0,0,1.53];
					private _muzzle = _this vectorAdd [0,0,1.3];
					([_u,"VIEW",_e] checkVisibility [_eye,aimPos _e]) > 0.5
						&& { (lineIntersectsSurfaces [_muzzle,aimPos _e,_u,_e,true,1,"FIRE","GEOM"]) isEqualTo [] }
				};
				_s set ["landing", _spot];
				diag_log format ["[fence landing] %1", [_name, _role, _t, _spot vectorDiff _base, (getPosATL _u) vectorDiff _base,
					_u distance2D _spot, _from call _usable, (getPosASL _u) call _usable]];
			};
			if (_held && { (_hold select 4) > (_s get "cap") + 0.1 }) then { _s set ["laterCap", 1]; };
			if (_role == "second" && { _t >= 15 } && { !("closed" in _s) }) then {
				_s set ["closed", true];
				["Land_CncWall4_F", _base vectorAdd [5,2,0]] call _wall;
				["Land_HBarrier_3_F", _base vectorAdd [-5,-1,-0.23]] call _wall;
			};
			if (_long && { _role == "second" && { _t > 28 } } && { !("third" in _s) }) then {
				_s set ["third",true];
				["Land_CncWall4_F",_base vectorAdd [-5,2,0]] call _wall;
				["Land_HBarrier_3_F",_base vectorAdd [-11,-1,-0.23]] call _wall;
			};
			if (_role == "renew" && { _t > 8 && { _t < 11 } } && { _t > (_s getOrDefault ["pass",0]) + 0.6 }) then {
				_s set ["pass",_t];
				[_u,_e,getPosATL _e,2] call bcombat_fnc_bullet_incoming;
			};
			private _goal = _base vectorAdd [0,-100,0];
			if (_role in ["edit", "order"]) then {
				_goal = _base vectorAdd [-80,-10,0];
				if (!("order" in _s) && { _t >= 5.9 }) then {
					_s set ["order", _t];
					if (_role == "order") then { _u doMove _goal; } else { (_s get "wp") setWaypointPosition [_goal,0]; };
				};
			};
			if (_role in ["edit","order","route"] && { _t > 12 && { alive _e } }) then { _e setDamage 1; };
			private _plan = (expectedDestination _u) select 0;
			if (_role in ["edit","order","route"] && { _t >= 6 && { _plan distance2D _goal < 3 } }) then { _s set ["planned",1]; };
			private _p = (getPosATL _u) vectorDiff _base;
			private _moving = [_u] call bcombat_fnc_cover_target;
			if (_moving isNotEqualTo []) then { _moving = _moving vectorDiff _base; };
			private _raw = _u targetKnowledge _e;
			private _age = if ((_raw select 2) <= 0) then { 99 } else { time - (_raw select 2) };
			private _seeing = alive _e && { _age <= 1 && { _raw select 1 } }
				&& { ([_u,"VIEW",_e] checkVisibility [eyePos _u, aimPos _e]) > 0.5 };
			private _exposed = [_u,_e] call BCB_isExposed;
			private _screen = [_u,_e] call _body;
			private _still = vectorMagnitude velocity _u < 0.5;
			private _trigger = [_u, "trigger",""] call bcombat_fnc_cover_field;
			if (_long && { _moving isNotEqualTo [] && { abs (_moving select 0) > 12 } } && { !("aimX" in _s) }) then {
				_s set ["aimX",_moving select 0];
			};
			if (_long && { (_p select 0) > 24 }) then { _s set ["far",1]; };
			if (_seeing && { _screen >= 2 }) then { _s set ["screened",1]; };
			if ("first" in _s) then {
				{
					if (_x select 1) then { _s set [_x select 0, 1 + (_s getOrDefault [_x select 0,0])]; };
				} forEach [["samples",true], ["blind", !_seeing && _still], ["sight",_seeing],
					["screenSight",_seeing && _screen >= 2], ["exposed",_exposed],
					["crossExposed", _exposed && { _moving isNotEqualTo [] }], ["heldSight",_seeing && _held]];
				if (_seeing && { !("firstView" in _s) }) then { _s set ["firstView", _t - (_s get "first")]; };
				if (_role == "second" && { _t >= 15 } && _seeing) then { _s set ["recovered", 1]; };
			};
			diag_log format ["[fence frame] %1", [_name, _role, _t, _p, _moving, _trigger, currentCommand _u, _held, _seeing, _screen, _exposed,
				stance _u, _s getOrDefault ["shots",0], _s getOrDefault ["hits",0], _age, _raw select 5, _u getVariable ["bcombat_suppression_level",0], count _episode, _s getOrDefault ["order",-1], _plan vectorDiff _base, alive _e]];
			_s set ["gain", (_base distance2D _goal) - (_u distance2D _goal)];
		} forEach _lanes;
		sleep 0.25;
	};
	{
		_x params ["_u","","","_role","_s"];
		private _log = [_u] call BCT_ownerEntries;
		private _moves = _log select { _x select 3 == "position" };
		private _pairs = [["role", _role], ["issued", {_x select 2 == "moving"} count _moves],
			["landed", {_x select 2 == "holding"} count _moves], ["endStop", parseNumber (currentCommand _u == "STOP")]];
		{ _pairs pushBack [_x, _s getOrDefault [_x,0]]; } forEach ["screened","far","aimX","saw","checks","shots","hits","protectedHits","laterCap","gain","recovered","return","samples","planned","hitView0","hitView1","hitView2","hitView3","searches","searchMs","maxMs"];
		{ _pairs pushBack [_x, _s getOrDefault [_x,"na"]]; } forEach ["first","firstView"];
		{ _pairs pushBack [_x, (_s getOrDefault [_x,0]) / (1 max (_s getOrDefault ["samples",0]))]; } forEach ["blind","sight","screenSight","exposed","crossExposed","heldSight"];
		[_name,_forEachIndex,_pairs] call BCB_emit;
		diag_log format ["[fence journal] %1", [_name, _role, _log]];
	} forEach _lanes;
	if (_limit >= 0) then {
		bcombat_position_limit = _limit;
		bcombat_position_memory = _memory;
	};
	call BCB_positionEnd;
	bcombat_cover_radius = _radii;
	[_name] call BCB_endIsolationCheck;
	[_men + _objects] call BCT_cleanup;
} forEach _scenarios;
if (!isNil "BCB_originalPositionMoves") then {
	bcombat_fnc_position_moves = BCB_originalPositionMoves;
	BCB_originalPositionMoves = nil;
};
bcombat_degradation_distance = _saved select 0;
bcombat_owner_log_size = _saved select 1;
bcombat_player_positions_until = -1;
