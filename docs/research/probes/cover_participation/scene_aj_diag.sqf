// Part 4 bounded diagnostic: Paired A vs J (and A/A control) on e98f9f6 with full
// Part 1 10 Hz participation measurement, non-person 3-height rays, true bullet-line
// clearance, personal eye visibility vs group-shared targetKnowledge, and controlled
// dynamic encounter phases:
//    0-26 s: active combat advance (exact openVerified/lots angled Land_CncWall4_F layout)
//   26-36 s: controlled lull (East defenders switch to BLUE, stay standing)
//   36-46 s: shifted contact (East defenders shift +22 m east, resume YELLOW)
//   46-56 s: encounter ended (East defenders removed; advance waypoint still active)

call BCB_beginIsolationCheck;
call compile preprocessFileLineNumbers "j_overlay.sqf";
call CP_j_install;

private _design = call compile preprocessFileLineNumbers "design.sqf";
private _panel = _design select 0;
private _isAA = _panel == "aj_diag_aa";

// 4 independent 6-man West teams (3.1 km apart), balanced across both mirror hands (set 0 & set 1).
private _teamsSpec = if (_isAA) then {
	[[0, "A", 0], [1, "A", 0], [2, "A", 1], [3, "A", 1]]
} else {
	[[0, "A", 0], [1, "J", 0], [2, "A", 1], [3, "J", 1]]
};

private _teams = [];
private _objs = [];
private _allUnits = [];
private _subjects = [];

{
	_x params ["_tIdx", "_arm", "_set"];
	private _base = [1200 + 3100 * (_tIdx mod 2), 1200 + 3100 * floor (_tIdx / 2), 0];
	private _originASL = ATLToASL _base;
	private _target = _base vectorAdd [0, 105, 0];
	private _goal = _base vectorAdd [0, 155, 0];
	private _hand = [-1, 1] select (_set == 0);

	// Exact openVerified/lots angled freestanding Land_CncWall4_F layout.
	{
		_x params ["_y", "_side"];
		private _angle = [240, 120] select (_side > 0);
		private _pt = _base vectorAdd [6 * sin _angle, _y + 6 * cos _angle, 0];
		private _wall = createVehicle ["Land_CncWall4_F", _pt, [], 0, "CAN_COLLIDE"];
		_wall setDir _angle;
		_wall setPosATL _pt;
		_objs pushBack _wall;
	} forEach [[-3, _hand], [16, -_hand]];

	private _eGrp = createGroup [east, true];
	private _east = [];
	{
		private _ePos = _target vectorAdd [3 * (_forEachIndex - 1), 0, 0];
		private _e = _eGrp createUnit [_x, _ePos, [], 0, "NONE"];
		_e setPosATL _ePos;
		_e setDir 180;
		_e allowDamage false;
		_e allowFleeing 0;
		_e disableAI "PATH";
		_e setVariable ["CP_phase", "active_fire"];
		[_e, _tIdx] call BCB_watchTrialUnit;
		[_e, 200 + _tIdx * 10 + _forEachIndex, _originASL, [], "opp"] call CP_watchSubject;
		_east pushBack _e;
		_allUnits pushBack _e;
	} forEach ["O_Soldier_F", "O_Soldier_F", "O_Soldier_F"];
	_eGrp setBehaviour "COMBAT";
	_eGrp setCombatMode "YELLOW";

	private _wGrp = createGroup [west, true];
	private _west = [];
	{
		private _i = _forEachIndex;
		private _aid = _tIdx * 10 + _i;
		private _start = _base vectorAdd [(_i mod 2) * 2.6 - 1.3, -3 * floor (_i / 2), 0];
		private _u = _wGrp createUnit [_x, _start, [], 0, "NONE"];
		_u setPosATL _start;
		_u setDir 0;
		_u allowDamage false;
		_u allowFleeing 0;
		_u setVariable ["CP_arm", _arm];
		_u setVariable ["CP_team", _tIdx];
		_u setVariable ["CP_roleSlot", _i];
		[_u, _tIdx] call BCB_watchTrialUnit;
		[_u, _aid, _originASL, _east, "subj"] call CP_watchSubject;
		_west pushBack _u;
		_allUnits pushBack _u;
		_subjects pushBack [_aid, _tIdx, _arm, _set, _i, _u, _wGrp, _originASL, _goal];
		["lane", _aid, format ["%1_s%2_r%3", _arm, _set, _i], _tIdx, _arm, _set, _i, _x] call CP_log;
	} forEach ["B_Soldier_TL_F", "B_Soldier_AR_F", "B_Soldier_F", "B_Soldier_F", "B_Soldier_F", "B_Soldier_F"];

	// Match stock advance benchmark orders: AWARE YELLOW MOVE waypoint 155 m north.
	_wGrp setBehaviour "AWARE";
	_wGrp setCombatMode "YELLOW";
	_wGrp setSpeedMode "NORMAL";
	private _wp = _wGrp addWaypoint [_goal, 0];
	_wp setWaypointType "MOVE";
	_wp setWaypointBehaviour "AWARE";
	_wp setWaypointCombatMode "YELLOW";
	_wp setWaypointSpeed "NORMAL";

	_teams pushBack [_tIdx, _arm, _set, _base, _originASL, _target, _goal, _west, _east, _wGrp, _eGrp];
	["team", _tIdx, _arm, _set, _base, _target, _goal] call CP_log;
} forEach _teamsSpec;

{ [[_x, 8] call BCT_waitUnitInit, "aj_diag unit init"] call BCT_assertTrue; } forEach _allUnits;
sleep 0.5;

CP_t0 = time;
private _window = 56.0;
private _step = 0;
private _phase = 0;

while { time - CP_t0 < _window } do {
	private _t = time - CP_t0;

	if (_phase == 0 && { _t >= 26.0 }) then {
		_phase = 1;
		{
			private _east = _x select 8;
			private _eGrp = _x select 10;
			_eGrp setCombatMode "BLUE";
			{
				if (!isNull _x && { alive _x }) then { _x setVariable ["CP_phase", "lull_silent"]; };
			} forEach _east;
		} forEach _teams;
		["phase", _t call CP_round3, "lull_silent"] call CP_log;
	};
	if (_phase == 1 && { _t >= 36.0 }) then {
		_phase = 2;
		{
			_x params ["", "", "", "_base", "", "_target", "", "", "_east", "", "_eGrp"];
			{
				if (!isNull _x && { alive _x }) then {
					private _p = _target vectorAdd [22 + 3 * (_forEachIndex - 1), 0, 0];
					_x setPosATL _p;
					_x setDir (_x getDir _base);
					_x setVariable ["CP_phase", "contact_shifted"];
				};
			} forEach _east;
			_eGrp setCombatMode "YELLOW";
		} forEach _teams;
		["phase", _t call CP_round3, "contact_shifted"] call CP_log;
	};
	if (_phase == 2 && { _t >= 46.0 }) then {
		_phase = 3;
		{
			private _east = _x select 8;
			{
				if (!isNull _x) then { deleteVehicle _x; };
			} forEach _east;
		} forEach _teams;
		["phase", _t call CP_round3, "ended_removed"] call CP_log;
	};

	if (_t >= _step * 0.1) then {
		if (!CP_light) then {
			_allUnits call BCB_sampleTrialTargets;
			{
				[_x select 5, _step, _t call CP_round3] call CP_sampleSubject;
			} forEach _subjects;
		};
		_step = _step + 1;
	};
	sleep 0.02;
};

{
	_x params ["_aid", "_tIdx", "_arm", "_set", "_role", "_u", "_wGrp", "_originASL", "_goal"];
	private _pRel = [(getPosASL _u) vectorDiff _originASL] call CP_vecRound;
	private _slot = formationPosition _u;
	private _gap = if (_slot isEqualTo [] || { _u == leader _wGrp }) then { -1 } else { (_u distance2D _slot) call CP_round2 };
	["endpoint", _aid, format ["%1_s%2_r%3", _arm, _set, _role], _arm, alive _u, _pRel,
		(_u distance2D _goal) call CP_round2, _gap, stance _u, currentCommand _u,
		_u getVariable ["CP_shots", 0], [_u, "move"] call bcombat_fnc_owner_holds,
		_u getVariable ["bcombat_owner_log", []]] call CP_log;
} forEach _subjects;

call CP_j_uninstall;
["aj_diag"] call BCB_endIsolationCheck;
[_allUnits + _objs] call BCT_cleanup;
true
