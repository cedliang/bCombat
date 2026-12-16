// Independent reactions with a later mission challenge. All offsets are
// assignment times. No callback forces a particular start or separation.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
call compile preprocessFileLineNumbers "tests\cover_launch_helpers.sqf";
call compile preprocessFileLineNumbers "tests\cover_waypoint_helpers.sqf";
call compile preprocessFileLineNumbers "bench\launch_observe.sqf";
call compile preprocessFileLineNumbers "bench\return_watch.sqf";
private _saved = [bcombat_degradation_distance,bcombat_debug_enable,bcombat_allow_halt_cover,
	bcombat_allow_initiative,bcombat_allow_smoke_grenades,bcombat_danger_max_distance];
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_debug_enable = true;
private _scenarios = [
	["paired", 68, 9, ["first","repeat","late","once","partner","untouched","attached","spare","solo"]],
	["private", 68, 9, ["first","repeat","late","once","partner","untouched","attached","spare","solo"]],
	["window", 68, 9, ["first","first","first","repeat","repeat","repeat","once","late","spare"]],
	["overlap", 68, 9, ["repeat","repeat","repeat","repeat","repeat","repeat","lead","lead","lead"]],
	["alternatives", 68, 9, ["first","first","first","rapid","rapid","rapid","attached","individual","offpoint"]],
	["activity", 68, 9, ["rapid","rapid","rapid","rapid","rapid","rapid","rapid","rapid","rapid"]],
	["encounter", 85, 9, ["live","live","live","live","live","live","live","live","live"]]
];
private _wall = {
	params ["_where"];
	private _o = createVehicle ["Land_Stone_8m_F",_where,[],0,"CAN_COLLIDE"];
	_o setDir 0;
	_o setPosATL _where;
	_objects pushBack _o;
};
private _pass = {
	params ["_man","_v"];
	private _r = _man getVariable "CR_record";
	private _team = _r get "team";
	private _old = _man getVariable ["BCB_searches",0];
	private _before = _r get "admits";
	private _open = [_man,_v] call BCB_isExposed;
	private _alone = count formationMembers _man == 1;
	private _plan = [_man,waypointPosition [group _man,currentWaypoint group _man]] call BCT_routePlan;
	private _stamp = (_man getVariable ["bcombat_move_to_cover_checktime",-999]) - time;
	if (!_active) then { _man setVariable ["bcombat_suppression_level",100]; };
	[_man,_v,getPosATL _v,1] call bcombat_fnc_bullet_incoming;
	private _decision = _man getVariable ["bcombat_cover_decision",[]];
	private _fresh = (_decision param [0,-1]) == time;
	private _choice = if (_fresh) then { _decision param [1,""] } else { "" };
	private _why = if (_fresh) then { (_decision param [5,[]]) param [3,""] } else { "" };
	private _opener = ((_man getVariable ["bcombat_bullet_last_window",[]]) param [0,-1]) == time;
	[_man,"cue",[_open,_alone,_plan,_opener,_stamp,_fresh,_choice,_why,(_r get "admits") - _before,
		(_man getVariable ["BCB_searches",0]) - _old,[_team] call CR_roster]] call CR_event;
	if ((_r get "focus") == time) then {
		_r set ["cue",[_open,_alone,_plan,_opener,_fresh,_choice == "cover",(_r get "admits") > _before,_why == "throttled"]];
	};
};
{
	_x params ["_name","_window","_n","_roles"];
	if !([_name] call BCB_runScenario) then { continue };
	private _live = _name == "encounter";
	private _active = _live || _name == "activity";
	private _windowTest = _name == "window";
	private _smoke = _name == "alternatives" || _live;
	bcombat_allow_halt_cover = _live && (_saved select 2);
	bcombat_allow_initiative = _live && (_saved select 3);
	bcombat_allow_smoke_grenades = _smoke;
	private _teams = [];
	private _people = [];
	private _objects = [];
	call BCB_beginIsolationCheck;
	call CR_watch;
	{
		private _id = _forEachIndex;
		private _role = _x;
		private _base = [920 + 3100 * (_id mod 3), 780 + 3100 * floor (_id / 3) + 450 * (parseNumber _live - parseNumber (_name == "alternatives")),0];
		private _g = createGroup [west,true];
		private _team = [];
		private _size = switch (_role) do { case "solo": {1}; case "spare": {3}; default {2}; };
		{
			private _man = _g createUnit ["B_Soldier_F",_base vectorAdd _x,[],0,"NONE"];
			[_man,_id] call BCB_watchTrialUnit;
			_man allowDamage false;
			_man allowFleeing 0;
			_man setDir 0;
			if (!_active) then { [_man] call BCB_prepPassive; _man setUnitPos "UP"; };
			_team pushBack _man;
		} forEach ([[0,0,0],[5,-5,0],[-5,-5,0]] select [0,_size]);
		_g setBehaviour "AWARE";
		_g setCombatMode (["BLUE","YELLOW"] select _active);
		private _u = _team select 0;
		private _v = [east,_base vectorAdd [0,165,0]] call BCT_spawnUnit;
		[_v,_id] call BCB_watchTrialUnit;
		if (_live) then {
			_v allowDamage false;
			_v allowFleeing 0;
			_v disableAI "PATH";
			group _v setBehaviour "COMBAT";
			group _v setCombatMode "YELLOW";
			{ [_base vectorAdd _x] call _wall; } forEach [[-11,6,0],[13,3,0],[10,35,0],[-10,50,0]];
		} else {
			[_v] call BCB_prepUnarmed;
			_v disableAI "ALL";
		};
		{ [_x,_team,_v] call CR_init; } forEach _team;
		_v setDir 180;
		_people append (_team + [_v]);
		private _north = _base vectorAdd [0,440,0];
		private _turn = _base vectorAdd [-390,105,0];
		private _goal = if (_role == "offpoint") then { _north vectorAdd [40,0,0] } else { _north };
		private _point = _name == "private" || { _name == "activity" && { _id >= 6 } } || { _windowTest && { _id in [2,5] } };
		private _keep = _point || { _role in ["individual","offpoint"] };
		private _state = createHashMapFromArray [["due",if (_role == "late") then {18} else {[4.5,1.65] select (_windowTest || _name == "overlap")}],["index",0]];
		_teams pushBack [_team,_v,_role,_north,_turn,_goal,_keep,_state];
	} forEach _roles;
	{ [[_x] call BCT_waitUnitInit,"actor initialized"] call BCT_assertTrue; } forEach _people;
	{
		_x params ["_team","_v","","_north"];
		if (!_live) then { (_team select 0) reveal [_v,4]; };
		group (_team select 0) addWaypoint [_north,0];
	} forEach _teams;
	if (!_live) then {
		[[{ _teams findIf { !([_x select 0 select 0,_x select 3] call BCT_routePlan) } < 0 },6,0.1] call BCT_waitUntil,"initial MOVE"] call BCT_assertTrue;
		{
			_x params ["_team","","_role","","","_goal","_keep"];
			if (_keep && { !(_role in ["individual","offpoint"]) }) then { _team doMove _goal; };
			if (_role in ["individual","offpoint"]) then { (_team select 0) doMove _goal; };
			if (_smoke) then { (_team select 0) addMagazine "SmokeShell"; (_team select 0) selectThrowable "SmokeShell"; };
		} forEach _teams;
		sleep 4;
	};
	private _start = time;
	isNil {
		_start = time;
		{
			_x params ["_team","_v","_role","_north","_turn","_goal","_keep","_st"];
			private _u = _team select 0;
			[_u,"start",[_name,_role,_start,_north,_turn,_goal,_keep,[_team] call CR_roster]] call CR_event;
			{ (_x getVariable "CR_record") set ["focus",_start]; } forEach _team;
			if (_live) then { continue };
			if (_active) then { _u setVariable ["bcombat_suppression_level",20]; };
			private _early = _role in ["repeat","once","lead"];
			if (_role != "once") then { (_u getVariable "CR_record") set ["focus",-1]; };
			if (_early) then { [(getPosATL _u) vectorAdd [-12,0,0]] call _wall; };
			if (_role == "lead") then { [_u,_v] call _pass; };
			if !(_role in ["attached","solo","untouched","individual","offpoint"]) then {
				private _p = _team select 1;
				[(getPosATL _p) vectorAdd [[12,15.5] select _windowTest,0,0]] call _wall;
				if (_active) then { _p setVariable ["bcombat_suppression_level",55]; };
				[_p,_v] call _pass;
			};
			if (_early && { _role != "lead" }) then { [_u,_v] call _pass; };
		} forEach _teams;
	};
	private _prev = _start;
	private _stop = [30,35] select _live;
	private _edit = [42,58] select _live;
	private _tick = -1;
	waitUntil {
		sleep 0.1;
		private _now = time;
		private _t = _now - _start;
		private _sample = _t >= _tick;
		if (_sample) then { _tick = _t + 1; };
		_people call BCB_sampleTrialTargets;
		{
			_x params ["_team","_v","_role","_north","_turn","_goal","_keep","_st"];
			private _u = _team select 0;
			private _r = _u getVariable "CR_record";
			private _p = _team param [1,objNull];
			if (!isNull _p) then {
				private _attached = formLeader _p == _u && { formationLeader _p == _u };
				if (!_attached && { !isNil { _p getVariable "BCB_issues" } }) then { _r set ["separated",1]; };
				if (_attached && { (_r get "separated") == 1 }) then { _r set ["rejoined",1]; };
			};
			if (_sample) then { [_u,"sample",[[_team] call CR_roster,_team apply { [_x] call CR_free }]] call CR_event; };
			private _index = _st get "index";
			if (!_live && { _t >= (_st get "due") + 0.65 * _index } && { _index < ([1,9] select (_role == "rapid")) }) then {
				isNil {
					_st set ["index",_index + 1];
					if (_index == 0) then {
						_st set ["during",[_r get "separated",_r get "rejoined",count formationMembers _u]];
						if (_role != "once") then { _r set ["focus",time]; };
						if !(_role in ["once","untouched","partner"]) then { [(getPosATL _u) vectorAdd [-10,3,0]] call _wall; };
					};
					if !(_role in ["once","untouched","partner"]) then { [_u,_v] call _pass; };
				};
			};
			if (_t < _stop) then {
				{ [_x,_v,_now - _prev,[12,_stop] select _live] call CR_sample; } forEach _team;
			} else {
				if (!isNull _v) then {
					deleteVehicle _v;
				};
			};
			if (_t >= _edit && { !("from" in _st) }) then {
				_st set ["from",_team apply {getPosATL _x}];
				_st set ["free",_team apply {[_x] call CR_free}];
				[_u,"edit",[[_team] call CR_roster,_st get "free"]] call CR_event;
				[group _u,currentWaypoint group _u] setWaypointPosition [_turn,0];
			};
		} forEach _teams;
		_prev = _now;
		_t >= _edit + 20
	};
	call CR_restore;
	{
		private _id = _forEachIndex;
		_x params ["_team","","_role","_north","_turn","_goal","_keep","_st"];
		private _u = _team select 0;
		private _r = _u getVariable "CR_record";
		private _expected = [_turn,_goal] select _keep;
		private _plan = [_u,_expected] call BCT_routePlan;
		private _gains = _team apply {
			private _aim = if (_x != _u && { _role in ["individual","offpoint"] }) then { _turn } else { _expected };
			(((_st get "from") select (_team find _x)) distance2D _aim) - (_x distance2D _aim)
		};
		private _roster = [_team] call CR_roster;
		private _attached = (_team findIf { formLeader _x != _u || { formationLeader _x != _u } }) < 0;
		private _metrics = [["role",_role],["point",parseNumber _keep],["members",count _team],["gain",_gains select 0],["least",selectMin _gains],
			["plan",parseNumber _plan],["obeyed",parseNumber (_plan && { (_gains select 0) > 10 })],
			["north",parseNumber ([_u,_goal] call BCT_routePlan)],["west",parseNumber ([_u,_turn] call BCT_routePlan)],
			["together",parseNumber _attached],["clear",parseNumber (!(false in (_st get "free")))],
			["clean",parseNumber (_team findIf { !([_x] call CR_free) } < 0)]];
		private _cue = _r getOrDefault ["cue",[]];
		{ _metrics pushBack [_x,if (_cue isEqualTo []) then {"na"} else {parseNumber (_cue select _forEachIndex)}]; }
			forEach ["open","alone","aligned","opener","fresh","cover","admitted","throttled"];
		private _during = _st getOrDefault ["during",[]];
		{ _metrics pushBack [_x,_during param [_forEachIndex,"na"]]; } forEach ["left","back","membersAt"];
		{
			private _man = _x;
			private _j = _forEachIndex;
			private _m = _man getVariable "CR_record";
			private _issues = _man getVariable ["BCB_issues",[]];
			private _events = _m get "events";
			private _releases = _events select { (_x select 2) == "owner" && { (_x select 3 select [0,2]) isEqualTo ["cover","released"] } };
			private _replay = _releases findIf { (_x select 3 param [2,""]) == "doMove prior move" } >= 0;
			private _changed = _events findIf { (_x select 2) == "owner" && { (_x select 3 param [3,""]) == "waypoint return changed" } } >= 0;
			private _focused = _issues select { (_x select 1) >= (_m get "focus") && { (_m get "focus") >= 0 } };
			private _counts = ["focus","safe","screen","deny","approach","shots","smoke","screenShots","afterShots","isolated","linked","chosen",
				"excluded","admits","displaced","cut","separated","rejoined","heldTime","visibleTime"] apply { [_x,_m get _x] };
			_counts append [["react",{(_x select 2) == "react"} count _events],["decisions",{(_x select 2) == "choice"} count _events],
				["searches",_man getVariable ["BCB_searches",0]],["starts",count _issues],["issued",count _focused],
				["replay",parseNumber _replay],["veto",parseNumber _changed]];
			[_man,"end",[_roster select _j,_gains select _j,[_man] call CR_free,_counts,
				!isNil { _man getVariable "bcombat_stance" },[_man] call bcombat_fnc_suppression_is_active]] call CR_event;
			{ [_man,"issue",_x] call CR_event; } forEach _issues;
			{ diag_log format ["[RETURN] %1",[_name,_id,_j,_forEachIndex,_x]]; } forEach _events;
			if (_j == 0) then { _metrics append _counts; };
			if (_j == 1) then {
				_metrics append [["pSafe",_m get "safe"],["pGain",_gains select 1],["pStarts",count _issues],["pShots",_m get "shots"]];
			};
			[local _man && { local group _man } && { alive _man },"local surviving subject"] call BCT_assertTrue;
			_man setVariable ["CR_record",nil];
		} forEach _team;
		if (count _team == 1) then { _metrics append [["pSafe","na"],["pGain","na"],["pStarts","na"],["pShots","na"]]; };
		[_name,_id,_metrics] call BCB_emit;
	} forEach _teams;
	[_name] call BCB_endIsolationCheck;
	[_people + _objects] call BCT_cleanup;
} forEach _scenarios;
bcombat_degradation_distance = _saved select 0;
bcombat_debug_enable = _saved select 1;
bcombat_allow_halt_cover = _saved select 2;
bcombat_allow_initiative = _saved select 3;
bcombat_allow_smoke_grenades = _saved select 4;
bcombat_danger_max_distance = _saved select 5;
