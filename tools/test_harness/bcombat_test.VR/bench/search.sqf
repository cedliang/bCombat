// Match issue tags at the command boundary. Keep proposals, confirmed issues and
// physical outcomes separate. Includes a wrapper for each short-lived event.
BCB_startSearch = {
	BCB_chase = bcombat_fnc_try_chase_target;
	BCB_team = bcombat_fnc_move_team;
	BCB_scout = bcombat_fnc_scout_begin;
	BCB_expire = bcombat_fnc_scout_expire;
	BCB_initiative = bcombat_fnc_initiative_try;
	bcombat_fnc_try_chase_target = {
		if (canSuspend) exitWith { [bcombat_fnc_try_chase_target,_this] call CBA_fnc_directCall };
		private _u = _this select 0;
		_u setVariable ["calls",1 + (_u getVariable ["calls",0])];
		_this call BCB_chase
	};
	bcombat_fnc_move_team = {
		if (canSuspend) exitWith { [bcombat_fnc_move_team,_this] call CBA_fnc_directCall };
		private _u = _this select 0;
		private _prev = _u getVariable ["bcombat_debug_last_move",[]];
		_u setVariable ["requests",1 + (_u getVariable ["requests",0])];
		_this call BCB_team;
		private _tag = _u getVariable ["bcombat_debug_last_move",[]];
		if (_tag isEqualTo ["chase",time] && {_tag isNotEqualTo _prev}) then {
			private _log = _u getVariable ["issues",[]];
			private _goal = _this select 1;
			_log pushBack [time,+_goal];
			_u setVariable ["tracking",[_goal,_u distance2D _goal,false,false]];
			_u setVariable ["issues",_log];
		};
	};
	bcombat_fnc_scout_begin = {
		if (canSuspend) exitWith { [bcombat_fnc_scout_begin,_this] call CBA_fnc_directCall };
		private _u = _this select 0;
		_this call BCB_scout;
		if ((_u getVariable ["bcombat_debug_last_move",[]]) isEqualTo ["investigate",time]) then {
			_u setVariable ["scouts",1 + (_u getVariable ["scouts",0])];
			_u setVariable ["scoutPoint",_this select 1];
			_u setVariable ["until",_this select 2];
		};
	};
	bcombat_fnc_scout_expire = {
		if (canSuspend) exitWith { [bcombat_fnc_scout_expire,_this] call CBA_fnc_directCall };
		private _u = _this select 0;
		_this call BCB_expire;
		if (time >= (_u getVariable ["until",1e9]) && {!([_u] call bcombat_fnc_scout_active)}) then {
			_u setVariable ["expiry",1 + (_u getVariable ["expiry",0])];
			_u setVariable ["until",nil];
		};
	};
	bcombat_fnc_initiative_try = {
		private _outcome = _this call BCB_initiative;
		if (!isNil "_outcome" && {_outcome isEqualTo "handback"}) then {
			private _u = _this select 0;
			_u setVariable ["hand",time];
			_u setVariable ["hands",1 + (_u getVariable ["hands",0])];
		};
		_outcome
	};
};
BCB_stopSearch = {
	bcombat_fnc_try_chase_target = BCB_chase;
	bcombat_fnc_move_team = BCB_team;
	bcombat_fnc_scout_begin = BCB_scout;
	bcombat_fnc_scout_expire = BCB_expire;
	bcombat_fnc_initiative_try = BCB_initiative;
	BCB_chase = nil;
	BCB_team = nil;
	BCB_scout = nil;
	BCB_expire = nil;
	BCB_initiative = nil;
};
BCB_sampleSearch = {
	params ["_u","_dt"];
	_u setVariable ["living",_dt + (_u getVariable ["living",0])];
	private _tracking = _u getVariable ["tracking",[]];
	if (_tracking isNotEqualTo []) then {
		_tracking params ["_p","_start","_progress","_visited"];
		private _d = _u distance2D _p;
		if (!_progress && {_start-_d >= 0.4}) then {
			_u setVariable ["progress",1 + (_u getVariable ["progress",0])];
			_tracking set [2,true];
		};
		if (!_visited && {_d <= 2}) then {
			_u setVariable ["visit",1 + (_u getVariable ["visit",0])];
			_tracking set [3,true];
		};
	};
	private _target = assignedTarget _u;
	private _hidden = !isNull _target && {!([_u,_target] call bcombat_fnc_is_visible)};
	if (_hidden && {_target != (_u getVariable ["lost",objNull])}) then {
		_u setVariable ["episodes",1 + (_u getVariable ["episodes",0])];
	};
	_u setVariable ["lost",[objNull,_target] select _hidden];
	private _hand = _u getVariable ["hand",-100];
	if (time - _hand < 5 && {[_u] call bcombat_fnc_in_engine_attack || {(BCB_lastShot getOrDefault [netId _u,-100]) > _hand}}) then {
		_u setVariable ["active",1 + (_u getVariable ["active",0])];
		_u setVariable ["hand",nil];
	};
	if (_u == leader _u) exitWith {};
	private _slot = formationPosition _u;
	if (count _slot < 2 || {_slot isEqualTo [0,0,0]}) exitWith {};
	private _near = [_u] call bcombat_fnc_in_formation && {_u distance2D _slot <= 3};
	if (!_near) then {
		_u setVariable ["near",nil];
		if (isNil {_u getVariable "away"} && {_u distance2D _slot > 3}) then {
			_u setVariable ["away",true];
			_u setVariable ["depart",1 + (_u getVariable ["depart",0])];
		};
	} else {
		if (isNil {_u getVariable "near"}) then { _u setVariable ["near",time] };
		if (!isNil {_u getVariable "away"} && {time - (_u getVariable "near") >= 3}) then {
			_u setVariable ["away",nil];
			_u setVariable ["back",1 + (_u getVariable ["back",0])];
		};
	};
};
BCB_searchPairs = {
	params ["_units","_key"];
	private _count = 0;
	private _distinct = 0;
	{
		private _goals = [];
		{ _count = _count+1; _goals pushBackUnique (_x select 1) } forEach (_x getVariable ["issues",[]]);
		_distinct = _distinct + count _goals;
	} forEach _units;
	private _pending = {alive _x && {!isNil {_x getVariable "away"}}} count _units;
	private _out = [[_key+"Away",_pending],[_key+"Orders",_count],[_key+"Goals",_distinct],[_key+"Repeat",_count-_distinct]];
	{
		private _field = _x;
		private _total = 0;
		{ _total = _total + (_x getVariable [_field,0]) } forEach _units;
		_out pushBack [_key+_field,_total toFixed (parseNumber (_field == "living"))];
	} forEach ["living","episodes","calls","requests","progress","visit","scouts","expiry","hands","active","depart","back"];
	_out
};
