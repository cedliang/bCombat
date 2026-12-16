// Part 2B: Same-wall mission-restriction controls.
// Verifies that hold-fire (BLUE), disableAI PATH, mission doStop, and fixed stances
// (MIDDLE behind raised cover, DOWN behind low cover) are strictly respected and
// compared against unrestricted controls.

call BCB_beginIsolationCheck;

private _lanes = [
	// [id, label, wallClass, wallDz, subjRelPos, restriction]
	[0, "full_edge_blue",      "Land_CncWall4_F",      0.0,  [2.65, -1.37, 0], "blue"],
	[1, "full_edge_nopath",    "Land_CncWall4_F",      0.0,  [2.65, -1.37, 0], "nopath"],
	[2, "full_deep_nopath",    "Land_CncWall4_F",      0.0,  [1.65, -1.37, 0], "nopath"],
	[3, "full_edge_dostop",    "Land_CncWall4_F",      0.0,  [2.65, -1.37, 0], "dostop"],
	[4, "raised_mid_fixmid",   "Land_Stone_4m_F",     -0.65, [1.05, -1.10, 0], "fix_middle"],
	[5, "raised_mid_auto",     "Land_Stone_4m_F",     -0.65, [1.05, -1.10, 0], "auto"],
	[6, "low_mid_fixdown",     "Land_BagFence_Long_F", 0.0,  [0.52, -1.10, 0], "fix_down"],
	[7, "low_mid_auto",        "Land_BagFence_Long_F", 0.0,  [0.52, -1.10, 0], "auto"]
];

private _spawned = [];
private _objs = [];
private _allUnits = [];

{
	_x params ["_id", "_label", "_wClass", "_wDz", "_sRel", "_rest"];
	private _base = [1200 + (_id mod 3) * 3000, 1200 + floor (_id / 3) * 3000, 0];
	private _originASL = ATLToASL _base;
	private _wall = createVehicle [_wClass, _base vectorAdd [0, 0, _wDz], [], 0, "CAN_COLLIDE"];
	_wall setDir 0;
	_wall setPosATL (_base vectorAdd [0, 0, _wDz]);
	_objs pushBack _wall;

	private _wGrp = createGroup [west, true];
	private _uPos = _base vectorAdd _sRel;
	private _u = _wGrp createUnit ["B_Soldier_F", _uPos, [], 0, "NONE"];
	_u setPosATL _uPos;
	_u setDir 0;
	_u allowDamage false;
	_u allowFleeing 0;
	_wGrp setBehaviour "COMBAT";
	_wGrp setCombatMode (["YELLOW", "BLUE"] select (_rest == "blue"));
	if (_rest == "nopath") then { _u disableAI "PATH"; };
	if (_rest == "fix_middle") then { _u setUnitPos "MIDDLE"; };
	if (_rest == "fix_down") then { _u setUnitPos "DOWN"; };
	[_u, _id] call BCB_watchTrialUnit;

	private _eGrp = createGroup [east, true];
	private _ePos = _base vectorAdd [0, 80, 0];
	private _e = _eGrp createUnit ["O_Soldier_F", _ePos, [], 0, "NONE"];
	_e setPosATL _ePos;
	_e setDir 180;
	_e allowDamage false;
	_e allowFleeing 0;
	_e disableAI "PATH";
	_eGrp setBehaviour "COMBAT";
	_eGrp setCombatMode "YELLOW";
	_e setVariable ["CP_phase", "active_fire"];
	[_e, _id] call BCB_watchTrialUnit;

	[_u, _id, _originASL, [_e], "subj"] call CP_watchSubject;
	[_e, 100 + _id, _originASL, [_u], "opp"] call CP_watchSubject;

	_allUnits append [_u, _e];
	_spawned pushBack [_id, _label, _base, _originASL, _u, _e, _wall, _sRel, _rest];
	["lane", _id, _label, _wClass, _wDz, _sRel, _rest] call CP_log;
} forEach _lanes;

{ [[_x, 8] call BCT_waitUnitInit, "same_wall_restrictions init"] call BCT_assertTrue; } forEach _allUnits;
sleep 1.5;

{
	_x params ["_id", "_label", "_base", "_originASL", "_u", "_e", "", "_sRel", "_rest"];
	_u setPosATL (_base vectorAdd _sRel);
	_u setDir 0;
	if (_rest == "dostop") then { doStop _u; };
	_u reveal [_e, 1.5];
	_e reveal [_u, 1.5];
	["laneStart", _id, _label, stance _u, unitPos _u, currentCommand _u,
		[_u, [_e]] call CP_evalProtection] call CP_log;
} forEach _spawned;

CP_t0 = time;
private _window = 30.0;
private _step = 0;
private _lullDone = false;

while { time - CP_t0 < _window } do {
	private _t = time - CP_t0;
	if (!_lullDone && { _t >= 18.0 }) then {
		_lullDone = true;
		{
			private _e = _x select 5;
			if (!isNull _e && { alive _e }) then {
				(group _e) setCombatMode "BLUE";
				_e setVariable ["CP_phase", "lull_silent"];
			};
		} forEach _spawned;
		["phase", _t call CP_round3, "lull_silent"] call CP_log;
	};
	if (_t >= _step * 0.1) then {
		if (!CP_light) then {
			_allUnits call BCB_sampleTrialTargets;
			{
				[_x select 4, _step, _t call CP_round3] call CP_sampleSubject;
			} forEach _spawned;
		};
		_step = _step + 1;
	};
	sleep 0.02;
};

{
	_x params ["_id", "_label", "_base", "_originASL", "_u", "", "", "_sRel", "_rest"];
	["endpoint", _id, _label, _rest, alive _u,
		[(getPosASL _u) vectorDiff _originASL] call CP_vecRound,
		((getPosASL _u) distance2D (ATLToASL (_base vectorAdd _sRel))) call CP_round2,
		stance _u, unitPos _u, currentCommand _u, _u getVariable ["CP_shots", 0],
		[_u, "move"] call bcombat_fnc_owner_holds] call CP_log;
} forEach _spawned;

["same_wall_restrictions"] call BCB_endIsolationCheck;
[_allUnits + _objs] call BCT_cleanup;
true
