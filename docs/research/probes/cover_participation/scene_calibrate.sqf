// Calibration + Part 3A native posture/adjust/lean/step pilot on stationary AI.
// 1. Measures exact boundingBoxReal & FireGeometry heights/widths of candidate walls.
// 2. Tests native AdjustL/R/U/D, Aadj states, Lean actions, vertical stance peek,
//    and small lateral animated step on stationary AI riflemen at 20 Hz.

private _allObjs = [];
private _allUnits = [];

// --- Part A: Wall geometry inventory ---
private _invBase = [1200, 1200, 0];
private _models = [
	"Land_CncWall4_F",
	"Land_Stone_8m_F",
	"Land_Stone_4m_F",
	"Land_Wall_IndCnc_4_F",
	"Land_CncBarrierMedium4_F",
	"Land_CncBarrierMedium_F",
	"Land_CncBarrier_F",
	"Land_BagFence_Long_F",
	"Land_HBarrier_5_F",
	"Land_HBarrier_3_F",
	"Land_Mil_WallBig_4m_F"
];
{
	private _pos = _invBase vectorAdd [_forEachIndex * 18, 0, 0];
	private _w = createVehicle [_x, _pos, [], 0, "CAN_COLLIDE"];
	_w setDir 0;
	_w setPosATL _pos;
	private _bbR = boundingBoxReal _w;
	private _bbF = boundingBoxReal [_w, "FireGeometry"];
	private _bbG = boundingBoxReal [_w, "Geometry"];
	private _fMin = _bbF select 0;
	private _fMax = _bbF select 1;
	private _dx = (_fMax select 0) - (_fMin select 0);
	private _dy = (_fMax select 1) - (_fMin select 1);
	private _dz = (_fMax select 2) - (_fMin select 2);
	private _topASL = _w modelToWorldWorld [((_fMin select 0)+(_fMax select 0))*0.5, ((_fMin select 1)+(_fMax select 1))*0.5, _fMax select 2];
	private _h = (_topASL select 2) - (getTerrainHeightASL _topASL);
	["wallModel", _x, !isNull _w, _dx call CP_round3, _dy call CP_round3, _dz call CP_round3, _h call CP_round3,
		_bbF, _bbG] call CP_log;
	_allObjs pushBack _w;
} forEach _models;

// --- Part B: Native posture & adjustment pilot (20 Hz, 8 s) ---
// Lanes are 40 m apart, no enemies, pure stationary AI riflemen (COMBAT, BLUE, no AUTOCOMBAT).
// Each lane: [label, startUnitPos, method, arg, restoreAt, interruptMoveAt]
private _cases = [
	["ctrl_stand",       "UP",     "none",           "",                             -1,  -1],
	["ctrl_crouch",      "MIDDLE", "none",           "",                             -1,  -1],
	["act_stand_adjL",   "UP",     "playAction",     "AdjustL",                      4.0, -1],
	["act_stand_adjR",   "UP",     "playAction",     "AdjustR",                      4.0, -1],
	["actN_stand_adjL",  "UP",     "playActionNow",  "AdjustL",                      4.0, -1],
	["actN_crouch_adjL", "MIDDLE", "playActionNow",  "AdjustL",                      4.0, -1],
	["actN_crouch_adjR", "MIDDLE", "playActionNow",  "AdjustR",                      4.0, -1],
	["pmN_stand_adjL",   "UP",     "playMoveNow",    "AadjPercMstpSrasWrflDleft",    4.0, -1],
	["pmN_stand_adjR",   "UP",     "playMoveNow",    "AadjPercMstpSrasWrflDright",   4.0, -1],
	["pmN_crouch_adjL",  "MIDDLE", "playMoveNow",    "AadjPknlMstpSrasWrflDleft",    4.0, -1],
	["pmN_crouch_adjR",  "MIDDLE", "playMoveNow",    "AadjPknlMstpSrasWrflDright",   4.0, -1],
	["pmN_crouch_adjU",  "MIDDLE", "playMoveNow",    "AadjPknlMstpSrasWrflDup",      4.0, -1],
	["pmN_prone_adjL",   "DOWN",   "playMoveNow",    "AadjPpneMstpSrasWrflDleft",    4.0, -1],
	["sw_crouch_adjL",   "MIDDLE", "switchMove",     "AadjPknlMstpSrasWrflDleft",    4.0, -1],
	["pmN_crouch_adjL_mv","MIDDLE","playMoveNow",    "AadjPknlMstpSrasWrflDleft",    -1,  4.0],
	["actN_leanL",       "UP",     "playActionNow",  "LeanLeft",                     4.0, -1],
	["vert_crouch_up",   "MIDDLE", "unitPos",        "UP",                           4.0, -1],
	["pmN_stepL_wlk",    "MIDDLE", "playMoveNow",    "AmovPknlMwlkSrasWrflDl",       1.2, -1],
	["pmN_stepR_wlk",    "MIDDLE", "playMoveNow",    "AmovPknlMwlkSrasWrflDr",       1.2, -1],
	["pmN_stepL_run",    "MIDDLE", "playMoveNow",    "AmovPknlMrunSrasWrflDl",       0.45,-1]
];

private _lanes = [];
{
	_x params ["_label", "_initPos", "_method", "_arg", "_restoreAt", "_moveAt"];
	private _base = [2000 + (_forEachIndex mod 5) * 60, 2000 + floor (_forEachIndex / 5) * 60, 0];
	private _grp = createGroup [west, true];
	private _u = _grp createUnit ["B_Soldier_F", _base, [], 0, "NONE"];
	_u setPosATL _base;
	_u setDir 0;
	[_u] call BCB_prepPassive;
	_u setUnitPos _initPos;
	_allUnits pushBack _u;
	_lanes pushBack [_forEachIndex, _label, _u, _base, _initPos, _method, _arg, _restoreAt, _moveAt, false, false];
} forEach _cases;

private _loaded = !isNil "bcombat_enable";
if (_loaded) then {
	{ [[_x, 8] call BCT_waitUnitInit, "calib unit init"] call BCT_assertTrue; } forEach _allUnits;
};
// Let initial stances settle cleanly.
sleep 2.5;

{
	_x params ["_id", "_label", "_u", "_base", "_initPos"];
	private _f0 = getPosASL _u;
	["laneInit", _id, _label, _initPos, stance _u, unitPos _u, animationState _u,
		[_u, eyePos _u] call CP_localOffset, [_u, aimPos _u] call CP_localOffset, getLeaning _u] call CP_log;
	_x set [3, _f0]; // store settled start ASL as origin
} forEach _lanes;

CP_t0 = time;
private _duration = 8.0;
private _dt = 0.05;
private _step = 0;

// Trigger actions at t = 0.50 s so we have 10 baseline frames before activation.
while { time - CP_t0 < _duration } do {
	private _t = time - CP_t0;
	{
		_x params ["_id", "_label", "_u", "_startASL", "_initPos", "_method", "_arg", "_restoreAt", "_moveAt", "_started", "_restored"];
		if (!_started && { _t >= 0.50 }) then {
			_x set [9, true];
			switch (_method) do {
				case "playAction": { _u playAction _arg; };
				case "playActionNow": { _u playActionNow _arg; };
				case "playMoveNow": { _u playMoveNow _arg; };
				case "switchMove": { _u switchMove _arg; };
				case "unitPos": { _u setUnitPos _arg; };
			};
			["actStart", _id, _label, _t call CP_round3, _method, _arg] call CP_log;
		};
		if (_started && { !_restored } && { _restoreAt > 0 } && { _t >= _restoreAt }) then {
			_x set [10, true];
			switch (_method) do {
				case "playAction";
				case "playActionNow": {
					private _rev = if (_arg == "AdjustL") then { "AdjustR" } else { if (_arg == "AdjustR") then { "AdjustL" } else { "Default" } };
					_u playActionNow _rev;
				};
				case "playMoveNow";
				case "switchMove": {
					private _back = switch (_initPos) do {
						case "UP": { "AmovPercMstpSrasWrflDnon" };
						case "DOWN": { "AmovPpneMstpSrasWrflDnon" };
						default { "AmovPknlMstpSrasWrflDnon" };
					};
					_u playMoveNow _back;
				};
				case "unitPos": { _u setUnitPos _initPos; };
			};
			["actRestore", _id, _label, _t call CP_round3] call CP_log;
		};
		if (_started && { !_restored } && { _moveAt > 0 } && { _t >= _moveAt }) then {
			_x set [10, true];
			private _dest = (ASLToAGL _startASL) vectorAdd [10, 0, 0];
			_u doMove _dest;
			["actInterruptMove", _id, _label, _t call CP_round3] call CP_log;
		};
		private _feet = getPosASL _u;
		private _disp = [_feet vectorDiff _startASL] call CP_vecRound;
		private _eyeLoc = [_u, eyePos _u] call CP_localOffset;
		private _aimLoc = [_u, aimPos _u] call CP_localOffset;
		private _eyeWorldRel = [(eyePos _u) vectorDiff _startASL] call CP_vecRound;
		["pose", _id, _step, _t call CP_round3, stance _u, unitPos _u, animationState _u,
			(getLeaning _u) call CP_round3, (getDir _u) call CP_round2, (vectorMagnitude velocity _u) call CP_round2,
			_disp, _eyeLoc, _aimLoc, _eyeWorldRel, currentCommand _u] call CP_log;
	} forEach _lanes;
	_step = _step + 1;
	sleep _dt;
};

[_allUnits + _allObjs] call BCT_cleanup;
true
