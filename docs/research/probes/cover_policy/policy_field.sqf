// Timed challenges. Treat the original roster as the denominator even
// after a mission change or a failure to obtain the intended opportunity.
private _teams = [];
private _people = [];
private _objects = [];
private _wall = {
	params ["_pos"];
	private _wallObj = createVehicle ["Land_Stone_8m_F",_pos,[],0,"CAN_COLLIDE"];
	_wallObj setDir 0;
	_wallObj setPosATL _pos;
	_objects pushBack _wallObj;
	_wallObj
};
private _pass = {
	params ["_u","_v"];
	[_u,"cue"] call CP_mark;
	_u setVariable ["bcombat_suppression_level",100];
	[_u,_v,getPosATL _v,1] call bcombat_fnc_bullet_incoming;
	[_u,"after"] call CP_mark;
};
private _delay = {
	params ["_member","_kind"];
	[_member,"paused"] call CP_mark;
	private _team = (_member getVariable "CR_record") get "team";
	private _u = _team select 0;
	if (_kind in ["lateMove","lateStop","lateLock","leave"]) then {
		sleep 0.03;
		if (local _u && { alive _u }) then {
			[_u,"intervene"] call CP_mark;
			switch (_kind) do {
				case "lateMove": { _u doMove (_u getVariable "CP_goal"); };
				case "lateStop": { doStop _u; };
				case "lateLock": { _u disableAI "PATH"; };
				case "leave": { [_u] call bcombat_fnc_task_clear; };
			};
		};
	};
	sleep ([0.10,0.58] select (_kind == "long"));
	if (alive _member && { local _member }) then { [_member,"resumed"] call CP_mark; };
};
private _changeObjective = {
	params ["_u","_kind"];
	private _g = group _u;
	private _old = [_g,currentWaypoint _g];
	private _next = _u getVariable "CP_next";
	[_u,"old"] call CP_mark;
	switch (_kind) do {
		case "advance": { _g setCurrentWaypoint [_g,2]; };
		case "replace"; case "delete": { deleteWaypoint _old; };
		default { _old setWaypointPosition [_next,0]; };
	};
	[_u,"revised",[_g call bcombat_fnc_group_get_waypoint,[_u] call CP_person]] call CR_event;
	if (_kind == "earlyTeam") then { (units _g) doMove _next; };
	if (_kind == "earlyPersonal") then { _u doMove _next; };
	if (_kind == "settled") then { sleep 0.2; };
};
call BCB_beginIsolationCheck;
call CR_watch;
CP_hopCheck = bcombat_fnc_hop_order_replaced;
bcombat_fnc_hop_order_replaced = {
	private _answer = _this call CP_hopCheck;
	if (_answer) then {
		_this params ["_actor","_hop"];
		private _r = _actor getVariable "CR_record";
		if (!isNil "_r") then {
			[_actor,"interrupted",[_hop get "preCmd",_hop get "preDest",_hop get "animAt",_hop get "braking",
				[_actor] call CP_person,[_r get "team"] call CR_roster]] call CR_event;
		};
	};
	_answer
};
private _sites = if (_town) then { call compile preprocessFileLineNumbers "bench\sites_town.sqf" } else { [] };
{
	private _id = _forEachIndex;
	private _role = _x;
	private _size = switch (_role) do {
		case "alone": {1}; case "spare"; case "trio": {3}; case "patrol"; case "six": {6}; default {2};
	};
	private _base = [920 + 3100 * (_id mod 3), 850 + 3100 * floor (_id / 3),0];
	private _opponent = _base vectorAdd [0,[165,270] select _second,0];
	if (_town) then {
		private _pair = (_sites select _id) select (parseNumber (_name == "streetsB"));
		_base = _pair select 0;
		_opponent = _pair select 1;
	};
	private _dir = _base getDir _opponent;
	private _g = createGroup [west,true];
	private _team = [];
	{
		private _p = _base vectorAdd _x;
		if (_town) then {
			private _i = _forEachIndex;
			_p = (_base getPos [3 * floor (_i / 2),_dir+180]) getPos [1.3,_dir + ([-90,90] select (_i mod 2))];
		};
		private _man = _g createUnit ["B_Soldier_F",_p,[],0,"NONE"];
		[_man,_id] call BCB_watchTrialUnit;
		_man allowDamage false;
		_man allowFleeing 0;
		_man setDir _dir;
		if (!_live) then { [_man] call BCB_prepPassive; _man setUnitPos "UP"; };
		_team pushBack _man;
	} forEach ([[0,0,0],[5,-5,0],[-5,-5,0],[10,-10,0],[-10,-10,0],[15,-15,0]] select [0,_size]);
	_g setBehaviour "AWARE";
	_g setCombatMode (["BLUE","YELLOW"] select _live);
	private _v = [east,_opponent] call BCT_spawnUnit;
	[_v,_id] call BCB_watchTrialUnit;
	_v setDir (_dir + 180);
	if (_live) then {
		_v allowDamage false;
		_v allowFleeing 0;
		_v disableAI "PATH";
		group _v setBehaviour "COMBAT";
		group _v setCombatMode "YELLOW";
		if (!_town) then {
			{ [_base vectorAdd _x] call _wall; } forEach [[-11,6,0],[13,3,0],[10,35,0],[-10,50,0]];
		};
	} else {
		[_v] call BCB_prepUnarmed;
		_v disableAI "ALL";
	};
	_people append (_team + [_v]);
	private _north = _base vectorAdd [0,510,0];
	private _turn = _base vectorAdd [-400,110,0];
	private _next = _base vectorAdd [-200,160,0];
	if (_role == "smoke" && { _id == 2 }) then { _next = _base vectorAdd [0,320,0]; };
	if (_town) then { _north = _base getPos [290,_dir]; _turn = _base getPos [190,_dir + 90]; };
	private _u = _team select 0;
	// A true individual point also leaves a separate group obligation.
	private _personal = _role in ["personal","offset","private","cross","lateMove","privateNow","earlyPersonal","matePrivate","mateOffset","oldPoint"];
	private _keep = _personal || _role in ["team","gain","teamNow","earlyTeam"];
	private _goal = if (_role in ["offset","mateOffset"]) then { _north vectorAdd [55,0,0] } else { _north };
	if (_role in ["privateNow","teamNow","earlyTeam","earlyPersonal"]) then { _goal = _next; };
	if (_role in ["cross","lateMove"]) then { _goal = _base vectorAdd [350,40,0]; };
	private _st = createHashMapFromArray [["personal",_personal],["keep",_keep],["next",_next],["base",_base]];
	_u setVariable ["CP_goal",_goal];
	_u setVariable ["CP_next",[_next,_north] select (_role == "gain")];
	_teams pushBack [_team,_v,_role,_north,_turn,_goal,_st];
} forEach _roles;
{ [[_x] call BCT_waitUnitInit,"policy actor initialized"] call BCT_assertTrue; } forEach _people;
{
	_x params ["_team","_v","_role","_north","","","_st"];
	private _u = _team select 0;
	if (!_live) then { _u reveal [_v,4]; };
	if (_name == "rivals") then { _u addMagazine "SmokeShell"; _u selectThrowable "SmokeShell"; };
	group _u addWaypoint [[_north,_st get "next"] select (_role == "gain"),0];
	if (_role in ["advance","replace"]) then { group _u addWaypoint [_st get "next",0]; };
} forEach _teams;
if (!_live) then {
	[[{ _teams findIf { !([_x select 0 select 0, waypointPosition [group (_x select 0 select 0),1]] call BCT_routePlan) } < 0 },
		6,0.1] call BCT_waitUntil,"leaders acquired initial objective"] call BCT_assertTrue;
	if (_revise) then {
		{
			_x params ["_team","","_role","_north"];
			if (_role in ["team","gain"]) then { _team doMove _north; };
			if (_role == "private") then { (_team select 0) doMove _north; };
		} forEach _teams;
	};
	sleep 4;
};
private _start = time;
isNil {
	_start = time;
	{
		_x params ["_team","_v","_role","_north","_turn","_goal","_st"];
		private _u = _team select 0;
		private _p = _team param [1,objNull];
		{ [_x,_team,_v,_start] call CP_setup; } forEach _team;
		[_u,"start",[_role,_north,_turn,_goal,_st get "keep",_st get "personal",[_team] call CR_roster]] call CR_event;
		if (_live) then { continue };
		private _first = !(_second || _revise || _inherit);
		private _leaderWall = [(getPosATL _u) vectorAdd [-12,0,0]] call _wall;
		_st set ["wall",_leaderWall];
		if (_role == "continue") then {
			private _nearby = (getPosATL _u) vectorAdd [6,3,0];
			_nearby set [2,0];
			_u setVariable ["CP_next",_nearby];
			[group _u,1] setWaypointStatements ["false",""];
		};
		if (_revise) then { _u setVariable ["BCT_launchCase",["ordinary",_role,_changeObjective]]; };
		if (_first && { !isNull _p }) then {
			[(getPosATL _p) vectorAdd [12,0,0]] call _wall;
			if (_name == "delayed") then {
				_p setVariable ["BCT_launchCase",["ordinary",_role,_delay]];
			};
		};
		if (_first && { _role == "partner" }) then { [_p,_v] call _pass; };
		if (_role in ["oldStop","oldPoint"]) then { doStop _u; } else { [_u,_v] call _pass; };
		_st set ["first",[_u] call bcombat_fnc_cover_target];
		if (_first && { !isNull _p } && { _role != "partner" }) then { [_p,_v] call _pass; };
	} forEach _teams;
};
waitUntil {
	sleep 0.10;
	private _now = time;
	private _elapsed = _now - _start;
	_people call BCB_sampleTrialTargets;
	{
		_x params ["_team","_v","_role","_north","_turn","_goal","_st"];
		private _u = _team select 0;
		private _p = _team param [1,objNull];
		private _g = group _u;
		if (_revise && { _elapsed >= 0.45 } && { !("challenge" in _st) }) then {
			_st set ["challenge",true];
			[_u,"intervene"] call CP_mark;
			private _spot = _st get "first";
			switch (_role) do {
				case "stop": { doStop _u; };
				case "lock": { _u disableAI "PATH"; };
				case "cross": { _u doMove _goal; };
				case "gone": { deleteVehicle _v; };
				case "twice": { [_g,currentWaypoint _g] setWaypointPosition [_north,0]; };
				case "newer": { [_u,_v,getPosATL _v,1] call bcombat_fnc_bullet_incoming; };
				case "busy": {
					if (_spot isNotEqualTo []) then { [_p,_spot,4] call bcombat_fnc_cover_blacklist_add; };
				};
				case "occupied": {
					if (_spot isNotEqualTo []) then {
						private _other = [west,_spot] call BCT_spawnUnit;
						[_other,_forEachIndex] call BCB_watchTrialUnit;
						_other disableAI "ALL";
						_other setPosATL _spot;
						_people pushBack _other;
					};
				};
				case "another": {
					_u setVariable ["CP_next",_north];
					_u setVariable ["BCT_launchCase",["ordinary","revised",_changeObjective]];
				};
				case "other": { doStop _p; };
				case "clear": { _u disableAI "COVER"; };
				case "recent": { _u setVariable ["bcombat_move_to_cover_checktime",time + 10]; };
				case "stay": { [(getPosATL _u) vectorAdd [0,2,0]] call _wall; };
				case "continue": { [(_u getVariable "CP_next") vectorAdd [0,1.5,0]] call _wall; };
				case "privateNow": { _u doMove _goal; };
				case "teamNow": { _team doMove _goal; };
				case "ignore": { _g ignoreTarget _v; };
				case "hold": { [_g,currentWaypoint _g] setWaypointType "HOLD"; };
				case "skip": { [_u] call bcombat_fnc_task_clear; };
				case "switch": { _u setVariable ["BIS_fnc_moduleRemoteControl_owner",_v]; };
				case "smoke"; case "vanish": {
					deleteVehicle (_st get "wall");
					if (_role == "vanish") then { _u removeMagazines "SmokeShell"; };
				};
				case "shift": {
					deleteVehicle (_st get "wall");
					[(getPosATL _u) vectorAdd [10,4,0]] call _wall;
				};
			};
			[_u,"spot",[_spot, _spot isNotEqualTo [] && { [_g,AGLToASL _spot] call bcombat_fnc_cover_is_reserved },
				_spot isNotEqualTo [] && { [AGLToASL _spot,_u] call bcombat_fnc_cover_is_occupied }]] call CR_event;
		};
		if (_inherit) then {
			if (_elapsed >= 2 && { !("between" in _st) }) then {
				_st set ["between",true];
				if (_role in ["matePrivate","mateOffset","oldPoint"]) then { _p doMove _goal; };
			};
			if (_elapsed >= ([4.5,23] select (_role == "later")) && { !("partner" in _st) }) then {
				_st set ["partner",true];
				[_p,"carrier",[[_team] call CR_roster,([_u,"routeGroup",grpNull] call bcombat_fnc_cover_field) == _g,
					([_u] call bcombat_fnc_cover_hold) param [2,[]]]] call CR_event;
				[(getPosATL _p) vectorAdd [12,0,0]] call _wall;
				if (_name == "inherit") then { [_p,_v] call _pass; };
			};
		};
		if (_second) then {
			if (_elapsed >= 26 && { !("firstBack" in _st) }) then {
				_st set ["firstBack",true];
				{ [_x,"firstBack"] call CP_mark; } forEach _team;
				if (_role in ["away","personal","offset","again","apart"]) then {
					[(getPosATL _p) vectorAdd [12,0,0]] call _wall;
					[_p,_v] call _pass;
				};
			};
			if (_elapsed >= 28 && { !("between" in _st) }) then {
				_st set ["between",true];
				{ [_x,"between"] call CP_mark; } forEach _team;
				switch (_role) do {
					case "team": { _team doMove _goal; };
					case "personal"; case "offset": { _u doMove _goal; };
					case "split": { doStop _p; };
					case "detached": { _p doMove (_north vectorAdd [100,0,0]); };
					case "apart": { [_p] joinSilent (createGroup [west,true]); };
				};
			};
			if (_elapsed >= ([30,44] select (_role == "again")) && { !("second" in _st) }) then {
				_st set ["second",true];
				[_u,"second",[[_team] call CR_roster,_team apply { [_x] call CR_free },
					(([_p] call bcombat_fnc_cover_hold) param [0,objNull]) == _u,group _p == _g]] call CR_event;
				[(getPosATL _u) vectorAdd [-11,3,0]] call _wall;
				if (_name == "second") then { [_u,_v] call _pass; };
			};
		};
		if (_elapsed >= 6 && { !("snapshot" in _st) }) then {
			_st set ["snapshot",true];
			[_u,"snapshot"] call CP_mark;
			if (_role == "other") then { _p doFollow _u; };
			if (_role == "clear") then { _u enableAI "COVER"; };
			if (_role == "continue") then { [_g,1] setWaypointStatements ["true",""]; };
			if (_role == "switch") then { _u setVariable ["BIS_fnc_moduleRemoteControl_owner",nil]; };
			if (_role == "hold") then { [_g,currentWaypoint _g] setWaypointType "MOVE"; };
			if (_role in ["stop","lateStop"]) then { _u doFollow _u; };
			if (_role in ["lock","lateLock"]) then { _u enableAI "PATH"; };
			if (_role == "busy") then { [_p] call bcombat_fnc_cover_blacklist_release; };
		};
		if (_elapsed >= _stop && { !("lull" in _st) }) then {
			_st set ["lull",true];
			{ [_x,"lull"] call CP_mark; } forEach _team;
			if (!isNull _v) then { deleteVehicle _v; };
			if (_role in ["oldStop","oldPoint"]) then { _u doFollow _u; };
			if (_role in ["apart","split","detached"]) then {
				if (_role == "apart") then { [_p] joinSilent _g; };
				_p doFollow _u;
			};
		};
		{ [_x,_v,_now,_elapsed < _stop] call CP_sample; } forEach _team;
		if (_elapsed >= _edit && { !("from" in _st) }) then {
			isNil {
				_st set ["from",_team apply {getPosATL _x}];
				{ [_x,"edit"] call CP_mark; } forEach _team;
				if (currentWaypoint _g >= count waypoints _g) then {
					_g setCurrentWaypoint (_g addWaypoint [_turn,0]);
				} else {
					[_g,currentWaypoint _g] setWaypointPosition [_turn,0];
				};
				_st set ["final",waypointPosition [_g,currentWaypoint _g]];
				[_u,"turn",[_turn,_st get "final"]] call CR_event;
			};
		};
	} forEach _teams;
	_elapsed >= _edit + 20
};
bcombat_fnc_hop_order_replaced = CP_hopCheck;
CP_hopCheck = nil;
call CR_restore;
// Take positions, gains and plans together before printing any buffered
// events. Flushing one soldier's journal can otherwise advance a frame.
isNil {
	{
		private _id = _forEachIndex;
		_x params ["_team","","_role","_north","_turn","_goal","_st"];
		private _keep = _st get "keep";
		private _personal = _st get "personal";
		private _u = _team select 0;
		private _counts = [];
		private _advances = [];
		private _obeyed = [];
		private _together = (_team findIf { formLeader _x != _u || { formationLeader _x != _u } }) < 0;
		private _clean = (_team findIf { !([_x] call CR_free) }) < 0;
		{
			private _i = _forEachIndex;
			private _aim = [_st get "final",_goal] select (_keep && { !_personal || { _i == parseNumber _inherit } });
			private _gain = (((_st get "from") select _i) distance2D _aim) - (_x distance2D _aim);
			private _ok = _gain > 10 && { formLeader _x == formationLeader _x }
				&& { [formLeader _x,_aim] call BCT_routePlan };
			_obeyed pushBack _ok;
			_advances pushBack _gain;
			_counts pushBack (createHashMapFromArray ([_x,_gain,_ok] call CP_finish));
		} forEach _team;
		private _groupOK = !(false in _obeyed) && { _together || _personal };
		private _both = count _team > 1 && { ((_counts select 0) get "strict") == 1 && { ((_counts select 1) get "strict") == 1 } };
		private _metrics = [["role",_role],["point",parseNumber _keep],["members",count _team],["gain",_advances select 0],
			["least",selectMin _advances],["obeyed",parseNumber (_obeyed select 0)],["together",parseNumber _together],
			["groupOK",parseNumber _groupOK],["both",parseNumber _both],["bothOK",parseNumber (_both && _groupOK)],
			["clean",parseNumber _clean],["numStrict",{(_x get "strict") == 1} count _counts],["numOK",{_x} count _obeyed]];
		{
			private _key = _x;
			_metrics pushBack [_key,(_counts select 0) get _key];
			_metrics pushBack ["mate" + _key,if (count _counts == 1) then {"na"} else { (_counts select 1) get _key }];
		} forEach ["safe","strict","screen","still","approach","react","decisions","searches","admits","starts","shots","displaced"];
		[_name,_id,_metrics] call BCB_emit;
	} forEach _teams;
};
{
	private _id = _forEachIndex;
	{ [_x,_name,_id,_forEachIndex] call CP_flush; } forEach (_x select 0);
} forEach _teams;
[_name] call BCB_endIsolationCheck;
[_people + _objects] call BCT_cleanup;
