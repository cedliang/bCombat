// Part 3A: Controlled neutral feasibility study of native posture adjustments,
// leaning, vertical stance change, and small animated lateral steps on stationary AI.
// Tests:
//   - Standing & kneeling AdjustL/AdjustR via playActionNow vs playMoveNow vs switchMove
//   - High-crouch AdjustF (AadjPknlMstpSrasWrflDup) & prone AdjustL
//   - Repeated adjust/restore cycles (drift accumulation!)
//   - Interruption by a mission doMove (10 s observation window — does Aadj trap AI?)
//   - Interruption by incoming suppression (bCombat stance_set)
//   - Behaviour under disableAI "PATH" and disableAI "MOVE" (does Adjust step the feet anyway?)
//   - Neutral controls, native LeanLeft/LeanRight, vertical setUnitPosWeak, and small walk/run step.
// Samples at 20 Hz for 14 s. No combat or enemies (except 1 suppression-interruption lane).

private _allUnits = [];
// [id, label, initUnitPos, lockKind, method, arg, restoreMode, eventAt, eventKind]
// lockKind: "none", "nopath", "nomove", "dostop"
// eventKind: "restore", "domove", "cycle2", "none"
private _specs = [
	[0,  "ctrl_stand",          "UP",     "none",   "none",          "",                           "none",   -1,  "none"],
	[1,  "ctrl_crouch",         "MIDDLE", "none",   "none",          "",                           "none",   -1,  "none"],
	[2,  "actN_stand_L_rest",   "UP",     "none",   "playActionNow", "AdjustL",                    "actR",   3.5, "restore"],
	[3,  "actN_stand_R_rest",   "UP",     "none",   "playActionNow", "AdjustR",                    "actL",   3.5, "restore"],
	[4,  "actN_crouch_L_rest",  "MIDDLE", "none",   "playActionNow", "AdjustL",                    "actR",   3.5, "restore"],
	[5,  "actN_crouch_R_rest",  "MIDDLE", "none",   "playActionNow", "AdjustR",                    "actL",   3.5, "restore"],
	[6,  "actN_crouch_L_mv",    "MIDDLE", "none",   "playActionNow", "AdjustL",                    "none",   3.5, "domove"],
	[7,  "pmN_crouch_L_mv",     "MIDDLE", "none",   "playMoveNow",   "AadjPknlMstpSrasWrflDleft",  "none",   3.5, "domove"],
	[8,  "pmN_stand_R_mv",      "UP",     "none",   "playMoveNow",   "AadjPercMstpSrasWrflDright", "none",   3.5, "domove"],
	[9,  "actN_crouch_L_cyc3",  "MIDDLE", "none",   "playActionNow", "AdjustL",                    "actR",   3.0, "cycle3"],
	[10, "actN_stand_R_cyc3",   "UP",     "none",   "playActionNow", "AdjustR",                    "actL",   3.0, "cycle3"],
	[11, "actN_crouch_L_nopath","MIDDLE", "nopath", "playActionNow", "AdjustL",                    "actR",   3.5, "restore"],
	[12, "actN_crouch_L_nomove","MIDDLE", "nomove", "playActionNow", "AdjustL",                    "actR",   3.5, "restore"],
	[13, "actN_crouch_L_dostop","MIDDLE", "dostop", "playActionNow", "AdjustL",                    "actR",   3.5, "restore"],
	[14, "sw_crouch_L_mv",      "MIDDLE", "none",   "switchMove",    "AadjPknlMstpSrasWrflDleft",  "none",   3.5, "domove"],
	[15, "pmN_crouch_U_mv",     "MIDDLE", "none",   "playMoveNow",   "AadjPknlMstpSrasWrflDup",    "none",   3.5, "domove"],
	[16, "pmN_prone_L_rest",    "DOWN",   "none",   "playMoveNow",   "AadjPpneMstpSrasWrflDleft",  "pmBack", 3.5, "restore"],
	[17, "vert_crouch_up_mv",   "MIDDLE", "none",   "unitPosWeak",   "Up",                         "none",   3.5, "domove"],
	[18, "step_wlkR_10s",       "MIDDLE", "none",   "playMoveNow",   "AmovPknlMwlkSrasWrflDr",     "pmBack", 1.8, "restore"],
	[19, "step_runR_04s",       "MIDDLE", "none",   "playMoveNow",   "AmovPknlMrunSrasWrflDr",     "pmBack", 0.95,"restore"],
	[20, "step_wlkR_nopath",    "MIDDLE", "nopath", "playMoveNow",   "AmovPknlMwlkSrasWrflDr",     "pmBack", 1.8, "restore"],
	[21, "domove_10m_lat",      "MIDDLE", "none",   "doMoveLat",     "1.0",                        "none",   -1,  "none"],
	[22, "domove_15m_lat",      "MIDDLE", "none",   "doMoveLat",     "1.5",                        "none",   -1,  "none"],
	[23, "lean_action_L",       "UP",     "none",   "playActionNow", "LeanLeft",                   "none",   -1,  "none"]
];

private _lanes = [];
{
	_x params ["_id", "_label", "_initPos", "_lock", "_method", "_arg", "_restMode", "_evAt", "_evKind"];
	private _base = [1500 + (_id mod 6) * 50, 1500 + floor (_id / 6) * 50, 0];
	private _grp = createGroup [west, true];
	private _u = _grp createUnit ["B_Soldier_F", _base, [], 0, "NONE"];
	_u setPosATL _base;
	_u setDir 0;
	[_u] call BCB_prepPassive;
	_u setUnitPos _initPos;
	if (_lock == "nopath") then { _u disableAI "PATH"; };
	if (_lock == "nomove") then { _u disableAI "MOVE"; };
	_allUnits pushBack _u;
	_lanes pushBack [_id, _label, _u, _base, _initPos, _lock, _method, _arg, _restMode, _evAt, _evKind, 0];
} forEach _specs;

private _loaded = !isNil "bcombat_enable";
if (_loaded) then {
	{ [[_x, 8] call BCT_waitUnitInit, "posture_neutral init"] call BCT_assertTrue; } forEach _allUnits;
};
sleep 2.5;

{
	_x params ["_id", "_label", "_u", "_base", "_initPos", "_lock"];
	if (_lock == "dostop") then { doStop _u; };
	private _f0 = getPosASL _u;
	_x set [3, _f0];
	["lane", _id, _label, _initPos, _lock, _x select 6, _x select 7, _x select 10] call CP_log;
	["laneInit", _id, _label, stance _u, unitPos _u, animationState _u,
		[_u, eyePos _u] call CP_localOffset, [_u, aimPos _u] call CP_localOffset, getLeaning _u] call CP_log;
} forEach _lanes;

private _doRestore = {
	params ["_u", "_initPos", "_restMode"];
	switch (_restMode) do {
		case "actR": { _u playActionNow "AdjustR"; };
		case "actL": { _u playActionNow "AdjustL"; };
		case "pmBack": {
			private _back = switch (_initPos) do {
				case "UP": { "AmovPercMstpSrasWrflDnon" };
				case "DOWN": { "AmovPpneMstpSrasWrflDnon" };
				default { "AmovPknlMstpSrasWrflDnon" };
			};
			_u playMoveNow _back;
		};
	};
};

CP_t0 = time;
private _window = 14.0;
private _step = 0;

while { time - CP_t0 < _window } do {
	private _t = time - CP_t0;
	{
		_x params ["_id", "_label", "_u", "_startASL", "_initPos", "_lock", "_method", "_arg", "_restMode", "_evAt", "_evKind", "_stage"];
		if (_stage == 0 && { _t >= 0.50 }) then {
			_x set [11, 1];
			switch (_method) do {
				case "playActionNow": { _u playActionNow _arg; };
				case "playMoveNow": { _u playMoveNow _arg; };
				case "switchMove": { _u switchMove _arg; };
				case "unitPosWeak": { _u setUnitPosWeak _arg; };
				case "doMoveLat": { _u doMove ((ASLToAGL _startASL) vectorAdd [parseNumber _arg, 0, 0]); };
			};
			["ev", _id, _label, _t call CP_round3, "start", _method, _arg] call CP_log;
		};
		if (_stage == 1 && { _evAt > 0 } && { _t >= _evAt }) then {
			_x set [11, 2];
			switch (_evKind) do {
				case "restore": {
					[_u, _initPos, _restMode] call _doRestore;
					["ev", _id, _label, _t call CP_round3, "restore", _restMode] call CP_log;
				};
				case "domove": {
					_u doMove ((ASLToAGL _startASL) vectorAdd [12, 0, 0]);
					["ev", _id, _label, _t call CP_round3, "domove", 12] call CP_log;
				};
				case "cycle3": {
					[_u, _initPos, _restMode] call _doRestore;
					["ev", _id, _label, _t call CP_round3, "cyc1_restore"] call CP_log;
				};
			};
		};
		if (_evKind == "cycle3") then {
			if (_stage == 2 && { _t >= 5.0 }) then {
				_x set [11, 3];
				_u playActionNow _arg;
				["ev", _id, _label, _t call CP_round3, "cyc2_start"] call CP_log;
			};
			if (_stage == 3 && { _t >= 7.0 }) then {
				_x set [11, 4];
				[_u, _initPos, _restMode] call _doRestore;
				["ev", _id, _label, _t call CP_round3, "cyc2_restore"] call CP_log;
			};
			if (_stage == 4 && { _t >= 9.0 }) then {
				_x set [11, 5];
				_u playActionNow _arg;
				["ev", _id, _label, _t call CP_round3, "cyc3_start"] call CP_log;
			};
			if (_stage == 5 && { _t >= 11.0 }) then {
				_x set [11, 6];
				[_u, _initPos, _restMode] call _doRestore;
				["ev", _id, _label, _t call CP_round3, "cyc3_restore"] call CP_log;
			};
		};
		private _feet = getPosASL _u;
		private _disp = [_feet vectorDiff _startASL] call CP_vecRound;
		private _eyeLoc = [_u, eyePos _u] call CP_localOffset;
		private _eyeWld = [(eyePos _u) vectorDiff _startASL] call CP_vecRound;
		["pose", _id, _step, _t call CP_round3, stance _u, unitPos _u, animationState _u,
			(getLeaning _u) call CP_round3, (getDir _u) call CP_round2, (vectorMagnitude velocity _u) call CP_round2,
			_disp, _eyeLoc, _eyeWld, currentCommand _u, unitReady _u] call CP_log;
	} forEach _lanes;
	_step = _step + 1;
	sleep 0.05;
};

[_allUnits] call BCT_cleanup;
true
