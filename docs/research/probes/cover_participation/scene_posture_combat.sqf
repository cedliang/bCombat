// Part 3B: Combat challenge for native AdjustR/AdjustL, small animated step,
// short doMove peek, and vertical stance peek behind real full & raised walls.
// Tests:
//   - Marginal full-wall obstruction (0.30 m inside east shadow: x=2.38, y=-1.37 on Land_CncWall4_F)
//     vs Deep full-wall obstruction (1.00 m inside east shadow: x=1.68, y=-1.37)
//   - Does the adjustment generate genuine PERSONAL observation (targetKnowledge lastSeen update
//     from zero/stale sight) AND actual clear rifle fire past the wall corner?
//   - Free soldier vs genuine bCombat cover hold (owned STOP!) vs mission restrictions (PATH lock,
//     mission doStop, fixed MIDDLE stance).
//   - Also tests whether peeking out (micro-step / AdjustR) survives a subsequent mission doMove
//     or cover release cleanly!

call BCB_beginIsolationCheck;

// [id, label, wallClass, wallDz, startRel, setupKind, actionKind]
// setupKind: "free", "hold", "nopath", "dostop", "fix_middle"
// actionKind: "none", "adjR_act", "adjR_pm", "adjR_sw", "step_wlkR_08", "step_wlkR_15", "step_runR_04", "domove_09", "vert_up"
private _lanes = [
	// Marginal full-wall (x=2.38, 0.30 m inside east edge x=2.68): AdjustR shifts eye ~0.42-0.68 m right -> SHOULD CLEAR CORNER!
	[0,  "marg_free_ctrl",      "Land_CncWall4_F", 0.0, [2.38, -1.37, 0], "free",       "none"],
	[1,  "marg_free_adjR_act",  "Land_CncWall4_F", 0.0, [2.38, -1.37, 0], "free",       "adjR_act"],
	[2,  "marg_free_adjR_stand","Land_CncWall4_F", 0.0, [2.38, -1.37, 0], "free_up",    "adjR_act"],
	[3,  "marg_hold_ctrl",      "Land_CncWall4_F", 0.0, [2.38, -1.37, 0], "hold",       "none"],
	[4,  "marg_hold_adjR_act",  "Land_CncWall4_F", 0.0, [2.38, -1.37, 0], "hold",       "adjR_act"],
	[5,  "marg_hold_stepWlk",   "Land_CncWall4_F", 0.0, [2.38, -1.37, 0], "hold",       "step_wlkR_08"],
	[6,  "marg_nopath_adjR",    "Land_CncWall4_F", 0.0, [2.38, -1.37, 0], "nopath",     "adjR_act"],
	[7,  "marg_dostop_adjR",    "Land_CncWall4_F", 0.0, [2.38, -1.37, 0], "dostop",     "adjR_act"],
	// Deep full-wall (x=1.68, 1.00 m inside east edge x=2.68): AdjustR (~0.42-0.68m) CANNOT clear! Needs ~1.1m lateral step!
	[8,  "deep_hold_ctrl",      "Land_CncWall4_F", 0.0, [1.68, -1.37, 0], "hold",       "none"],
	[9,  "deep_hold_adjR_act",  "Land_CncWall4_F", 0.0, [1.68, -1.37, 0], "hold",       "adjR_act"],
	[10, "deep_hold_stepRun",   "Land_CncWall4_F", 0.0, [1.68, -1.37, 0], "hold",       "step_runR_04"],
	[11, "deep_hold_domove15",  "Land_CncWall4_F", 0.0, [1.68, -1.37, 0], "hold",       "domove_15"],
	[12, "deep_hold_hopStep",   "Land_CncWall4_F", 0.0, [1.68, -1.37, 0], "hold",       "hop_stepR_04"],
	// Vertical comparison behind solid raised cover (Land_Stone_4m_F dz=-0.65, h=1.14m, zero bottom gap)
	[13, "raised_hold_ctrl",    "Land_Stone_4m_F", -0.65, [1.05, -1.10, 0], "hold",   "none"],
	[14, "raised_hold_rawUp",   "Land_Stone_4m_F", -0.65, [1.05, -1.10, 0], "hold",   "vert_up"],
	[15, "raised_hold_peekVar", "Land_Stone_4m_F", -0.65, [1.05, -1.10, 0], "hold",   "vert_peekvar"],
	[16, "raised_nopath_vertUp","Land_Stone_4m_F", -0.65, [1.05, -1.10, 0], "nopath", "vert_up"]
];

private _spawned = [];
private _objs = [];
private _allUnits = [];

{
	_x params ["_id", "_label", "_wClass", "_wDz", "_sRel", "_setup", "_act"];
	private _base = [900 + (_id mod 5) * 1650, 900 + floor (_id / 5) * 1650, 0];
	private _originASL = ATLToASL _base;
	private _wall = createVehicle [_wClass, _base vectorAdd [0, 0, _wDz], [], 0, "CAN_COLLIDE"];
	_wall setDir 0;
	_wall setPosATL (_base vectorAdd [0, 0, _wDz]);
	_objs pushBack _wall;

	private _wGrp = createGroup [west, true];
	private _ldr = objNull;
	if (_setup == "hold") then {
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
	_wGrp setBehaviour "COMBAT";
	_wGrp setCombatMode "YELLOW";
	_wGrp enableAttack false;
	_u setUnitCombatMode "YELLOW";
	// Start crouched except free_up lane, via weak stance so bCombat can still manage it normally.
	if (_setup == "free_up") then {
		_u setUnitPosWeak "Up";
	} else {
		_u setUnitPosWeak "Middle";
	};
	if (_setup == "nopath") then { _u disableAI "PATH"; };
	// Keep every subject pinned in place during stance settling so formation follow never builds velocity before t=0.
	doStop _u;
	[_u, _id] call BCB_watchTrialUnit;

	// Armed opponent 80 m north, initially passive BLUE (visible standing target!) so we measure
	// pure personal observation (lastSeen update) AND actual clear firing past the corner without
	// random incoming suppression confounding the visibility check.
	private _eGrp = createGroup [east, true];
	private _ePos = _base vectorAdd [0, 80, 0];
	private _e = _eGrp createUnit ["O_Soldier_F", _ePos, [], 0, "NONE"];
	_e setPosATL _ePos;
	_e setDir 180;
	[_e] call BCB_prepPassive;
	_e disableAI "PATH";
	_e setUnitPos "UP";
	_e setVariable ["CP_phase", "visible_target"];
	[_e, _id] call BCB_watchTrialUnit;

	[_u, _id, _originASL, [_e], "subj"] call CP_watchSubject;
	[_e, 100 + _id, _originASL, [_u], "opp"] call CP_watchSubject;

	_allUnits append [_u, _e];
	_spawned pushBack [_id, _label, _base, _originASL, _u, _e, _wall, _sRel, _setup, _act, _ldr, 0];
	["lane", _id, _label, _wClass, _sRel, _setup, _act] call CP_log;
} forEach _lanes;

{ [[_x, 8] call BCT_waitUnitInit, "posture_combat init"] call BCT_assertTrue; } forEach _allUnits;
sleep 2.0;

// Seat exact positions, establish genuine bCombat cover hold where requested, and give ZERO personal sight!
// Note: we give group/shared reveal 1.5 (NOT personal sight) BEFORE starting so the AI knows an enemy is north
// (just like after taking cover!) but has personal lastSeen == -1 (or stale). Only genuine personal spotting
// around the corner can make unitKnows=true and lastSeen fresh!
{
	_x params ["_id", "_label", "_base", "_originASL", "_u", "_e", "_wall", "_sRel", "_setup", "_act", "_ldr"];
	private _uPos = _base vectorAdd _sRel;
	_u setPosATL _uPos;
	_u setVelocity [0, 0, 0];
	_u setDir 0;
	// Suppress Halt Cover during the controlled test so halt doesn't yank free soldiers away.
	_u setVariable ["bcombat_halt_next", time + 60];
	if (_setup in ["free", "free_up", "nopath"]) then {
		_u doFollow _u;
	};
	if (_setup == "hold") then {
		// Establish a genuine bCombat cover hold at the exact spot via owner record + doStop (exact same path as arrival).
		isNil {
			[_u, _uPos, "incoming fire", -1, false] call bcombat_fnc_cover_begin;
			[_u, _ldr, _uPos, [], false] call bcombat_fnc_cover_claim_move;
			doStop _u;
			[_u, "move", ["STOP", _uPos]] call bcombat_fnc_owner_note_issued;
			[_u, time + 20, time + 35, 20, _e] call bcombat_fnc_cover_hold_begin;
			[_u, "cover", "holding", "doStop", "fixture hold"] call bcombat_fnc_owner_log;
			[_u] call bcombat_fnc_cover_end_move;
		};
	};
	// Shared awareness of enemy (knowsAbout 1.5, NO personal sighting since wall blocks eye!).
	_u reveal [_e, 1.5];
	private _tk0 = _u targetKnowledge _e;
	private _prot0 = [_u, [_e]] call CP_evalProtection;
	private _vis0 = (([_u, "VIEW", _e] checkVisibility [eyePos _u, aimPos _e]) call CP_round3);
	["laneStart", _id, _label, stance _u, currentCommand _u, [_u, "move"] call bcombat_fnc_owner_holds,
		_prot0, _vis0, _tk0 select 1, _tk0 select 2] call CP_log;
} forEach _spawned;

sleep 0.5;
CP_t0 = time;
private _window = 24.0;
private _step = 0;

// Timeline:
//   0-3.0 s: baseline behind wall (verify blocked & no personal sight)
//   3.0 s: apply peek / adjustment mechanism
//   3.0-14.0 s: observe personal spotting (targetKnowledge lastSeen), aiming, actual firing past wall!
//  14.0 s: issue return/restore (for AdjustR / vert_up) or keep edge position (for step/domove)
//  17.0 s: issue mission doMove 15 m east to test interruption & mobility!
while { time - CP_t0 < _window } do {
	private _t = time - CP_t0;

	{
		_x params ["_id", "_label", "_base", "_originASL", "_u", "_e", "", "_sRel", "_setup", "_act", "_ldr", "_st"];
		if (_st == 0 && { _t >= 3.0 }) then {
			_x set [11, 1];
			switch (_act) do {
				case "adjR_act": { _u playActionNow "AdjustR"; };
				case "step_wlkR_08": { _u playMoveNow "AmovPknlMwlkSrasWrflDr"; };
				case "step_runR_04": { _u playMoveNow "AmovPknlMrunSrasWrflDr"; };
				case "hop_stepR_04": {
					// Direct-hop style micro-step: temporarily suppress MOVE/PATH while running lateral anim.
					_u disableAI "MOVE";
					_u disableAI "PATH";
					_u playMoveNow "AmovPknlMrunSrasWrflDr";
				};
				case "vert_up": {
					_u setUnitPosWeak "Up";
				};
				case "vert_peekvar": {
					_u setVariable ["bcombat_peek_stance", "Up"];
					_u setUnitPosWeak "Up";
					_u setVariable ["bcombat_stance", "Up"];
				};
				case "domove_15": {
					// Release owned STOP cleanly first if in hold, then issue short +1.5 m doMove (lands ~1.0 m right!).
					if (_setup == "hold") then {
						[_u, "cover", "released", "doMove", "peek out"] call bcombat_fnc_owner_log;
						[_u, "move"] call bcombat_fnc_owner_release;
					};
					_u doMove (_base vectorAdd [(_sRel select 0) + 1.50, _sRel select 1, 0]);
				};
			};
			["actEv", _id, _label, _t call CP_round3, "trigger", _act] call CP_log;
		};
		// Brake timed animated steps
		if (_st == 1 && { _act == "step_wlkR_08" } && { _t >= 4.0 }) then {
			_x set [11, 2];
			_u playMoveNow "AmovPknlMstpSrasWrflDnon";
			["actEv", _id, _label, _t call CP_round3, "brake_step"] call CP_log;
		};
		if (_st == 1 && { _act == "step_runR_04" } && { _t >= 3.45 }) then {
			_x set [11, 2];
			_u playMoveNow "AmovPknlMstpSrasWrflDnon";
			["actEv", _id, _label, _t call CP_round3, "brake_step"] call CP_log;
		};
		if (_st == 1 && { _act == "hop_stepR_04" } && { _t >= 3.35 }) then {
			_x set [11, 2];
			_u playMoveNow "AmovPknlMstpSrasWrflDnon";
			_u enableAI "MOVE";
			_u enableAI "PATH";
			["actEv", _id, _label, _t call CP_round3, "brake_hop_step"] call CP_log;
		};
		// Restore AdjustR / vert_up at t=14 s
		if (_st < 3 && { _act == "adjR_act" } && { _t >= 14.0 }) then {
			_x set [11, 3];
			_u playActionNow "AdjustL";
			["actEv", _id, _label, _t call CP_round3, "restore_adjL"] call CP_log;
		};
		if (_st < 3 && { _act == "vert_up" } && { _t >= 14.0 }) then {
			_x set [11, 3];
			_u setUnitPosWeak "Middle";
			["actEv", _id, _label, _t call CP_round3, "restore_mid"] call CP_log;
		};
		if (_st < 3 && { _act == "vert_peekvar" } && { _t >= 14.0 }) then {
			_x set [11, 3];
			_u setVariable ["bcombat_peek_stance", nil];
			_u setUnitPosWeak "Middle";
			_u setVariable ["bcombat_stance", "Middle"];
			["actEv", _id, _label, _t call CP_round3, "restore_peekvar"] call CP_log;
		};
		// Issue mission doMove at t=17 s on free/hold lanes
		if (_st < 4 && { _t >= 17.0 }) then {
			_x set [11, 4];
			if (_setup in ["free", "free_up", "hold"]) then {
				_u doMove (_base vectorAdd [15, -1.37, 0]);
				["order", _id, _t call CP_round3, "doMove", [15, -1.37, 0]] call CP_log;
			};
		};
	} forEach _spawned;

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
	_x params ["_id", "_label", "_base", "_originASL", "_u", "_e", "", "_sRel", "_setup", "_act"];
	private _pRel = [(getPosASL _u) vectorDiff _originASL] call CP_vecRound;
	["endpoint", _id, _label, _setup, _act, alive _u, _pRel,
		((getPosASL _u) distance2D (ATLToASL (_base vectorAdd _sRel))) call CP_round2,
		stance _u, animationState _u, currentCommand _u, _u getVariable ["CP_shots", 0],
		[_u, "move"] call bcombat_fnc_owner_holds] call CP_log;
} forEach _spawned;

["posture_combat"] call BCB_endIsolationCheck;
[_allUnits + _objs] call BCT_cleanup;
true
