// Two simultaneous cohorts, one open and one beside two simple walls.
if (_hc || _window < 42 || _cycles != 1 || !(call BCR_clearStock)) exitWith { false };
private _parts = _case splitString "_";
if (count _parts != 3) exitWith { false };
_parts params ["_arm", "_geometry", "_order"];
if (!(_arm in ["combat","aware","quiet","stationary"]) || !(_geometry in ["wall","low","front"]) || !(_order in ["A","B"])) exitWith { false };
call compile preprocessFileLineNumbers "bench\helpers.sqf";
call compile preprocessFileLineNumbers "sense.sqf";
BCF_loaded = _loaded;
BCF_data = [];
BCF_shots = [];
private _sites = [];
private _actors = [];
private _scenery = [];
private _state = ["COMBAT","AWARE"] select (_arm == "aware");
private _advance = _arm != "stationary";
private _quiet = _arm == "quiet";
private _class = ["Land_Stone_8m_F","Land_CncBarrier_F"] select (_geometry == "low");
private _wallY = [-9,-3] select (_geometry == "front");
private _startY = [0,-26] select _advance;
private _endFirst = 60 min (_window - 30);
private _armed = { _this addEventHandler ["FiredMan",{BCF_shots pushBack [time,netId (_this select 0)]}] };
for "_i" from 0 to 1 do {
	private _base = [1800 + 3200*_i,4100,0];
	private _near = (_i == 1) == (_order == "A");
	private _walls = [];
	if (_near) then {
		{
			private _o = createVehicle [_class,_base vectorAdd [_x,_wallY,0],[],0,"CAN_COLLIDE"];
			_o setDir 0;
			_walls pushBack _o;
		} forEach [-7.5,7.5];
	};
	_scenery append _walls;
	private _grp = createGroup [west,true];
	private _units = [];
	{
		private _start = _base vectorAdd [_x select 0,_startY + (_x select 1),0];
		private _u = _grp createUnit ["B_Soldier_F",_start,[],0,"NONE"];
		_u setPosATL _start;
		_u setDir 0;
		[_u] call BCB_prepPassive;
		_u call _armed;
		_units pushBack _u;
	} forEach [[0,0],[3.5,-3.5],[-3.5,-3.5],[7,-7]];
	_grp setBehaviour _state;
	_actors append _units;
	private _enemy = objNull;
	if (!_quiet) then {
		_enemy = [east, _base vectorAdd [0,100,0]] call BCT_spawnUnit;
		[_enemy] call BCB_prepUnarmed;
		_enemy disableAI "ALL";
		_enemy setDir 180;
		_enemy call _armed;
		_actors pushBack _enemy;
	};
	_sites pushBack [_i,_base,_units,_enemy,_walls,_grp,[]];
};
sleep 1.5;
private _inspect = {
	params ["_label"];
	{
		_x params ["_i","_base","_units","_enemy","_walls","_grp"];
		private _view = if (_quiet) then { AGLToASL (_base vectorAdd [0,100,1.6]) } else { eyePos _enemy };
		private _points = [];
		{
			private _xPos = _x;
			{
				_points pushBack ([_view,AGLToASL (_base vectorAdd [_xPos,_x select 0,_x select 1]),_enemy,_walls,_units] call BCF_control);
			} forEach [[_wallY-2,0.35],[_wallY-2,1],[_wallY-2,1.45],[_wallY+3,1]];
		} forEach [-7.5,7.5];
		[_label,_i,_base,formation _grp,groupOwner _grp,leader _grp == (_units select 0) && { units _grp isEqualTo _units },combatMode _grp,
			_units apply {
				[netId _x,local _x,alive _x,owner _x,side _x == west,_x getVariable ["bcombat_init_done",false],
					if (_loaded) then { [_x] call bcombat_fnc_in_scope } else { false },
					_x getVariable ["bcombat_degradation_cache",[]],
					_x checkAIFeature "COVER",_x checkAIFeature "AUTOCOMBAT",
					[getPosATL _x,_base] call BCF_point]
			}, _walls apply {[typeOf _x, alive _x, [getPosATL _x,_base] call BCF_point]},
			_points,[_view,_base] call BCF_point, if (_quiet) then { [] } else {
				[netId _enemy,local _enemy,alive _enemy,owner _enemy,_enemy distance2D (_base vectorAdd [0,100,0])]
			}
		] call BCR_log;
	} forEach _sites;
};
["before"] call _inspect;
["settings",count allUnits, count allPlayers,
	if (_loaded) then { [bcombat_allow_halt_cover,bcombat_allow_contact_cover,bcombat_cover_mode,
		bcombat_features_clock,bcombat_degradation_distance,bcombat_danger_max_distance] } else { [] }
] call BCR_log;
private _give = {
	params ["_site","_label","_dy"];
	_site params ["_i","_base","_units","_enemy","_walls","_grp"];
	private _wp = _grp addWaypoint [_base vectorAdd [0,_dy,0],0];
	_wp setWaypointType "MOVE";
	_wp setWaypointCompletionRadius 2;
	_grp setCurrentWaypoint _wp;
	BCF_data pushBack ["order",_i,_label,time,diag_frameNo,_wp select 1,currentWaypoint _grp,
		[waypointPosition _wp,_base] call BCF_point,waypointType _wp,waypointCompletionRadius _wp];
};
private _start = -1;
isNil {
	_start = time;
	{
		_x params ["_i","_base","_units","_enemy","_walls","_grp"];
		{ _x doFollow (leader _grp) } forEach (_units select [1]);
		if (!_quiet) then { { _x reveal [_enemy,4] } forEach _units };
		if (_advance) then { [_x,"approach",0] call _give };
	} forEach _sites;
};
private _resumed = false;
private _reads = 0;
private _bad = 0;
private _last = _start;
private _longest = 0;
private _peak = 0;
while {time - _start < _window} do {
	isNil {
		private _now = time;
		private _frame = diag_frameNo;
		private _began = diag_tickTime;
		if (!_resumed && { _now - _start >= _endFirst }) then {
			{ [_x,"resume",35] call _give } forEach _sites;
			_resumed = true;
		};
		{ [_x,_now,_frame] call BCF_sample } forEach _sites;
		if (diag_frameNo != _frame || { _actors findIf { !alive _x || !local _x } >= 0 }) then { _bad = _bad + 1 };
		_reads = _reads + 1;
		_longest = _longest max (_now - _last);
		_last = _now;
		_peak = _peak max (1000 * (diag_tickTime - _began));
	};
	sleep 0.2;
};
["summary",_start,time,_reads,_longest,_bad,count BCF_shots,count allUnits,_peak] call BCR_log;
["after"] call _inspect;
{ _x call BCR_log } forEach BCF_data;
[_actors] call BCT_cleanup;
{ deleteVehicle _x } forEach _scenery;
_bad == 0 && _reads > 0 && _resumed && BCF_shots isEqualTo []
