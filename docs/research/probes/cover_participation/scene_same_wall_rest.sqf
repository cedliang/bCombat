// Part 2A: Same-wall at-rest paired comparison + exposed control.
// Compares soldiers positioned ~1.0 m apart behind the SAME obstacle (full, raised, low)
// over a 48 s encounter:
//   0-16 s: active opponent firing (COMBAT YELLOW, PATH disabled)
//  16-26 s: controlled lull (opponent switches to BLUE, stops firing, remains visible)
//  26-36 s: changed contact (opponent shifts +18 m east, resumes YELLOW)
//  36-48 s: encounter ended (opponent removed at 36 s; mission doMove 20 m north-east at 38 s)
// All lanes sit 3 km apart with cross-trial isolation checks.

call BCB_beginIsolationCheck;

private _lanes = [
	// [id, label, wallClass, wallDz, subjRelPos, hasWall]
	[0, "full_edge",      "Land_CncWall4_F",      0.0,  [2.65, -1.37, 0], true],
	[1, "full_mid_1m",    "Land_CncWall4_F",      0.0,  [1.65, -1.37, 0], true],
	[2, "full_stock_15m", "Land_CncWall4_F",      0.0,  [1.15, -1.37, 0], true],
	[3, "full_shadow_35", "Land_CncWall4_F",      0.0,  [2.35, -1.37, 0], true],
	[4, "raised_edge",    "Land_Stone_4m_F",     -0.65, [2.05, -1.10, 0], true],
	[5, "raised_mid_1m",  "Land_Stone_4m_F",     -0.65, [1.05, -1.10, 0], true],
	[6, "low_edge",       "Land_BagFence_Long_F", 0.0,  [1.52, -1.10, 0], true],
	[7, "low_mid_1m",     "Land_BagFence_Long_F", 0.0,  [0.52, -1.10, 0], true],
	[8, "exposed_ctrl",   "",                     0.0,  [0.0,  -1.37, 0], false]
];

private _spawned = [];
private _objs = [];
private _allUnits = [];

{
	_x params ["_id", "_label", "_wClass", "_wDz", "_sRel", "_hasWall"];
	// Place each lane 3000 m apart on a 3x3 VR grid well inside terrain bounds.
	private _base = [1200 + (_id mod 3) * 3000, 1200 + floor (_id / 3) * 3000, 0];
	private _originASL = ATLToASL _base;
	private _wall = objNull;
	if (_hasWall) then {
		_wall = createVehicle [_wClass, _base vectorAdd [0, 0, _wDz], [], 0, "CAN_COLLIDE"];
		_wall setDir 0;
		_wall setPosATL (_base vectorAdd [0, 0, _wDz]);
		_objs pushBack _wall;
	};

	private _wGrp = createGroup [west, true];
	private _uPos = _base vectorAdd _sRel;
	private _u = _wGrp createUnit ["B_Soldier_F", _uPos, [], 0, "NONE"];
	_u setPosATL _uPos;
	_u setDir 0;
	_u allowDamage false;
	_u allowFleeing 0;
	_wGrp setBehaviour "COMBAT";
	_wGrp setCombatMode "YELLOW";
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
	_spawned pushBack [_id, _label, _base, _originASL, _u, _e, _wall, _sRel];
	["lane", _id, _label, _wClass, _wDz, _sRel, _hasWall] call CP_log;
} forEach _lanes;

{ [[_x, 8] call BCT_waitUnitInit, "same_wall_rest init"] call BCT_assertTrue; } forEach _allUnits;

// Settle initial stance in COMBAT briefly, then deliver identical mutual reveal (1.5).
sleep 1.0;
{
	_x params ["_id", "_label", "_base", "_originASL", "_u", "_e"];
	// Re-seat exact starting position in case init shifted slightly.
	private _sRel = _x select 7;
	_u setPosATL (_base vectorAdd _sRel);
	_u setDir 0;
	_u reveal [_e, 1.5];
	_e reveal [_u, 1.5];
	private _prot0 = [_u, [_e]] call CP_evalProtection;
	private _vis0 = (([_u, "VIEW", _e] checkVisibility [eyePos _u, aimPos _e]) call CP_round3);
	["laneStart", _id, _label, stance _u, _prot0, _vis0,
		[(getPosASL _u) vectorDiff _originASL] call CP_vecRound] call CP_log;
} forEach _spawned;

CP_t0 = time;
private _window = 48.0;
private _phase = 0; // 0:active 1:lull 2:shifted 3:ended 4:ordered
private _step = 0;

while { time - CP_t0 < _window } do {
	private _t = time - CP_t0;

	if (_phase == 0 && { _t >= 16.0 }) then {
		_phase = 1;
		{
			private _e = _x select 5;
			if (!isNull _e && { alive _e }) then {
				(group _e) setCombatMode "BLUE";
				_e setVariable ["CP_phase", "lull_silent"];
			};
		} forEach _spawned;
		["phase", _t call CP_round3, "lull_silent"] call CP_log;
	};
	if (_phase == 1 && { _t >= 26.0 }) then {
		_phase = 2;
		{
			_x params ["", "", "_base", "", "", "_e"];
			if (!isNull _e && { alive _e }) then {
				private _newPos = _base vectorAdd [18, 80, 0];
				_e setPosATL _newPos;
				_e setDir (_e getDir (_base vectorAdd [0, 0, 0]));
				(group _e) setCombatMode "YELLOW";
				_e setVariable ["CP_phase", "contact_shifted"];
			};
		} forEach _spawned;
		["phase", _t call CP_round3, "contact_shifted"] call CP_log;
	};
	if (_phase == 2 && { _t >= 36.0 }) then {
		_phase = 3;
		{
			private _e = _x select 5;
			if (!isNull _e) then {
				_e setVariable ["CP_phase", "ended"];
				deleteVehicle _e;
			};
		} forEach _spawned;
		["phase", _t call CP_round3, "ended_removed"] call CP_log;
	};
	if (_phase == 3 && { _t >= 38.0 }) then {
		_phase = 4;
		{
			_x params ["_id", "", "_base", "", "_u"];
			if (alive _u) then {
				private _orderPos = _base vectorAdd [15, 20, 0];
				_u doMove _orderPos;
				["order", _id, _t call CP_round3, "doMove", [15, 20, 0]] call CP_log;
			};
		} forEach _spawned;
		["phase", _t call CP_round3, "order_issued"] call CP_log;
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

// Always emit final endpoint state (including in --light mode for observer-effect check).
{
	_x params ["_id", "_label", "_base", "_originASL", "_u"];
	["endpoint", _id, _label, alive _u,
		[(getPosASL _u) vectorDiff _originASL] call CP_vecRound,
		(_u distance2D (_base vectorAdd [15, 20, 0])) call CP_round2,
		stance _u, currentCommand _u, _u getVariable ["CP_shots", 0],
		[_u, "move"] call bcombat_fnc_owner_holds,
		_u getVariable ["bcombat_owner_log", []]] call CP_log;
} forEach _spawned;

["same_wall_rest"] call BCB_endIsolationCheck;
[_allUnits + _objs] call BCT_cleanup;
true
