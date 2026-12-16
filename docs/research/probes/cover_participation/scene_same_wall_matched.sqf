// Part 2D: Paired real executions of matched cover destinations (~1 m apart on the SAME wall).
// Tests whether a hypothetical better edge destination ACTUALLY delivers better participation
// when executed through bCombat's own task_move_to_cover (direct hop ON vs direct hop OFF),
// including stopping short / 2.2 m early hop brake, overshoot, actual posture, hold,
// lull adaptation, changed contact, and release/rejoin.

call BCB_beginIsolationCheck;

// [id, label, wallClass, wallDz, startRel, destRel, coverHeightTag]
private _lanes = [
	// Approaching from behind center-east [1.5, -5.5] toward Land_CncWall4_F (hx=2.68, lee y=-1.37)
	[0, "rear_full_stock115", "Land_CncWall4_F", 0.0, [1.5, -5.5, 0], [1.15, -1.37, 0], "full"],
	[1, "rear_full_mid165",   "Land_CncWall4_F", 0.0, [1.5, -5.5, 0], [1.65, -1.37, 0], "full"],
	[2, "rear_full_edge265",  "Land_CncWall4_F", 0.0, [1.5, -5.5, 0], [2.65, -1.37, 0], "full"],
	// Approaching laterally from beyond the east end [5.5, -3.5] (tests stopping short / 2.2m early hop brake!)
	[3, "side_full_stock115", "Land_CncWall4_F", 0.0, [5.5, -3.5, 0], [1.15, -1.37, 0], "full"],
	[4, "side_full_inset215", "Land_CncWall4_F", 0.0, [5.5, -3.5, 0], [2.15, -1.37, 0], "full"],
	[5, "side_full_edge265",  "Land_CncWall4_F", 0.0, [5.5, -3.5, 0], [2.65, -1.37, 0], "full"],
	// Approaching Land_Stone_4m_F (hx=2.10, lee y=-1.10) from open [3.1, -4.5]
	[6, "rear_stone_mid105",   "Land_Stone_4m_F", 0.0,   [3.1, -4.5, 0], [1.05, -1.10, 0], "full"],
	[7, "rear_stone_edge205",  "Land_Stone_4m_F", 0.0,   [3.1, -4.5, 0], [2.05, -1.10, 0], "full"],
	// Approaching solid raised cover (Land_Stone_4m_F dz=-0.65, h=1.14m, zero bottom gap) paired 1m apart
	[8, "rear_raised_mid105",  "Land_Stone_4m_F", -0.65, [3.1, -4.5, 0], [1.05, -1.10, 0], "low"],
	[9, "rear_raised_edge205", "Land_Stone_4m_F", -0.65, [3.1, -4.5, 0], [2.05, -1.10, 0], "low"]
];

private _spawned = [];
private _objs = [];
private _allUnits = [];

{
	_x params ["_id", "_label", "_wClass", "_wDz", "_startRel", "_destRel", "_hTag"];
	private _base = [900 + (_id mod 4) * 2100, 900 + floor (_id / 4) * 2100, 0];
	private _originASL = ATLToASL _base;
	private _wall = createVehicle [_wClass, _base vectorAdd [0, 0, _wDz], [], 0, "CAN_COLLIDE"];
	_wall setDir 0;
	_wall setPosATL (_base vectorAdd [0, 0, _wDz]);
	_objs pushBack _wall;

	private _wGrp = createGroup [west, true];
	private _lPos = _base vectorAdd [0, -12, 0];
	private _ldr = _wGrp createUnit ["B_Soldier_F", _lPos, [], 0, "NONE"];
	_ldr setPosATL _lPos;
	_ldr setDir 180;
	[_ldr] call BCB_prepPassive;
	_ldr disableAI "PATH";
	_ldr setUnitPos "DOWN";
	_ldr setUnitCombatMode "BLUE";
	[_ldr, _id] call BCB_watchTrialUnit;

	private _uPos = _base vectorAdd _startRel;
	private _u = _wGrp createUnit ["B_Soldier_F", _uPos, [], 0, "NONE"];
	_u setPosATL _uPos;
	_u setDir 0;
	_u allowDamage false;
	_u allowFleeing 0;
	_wGrp setBehaviour "COMBAT";
	_wGrp setCombatMode "YELLOW";
	_u setUnitCombatMode "YELLOW";
	_u doFollow _ldr;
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
	_eGrp setCombatMode "BLUE";
	_e setVariable ["CP_phase", "approach"];
	[_e, _id] call BCB_watchTrialUnit;

	[_u, _id, _originASL, [_e], "subj"] call CP_watchSubject;
	[_e, 100 + _id, _originASL, [_u], "opp"] call CP_watchSubject;

	_allUnits append [_ldr, _u, _e];
	_spawned pushBack [_id, _label, _base, _originASL, _u, _e, _wall, _startRel, _destRel, _hTag, _ldr];
	["lane", _id, _label, _wClass, _wDz, _startRel, _destRel, _hTag] call CP_log;
} forEach _lanes;

{ [[_x, 8] call BCT_waitUnitInit, "same_wall_matched init"] call BCT_assertTrue; } forEach _allUnits;
sleep 1.0;

{
	_x params ["_id", "", "_base", "", "_u", "_e", "", "_startRel", "", "", "_ldr"];
	_u setPosATL (_base vectorAdd _startRel);
	_u setDir 0;
	_u reveal [_e, 4];
	_e reveal [_u, 4];
	_u setVariable ["bcombat_halt_next", time + 60];
} forEach _spawned;

sleep 0.4;
CP_t0 = time;

// Dispatch each matched destination through bCombat's real task_move_to_cover + reservation.
isNil {
	{
		_x params ["_id", "_label", "_base", "", "_u", "_e", "_wall", "", "_destRel", "_hTag"];
		private _destAGL = _base vectorAdd _destRel;
		private _anchor = [_u, _e] call bcombat_fnc_get_threat_anchor;
		private _meta = createHashMapFromArray [
			["class", "hard"], ["height", _hTag], ["threatASL", _anchor select 1],
			["intent", "fight"], ["engage", ""]
		];
		private _cover = [_destAGL, _wall, 2, _meta];
		private _ok = [_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [_cover, _e, "incoming fire", -1, time + 10]] call bcombat_fnc_task_set;
		if (_ok) then { [_u, _destAGL, 25] call bcombat_fnc_cover_blacklist_add; };
		["dispatched", _id, _label, _ok, _destRel] call CP_log;
	} forEach _spawned;
};

// Dynamic encounter timeline:
//   0-3 s: approach (enemy passive during first 2 s so dispatch isn't interrupted by instant lethal pass; live fire at 2 s)
//   2-18 s: active firefight
//  18-28 s: controlled lull (BLUE)
//  28-36 s: contact shifts +18 m east, resumes YELLOW
//  36-46 s: contact removed + leader moves +25 m east to test release & rejoin
private _window = 46.0;
private _step = 0;
private _phase = 0;

while { time - CP_t0 < _window } do {
	private _t = time - CP_t0;

	if (_phase == 0 && { _t >= 2.0 }) then {
		_phase = 1;
		{
			private _e = _x select 5;
			if (!isNull _e && { alive _e }) then {
				(group _e) setCombatMode "YELLOW";
				_e setVariable ["CP_phase", "active_fire"];
			};
		} forEach _spawned;
		["phase", _t call CP_round3, "active_fire"] call CP_log;
	};
	if (_phase == 1 && { _t >= 18.0 }) then {
		_phase = 2;
		{
			private _e = _x select 5;
			if (!isNull _e && { alive _e }) then {
				(group _e) setCombatMode "BLUE";
				_e setVariable ["CP_phase", "lull_silent"];
			};
		} forEach _spawned;
		["phase", _t call CP_round3, "lull_silent"] call CP_log;
	};
	if (_phase == 2 && { _t >= 28.0 }) then {
		_phase = 3;
		{
			_x params ["", "", "_base", "", "", "_e"];
			if (!isNull _e && { alive _e }) then {
				_e setPosATL (_base vectorAdd [18, 80, 0]);
				_e setDir (_e getDir _base);
				(group _e) setCombatMode "YELLOW";
				_e setVariable ["CP_phase", "contact_shifted"];
			};
		} forEach _spawned;
		["phase", _t call CP_round3, "contact_shifted"] call CP_log;
	};
	if (_phase == 3 && { _t >= 36.0 }) then {
		_phase = 4;
		{
			_x params ["_id", "", "_base", "", "", "_e", "", "", "", "", "_ldr"];
			if (!isNull _e) then { deleteVehicle _e; };
			if (!isNull _ldr && { alive _ldr }) then {
				_ldr enableAI "PATH";
				_ldr doMove (_base vectorAdd [25, -12, 0]);
				["leaderMove", _id, _t call CP_round3, [25, -12, 0]] call CP_log;
			};
		} forEach _spawned;
		["phase", _t call CP_round3, "ended_and_leader_moved"] call CP_log;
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
	_x params ["_id", "_label", "_base", "_originASL", "_u", "", "", "", "_destRel", "", "_ldr"];
	private _pRel = [(getPosASL _u) vectorDiff _originASL] call CP_vecRound;
	["endpoint", _id, _label, alive _u, _pRel, _destRel,
		((getPosASL _u) distance2D (ATLToASL (_base vectorAdd _destRel))) call CP_round2,
		(_u distance2D _ldr) call CP_round2,
		stance _u, currentCommand _u, _u getVariable ["CP_shots", 0],
		[_u, "move"] call bcombat_fnc_owner_holds,
		_u getVariable ["bcombat_owner_log", []]] call CP_log;
} forEach _spawned;

["same_wall_matched"] call BCB_endIsolationCheck;
[_allUnits + _objs] call BCT_cleanup;
true
