// Part 2C: Same-wall candidate funnel & actual approach audit (Fight, Hold, and Evade).
// Audits every stage where a participating point on the same wall can disappear:
//   1. Candidate generation (_endMargin = 1.5 m on >=5 m walls vs 0.55 m on <5 m walls)
//   2. Per-object reduction in cover_eval_outdoor BEFORE cover_evaluate checks engagement!
//   3. Actual travel (direct hop or native doMove), stopping short / overshoot, posture, hold & release.
// Read-only funnel wrapper runs AFTER stock cover_eval_outdoor and NEVER changes its return value.

call BCB_beginIsolationCheck;

// Install read-only per-object candidate audit on cover_eval_outdoor (skipped in --light mode).
if (!CP_light) then {
	CP_orig_eval_outdoor = bcombat_fnc_cover_eval_outdoor;
	bcombat_fnc_cover_eval_outdoor = {
		private _ret = _this call CP_orig_eval_outdoor;
		_this params ["_obj", "_isHardSource", "_unit", "_enemy", "_unitASL", "_threatASL", "_hasAnchor", "_area", "_grp", "_reservations", ["_maxTravel", 0], ["_ctx", []]];
		private _id = _unit getVariable ["CP_id", -1];
		if (_id >= 0 && { (_unit getVariable ["CP_role", "subj"]) == "subj" } && { !isNull _obj } && { _hasAnchor }) then {
			private _sceneWall = _unit getVariable ["CP_sceneWall", objNull];
			if (_obj == _sceneWall) then {
				private _origin = _unit getVariable ["CP_origin", [0,0,0]];
				private _bbox = boundingBoxReal [_obj, "FireGeometry"];
				_bbox params ["_bMin", "_bMax"];
				private _dx = (_bMax select 0) - (_bMin select 0);
				private _dy = (_bMax select 1) - (_bMin select 1);
				private _cx = ((_bMin select 0) + (_bMax select 0)) * 0.5;
				private _cy = ((_bMin select 1) + (_bMax select 1)) * 0.5;
				private _hx = _dx * 0.5;
				private _hy = _dy * 0.5;
				private _maxDim = _dx max _dy;
				private _endMargin = [0.55, 1.5] select (_maxDim >= 5);
				private _unitModel = _obj worldToModel (ASLToAGL _unitASL);
				private _threatModel = _obj worldToModel (ASLToAGL _threatASL);
				private _inset = (_hx - _endMargin) max 0;
				private _anchorX = ((_unitModel select 0) max (_cx - _inset)) min (_cx + _inset);
				private _side = [1, -1] select ((_threatModel select 1) > _cy);
				private _leeY = _cy + _side * (_hy + 0.85);
				private _xs = [_anchorX];
				if (_dx >= 3.0) then {
					{
						private _sx = (_x max (_cx - _inset)) min (_cx + _inset);
						if ((_xs findIf { abs (_x - _sx) < 0.8 }) == -1) then { _xs pushBack _sx; };
					} forEach [_anchorX + 2.0, _anchorX - 2.0];
				};
				private _stances = [_unit] call bcombat_fnc_cover_peek_stances;
				private _evalPt = {
					params ["_tag", "_mx", "_my"];
					private _ptASL = _obj modelToWorldWorld [_mx, _my, _bMin select 2];
					_ptASL set [2, getTerrainHeightASL _ptASL];
					private _ptAGL = ASLToAGL _ptASL;
					private _okDist = (_unitASL distance2D _ptASL >= 1.2) && { _maxTravel <= 0 || { _unitASL distance _ptASL <= _maxTravel } };
					private _okArea = (_area isEqualTo []) || { _ptAGL inArea _area };
					private _okClear = [_ptASL, _unit] call bcombat_fnc_cover_pos_clear;
					private _protLow = [_ptASL, 0.60, _threatASL, _unit, _enemy, _maxTravel > 0] call bcombat_fnc_cover_destination_protected;
					private _protFull = if (_protLow) then { [_ptASL, 1.35, _threatASL, _unit, _enemy, _maxTravel > 0] call bcombat_fnc_cover_destination_protected } else { false };
					private _appBonus = 0;
					if (_protLow && { _maxTravel > 0 }) then {
						private _app = _ptASL vectorAdd (vectorNormalized (_unitASL vectorDiff _ptASL));
						_app set [2, getTerrainHeightASL _app];
						if ([_app, 0.60, _threatASL, _unit, _enemy, true] call bcombat_fnc_cover_destination_protected) then {
							_appBonus = bcombat_cover_approach_bonus;
						};
					};
					private _hc = ["low", "full"] select _protFull;
					private _sc = if (_protLow) then {
						[_unitASL, _ptASL, _threatASL, true, "hard", _hc, false, _appBonus, _maxTravel > 0, _ctx] call bcombat_fnc_cover_score
					} else { -999 };
					private _engSt = if (_protLow && { _stances isNotEqualTo [] }) then {
						[_unit, _ptASL, _threatASL, _enemy, _stances, -1] call bcombat_fnc_cover_spot_engage_stance
					} else { "" };
					private _engGain = if (_engSt != "") then {
						bcombat_cover_fight_engage_bonus - ([0, bcombat_cover_fight_full_discount] select _protFull)
					} else { 0 };
					[_tag, [_ptASL vectorDiff _origin] call CP_vecRound, _mx call CP_round2, _my call CP_round2,
						_okDist, _okArea, _okClear, _protLow, _protFull, _appBonus, _sc call CP_round2, _engSt, (_sc + _engGain) call CP_round2]
				};
				private _audit = [];
				{
					_audit pushBack ([format ["stock_lee_%1", _forEachIndex], _x, _leeY] call _evalPt);
				} forEach _xs;
				private _endSide = [1, -1] select ((_threatModel select 0) > _cx);
				_audit pushBack (["stock_end", _cx + _endSide * (_hx + 0.85), _cy] call _evalPt);
				// Also probe hypothetical near-end lee points that _endMargin=1.5 excludes!
				{
					_x params ["_lbl", "_mx"];
					_audit pushBack ([_lbl, _mx, _leeY] call _evalPt);
				} forEach [
					["probe_end_m010_E", _cx + _hx - 0.10],
					["probe_end_m040_E", _cx + _hx - 0.40],
					["probe_end_m080_E", _cx + _hx - 0.80],
					["probe_end_m010_W", _cx - _hx + 0.10],
					["probe_end_m040_W", _cx - _hx + 0.40]
				];
				private _winPos = if (isNil "_ret") then { [] } else { [(AGLToASL (_ret select 0)) vectorDiff _origin] call CP_vecRound };
				private _winSc = if (isNil "_ret") then { -999 } else { (_ret select 4) call CP_round2 };
				["wallFunnel", _id, (time - CP_t0) call CP_round3, typeOf _obj, _maxDim call CP_round2, _endMargin, _maxTravel,
					_winPos, _winSc, _audit] call CP_log;
			};
		};
		_ret
	};
};

// Nine approach lanes testing Fight, Hold, and Evade across full (square, angled, oblique),
// damaged stepped 8m stone wall (heterogeneous height on ONE object!), 4m stone, raised and low walls.
// Subjects start in the OPEN east of the wall so they are truly exposed at t=0, acquire genuine
// personal sight of the enemy, and must run behind cover.
// [id, label, wallClass, wallDir, wallDz, subjStartRel, triggerKind, hasLeaderAnchor]
private _lanes = [
	[0, "fight_full_sq",       "Land_CncWall4_F",      0,   0.0,   [3.6, -4.5, 0], "loose", true],
	[1, "fight_full_ang30",    "Land_CncWall4_F",     30,   0.0,   [3.6, -4.5, 0], "loose", true],
	[2, "fight_damaged_8mD",   "Land_Stone_8mD_F",     0,   0.0,   [1.0, -5.0, 0], "loose", true],
	[3, "fight_stone4m_sq",    "Land_Stone_4m_F",      0,   0.0,   [3.1, -4.5, 0], "loose", true],
	[4, "hold_full_sq",        "Land_CncWall4_F",      0,   0.0,   [3.6, -4.5, 0], "halt",  true],
	[5, "hold_damaged_8mD",    "Land_Stone_8mD_F",     0,   0.0,   [1.0, -5.0, 0], "halt",  true],
	[6, "fight_raised",        "Land_Stone_4m_F",      0,  -0.65,  [3.1, -4.5, 0], "loose", true],
	[7, "fight_low",           "Land_BagFence_Long_F", 0,   0.0,   [2.6, -4.5, 0], "loose", true],
	[8, "evade_full_sq",       "Land_CncWall4_F",      0,   0.0,   [3.6, -4.5, 0], "close", true]
];

private _spawned = [];
private _objs = [];
private _allUnits = [];

{
	_x params ["_id", "_label", "_wClass", "_wDir", "_wDz", "_sRel", "_trig", "_hasLdr"];
	private _base = [1200 + (_id mod 3) * 3000, 1200 + floor (_id / 3) * 3000, 0];
	private _originASL = ATLToASL _base;
	private _wall = createVehicle [_wClass, _base vectorAdd [0, 0, _wDz], [], 0, "CAN_COLLIDE"];
	_wall setDir _wDir;
	_wall setPosATL (_base vectorAdd [0, 0, _wDz]);
	_objs pushBack _wall;

	private _wGrp = createGroup [west, true];
	private _ldr = objNull;
	if (_hasLdr) then {
		// Prone passive leader directly behind the wall center ([0, -12]) gives the subordinate an anchor
		// for a genuine cover hold without having LOS to the enemy or leaking target sightings into targetKnowledge.
		private _lPos = _base vectorAdd [0, -12, 0];
		_ldr = _wGrp createUnit ["B_Soldier_F", _lPos, [], 0, "NONE"];
		_ldr setPosATL _lPos;
		_ldr setDir 180;
		[_ldr] call BCB_prepPassive;
		_ldr disableAI "PATH";
		_ldr setUnitPos "DOWN";
		_ldr setUnitCombatMode "BLUE";
		[_ldr, _id] call BCB_watchTrialUnit;
		_allUnits pushBack _ldr;
	};

	private _uPos = _base vectorAdd _sRel;
	private _u = _wGrp createUnit ["B_Soldier_F", _uPos, [], 0, "NONE"];
	_u setPosATL _uPos;
	_u setDir 0;
	_u allowDamage false;
	_u allowFleeing 0;
	_u setVariable ["CP_sceneWall", _wall];
	_wGrp setBehaviour "COMBAT";
	_wGrp setCombatMode "YELLOW";
	_u setUnitCombatMode "YELLOW";
	if (!isNull _ldr) then { _u doFollow _ldr; };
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
	// Start opponent BLUE until stimulus so we control the exact first trigger cleanly!
	_eGrp setCombatMode "BLUE";
	_e setVariable ["CP_phase", "pre_stim"];
	[_e, _id] call BCB_watchTrialUnit;

	[_u, _id, _originASL, [_e], "subj"] call CP_watchSubject;
	[_e, 100 + _id, _originASL, [_u], "opp"] call CP_watchSubject;

	_allUnits append [_u, _e];
	_spawned pushBack [_id, _label, _base, _originASL, _u, _e, _wall, _sRel, _trig, _ldr];
	["lane", _id, _label, _wClass, _wDir, _wDz, _sRel, _trig] call CP_log;
} forEach _lanes;

{ [[_x, 8] call BCT_waitUnitInit, "same_wall_approach init"] call BCT_assertTrue; } forEach _allUnits;

// Disable halt cover for reactive lanes during setup; enable for halt lanes.
sleep 1.0;
{
	_x params ["_id", "_label", "_base", "_originASL", "_u", "_e", "", "_sRel", "_trig", "_ldr"];
	_u setPosATL (_base vectorAdd _sRel);
	_u setDir 0;
	_u reveal [_e, 4];
	_e reveal [_u, 4];
	// For halt lanes, prime the group's halt settle clock so halt_try fires promptly.
	if (_trig == "halt") then {
		[group _u] call bcombat_fnc_group_halt_state;
		_u setVariable ["bcombat_halt_next", -1];
	} else {
		// Prevent halt_try from firing before the scripted loose/close pass stimulus.
		_u setVariable ["bcombat_halt_next", time + 60];
	};
} forEach _spawned;

sleep 0.5;
CP_t0 = time;

// Deliver exact initial stimulus at t = 0:
isNil {
	{
		_x params ["_id", "", "", "", "_u", "_e", "", "", "_trig"];
		if (_trig == "loose") then {
			_u setVariable ["bcombat_suppression_time", -999];
			[_u, _e, getPosATL _e, 6] call bcombat_fnc_bullet_incoming;
		};
		if (_trig == "close") then {
			_u setVariable ["bcombat_suppression_time", -999];
			[_u, _e, getPosATL _e, 1] call bcombat_fnc_bullet_incoming;
		};
	} forEach _spawned;
};

// Enable live opponent fire at t = 1.5 s (after initial choice/launch), lull at 20 s,
// end at 32 s + leader moves at 34 s to observe hold release & rejoin.
private _window = 44.0;
private _step = 0;
private _phase = 0;
private _haltKicked = false;

while { time - CP_t0 < _window } do {
	private _t = time - CP_t0;

	if (!_haltKicked && { _t >= 3.2 }) then {
		_haltKicked = true;
		{
			_x params ["", "", "", "", "_u", "_e", "", "", "_trig"];
			if (_trig == "halt") then {
				[_u, _e, false] call bcombat_fnc_halt_try;
			};
		} forEach _spawned;
	};
	if (_phase == 0 && { _t >= 4.0 }) then {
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
	if (_phase == 1 && { _t >= 20.0 }) then {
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
	if (_phase == 2 && { _t >= 32.0 }) then {
		_phase = 3;
		{
			_x params ["_id", "", "_base", "", "_u", "_e", "", "", "", "_ldr"];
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

if (!isNil "CP_orig_eval_outdoor") then {
	bcombat_fnc_cover_eval_outdoor = CP_orig_eval_outdoor;
};

{
	_x params ["_id", "_label", "_base", "_originASL", "_u", "", "", "", "_trig", "_ldr"];
	["endpoint", _id, _label, _trig, alive _u,
		[(getPosASL _u) vectorDiff _originASL] call CP_vecRound,
		if (!isNull _ldr) then { (_u distance2D _ldr) call CP_round2 } else { -1 },
		stance _u, currentCommand _u, _u getVariable ["CP_shots", 0],
		[_u, "move"] call bcombat_fnc_owner_holds,
		_u getVariable ["bcombat_owner_log", []]] call CP_log;
} forEach _spawned;

["same_wall_approach"] call BCB_endIsolationCheck;
[_allUnits + _objs] call BCT_cleanup;
true
