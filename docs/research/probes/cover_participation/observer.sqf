// Read-only participation observer for cover_participation research.
// Strictly read-only on AI state: never reveals, targets, watches or mutates AI variables.
// Separates independent ground truth (non-person FIRE/GEOM rays at low/torso/head)
// from perceived AI state (targetKnowledge personal lastSeen vs lastEndangered).

CP_rows = [];
CP_t0 = 0;
CP_light = false;
CP_units = [];
CP_opps = [];
CP_hooksInstalled = false;

CP_log = {
	CP_rows pushBack _this;
};

CP_round3 = { (round (_this * 1000)) / 1000 };
CP_round2 = { (round (_this * 100)) / 100 };

CP_vecRound = {
	params ["_v"];
	[(_v select 0) call CP_round3, (_v select 1) call CP_round3, (_v select 2) call CP_round3]
};

// Project _ptASL - getPosASL _u into unit-local [right, forward, up] metres.
// In Arma, dir 0 = North [0,1,0], dir 90 = East [1,0,0].
CP_localOffset = {
	params ["_u", "_ptASL"];
	private _feet = getPosASL _u;
	private _rel = _ptASL vectorDiff _feet;
	private _d = getDir _u;
	private _s = sin _d;
	private _c = cos _d;
	private _rx = _rel select 0;
	private _ry = _rel select 1;
	private _right = _rx * _c - _ry * _s;
	private _fwd = _rx * _s + _ry * _c;
	[_right call CP_round3, _fwd call CP_round3, (_rel select 2) call CP_round3]
};

// Non-person FIRE/GEOM hard occlusion test from _fromASL to _toASL.
// Filters out CAManBase so squadmates never falsely count as ballistic cover.
// Returns [blocked, blockerLabel, hitDistFromTarget].
CP_hardBlocked = {
	params ["_fromASL", "_toASL", "_u", "_opp"];
	private _hits = lineIntersectsSurfaces [_fromASL, _toASL, _u, _opp, true, 4, "FIRE", "GEOM"];
	private _idx = _hits findIf {
		private _o = _x select 2;
		private _p = _x select 3;
		(isNull _o && { isNull _p }) || { !(_o isKindOf "CAManBase") && { !(_p isKindOf "CAManBase") } }
	};
	if (_idx >= 0) exitWith {
		private _h = _hits select _idx;
		private _ho = _h select 3;
		if (isNull _ho) then { _ho = _h select 2; };
		private _lbl = if (isNull _ho) then { "terrain" } else {
			private _t = typeOf _ho;
			if (_t != "") then { _t } else { "mapObj" }
		};
		[true, _lbl, ((_h select 0) vectorDistance _toASL) call CP_round2]
	};
	if (terrainIntersectASL [_fromASL, _toASL]) exitWith { [true, "terrain", 0] };
	[false, "", -1]
};

// Short 2.5 m muzzle clearance probe from actual aimPos toward _targetASL (non-person FIRE/GEOM).
CP_muzzleClear = {
	params ["_u", "_targetASL", "_opp"];
	private _from = aimPos _u;
	private _diff = _targetASL vectorDiff _from;
	if (vectorMagnitude _diff < 0.05) exitWith { true };
	private _to = _from vectorAdd ((vectorNormalized _diff) vectorMultiply 2.5);
	!(([_from, _to, _u, _opp] call CP_hardBlocked) select 0)
};

// Evaluate protection against a list of living hostile opponents.
// Protected means ALL living hostile opponents are blocked (or 0 living opponents -> null).
// Returns [lowProtected, torsoProtected, headProtected, legacyChestProtected, anyOppLive, torsoBlocker].
CP_evalProtection = {
	params ["_u", "_opps"];
	private _live = _opps select { !isNull _x && { alive _x } && { !captive _x } };
	if (_live isEqualTo []) exitWith { [-1, -1, -1, -1, 0, ""] };
	private _feet = getPosASL _u;
	private _lowPt = _feet vectorAdd [0, 0, 0.60];
	private _torsoPt = aimPos _u;
	private _headPt = eyePos _u;
	private _lowAll = true;
	private _torsoAll = true;
	private _headAll = true;
	private _legacyAll = true;
	private _blocker = "";
	{
		private _opp = _x;
		private _oEye = eyePos _opp;
		if (_lowAll) then {
			if !(([_oEye, _lowPt, _u, _opp] call CP_hardBlocked) select 0) then { _lowAll = false; };
		};
		if (_torsoAll) then {
			([_oEye, _torsoPt, _u, _opp] call CP_hardBlocked) params ["_b", "_lbl"];
			if (!_b) then { _torsoAll = false; } else { if (_blocker == "") then { _blocker = _lbl; }; };
		};
		if (_headAll) then {
			if !(([_oEye, _headPt, _u, _opp] call CP_hardBlocked) select 0) then { _headAll = false; };
		};
		if (_legacyAll) then {
			if ([_u, _opp] call BCB_isExposed) then { _legacyAll = false; };
		};
	} forEach _live;
	[parseNumber _lowAll, parseNumber _torsoAll, parseNumber _headAll, parseNumber _legacyAll, count _live, _blocker]
};

// Attach read-only event handlers to a tracked subject or opponent.
CP_watchSubject = {
	params ["_u", "_id", "_originASL", "_opps", ["_role", "subj"]];
	_u setVariable ["CP_id", _id];
	_u setVariable ["CP_origin", _originASL];
	_u setVariable ["CP_opps", _opps];
	_u setVariable ["CP_role", _role];
	_u setVariable ["CP_lastShot", -1e6];
	_u setVariable ["CP_shots", 0];
	_u addEventHandler ["FiredMan", {
		params ["_u", "_weapon", "", "", "", "", "_proj"];
		private _id = _u getVariable ["CP_id", -1];
		private _tRel = (time - CP_t0) call CP_round3;
		private _isThrow = _weapon == "Throw";
		_u setVariable ["CP_lastShot", time];
		if (!_isThrow) then { _u setVariable ["CP_shots", (_u getVariable ["CP_shots", 0]) + 1]; };
		private _role = _u getVariable ["CP_role", "subj"];
		if (_role == "opp") exitWith {
			["oppShot", _id, _tRel, _isThrow, stance _u] call CP_log;
		};
		private _opps = _u getVariable ["CP_opps", []];
		private _origin = _u getVariable ["CP_origin", [0,0,0]];
		private _posRel = [(getPosASL _u) vectorDiff _origin] call CP_vecRound;
		private _eyeLoc = [_u, eyePos _u] call CP_localOffset;
		private _prot = if (CP_light) then { [-1,-1,-1,-1,-1,""] } else { [_u, _opps] call CP_evalProtection };
		private _eyeVis = -1;
		private _muzClr = -1;
		private _primaryOpp = _opps param [0, objNull];
		if (!CP_light && { !isNull _primaryOpp } && { alive _primaryOpp }) then {
			_eyeVis = (([_u, "VIEW", _primaryOpp] checkVisibility [eyePos _u, aimPos _primaryOpp]) call CP_round3);
			if (!isNull _proj) then {
				private _pPos = getPosASL _proj;
				private _pVel = velocity _proj;
				private _pDir = if (vectorMagnitude _pVel > 1) then { vectorNormalized _pVel } else { vectorNormalized ((aimPos _primaryOpp) vectorDiff _pPos) };
				_muzClr = parseNumber !(([_pPos, _pPos vectorAdd (_pDir vectorMultiply 3.0), _u, _primaryOpp] call CP_hardBlocked) select 0);
			} else {
				_muzClr = parseNumber ([_u, aimPos _primaryOpp, _primaryOpp] call CP_muzzleClear);
			};
		};
		private _loaded = !isNil "bcombat_fnc_task_get_name";
		private _taskName = if (_loaded) then { [_u] call bcombat_fnc_task_get_name } else { "" };
		private _holds = if (_loaded) then { [_u, "move"] call bcombat_fnc_owner_holds } else { false };
		private _peek = _u getVariable ["bcombat_peek_stance", ""];
		["shot", _id, _tRel, _isThrow, stance _u, _prot select 0, _prot select 1, _prot select 2, _prot select 3,
			_eyeVis, _muzClr, _holds, _taskName, _peek, animationState _u, _posRel, _eyeLoc] call CP_log;
	}];
	_u addEventHandler ["Suppressed", {
		params ["_u", "_dist", "_shooter"];
		if ((_u getVariable ["CP_role", "subj"]) == "opp") exitWith {};
		["sup", _u getVariable ["CP_id", -1], (time - CP_t0) call CP_round3, _dist call CP_round2,
			if (isNull _shooter) then { -1 } else { _shooter getVariable ["CP_id", -1] }] call CP_log;
	}];
	_u addEventHandler ["Hit", {
		params ["_u", "", "_dmg"];
		if ((_u getVariable ["CP_role", "subj"]) == "opp") exitWith {};
		["hit", _u getVariable ["CP_id", -1], (time - CP_t0) call CP_round3, _dmg call CP_round3] call CP_log;
	}];
	if (_role == "subj") then {
		CP_units pushBack _u;
	} else {
		CP_opps pushBack _u;
	};
};

// Sample one subject at tick _step. Strictly read-only.
CP_sampleSubject = {
	params ["_u", "_step", "_tRel"];
	private _id = _u getVariable ["CP_id", -1];
	private _origin = _u getVariable ["CP_origin", [0,0,0]];
	private _opps = _u getVariable ["CP_opps", []];
	if (isNull _u || { !alive _u }) exitWith {
		["obs", _id, _step, _tRel, false] call CP_log;
	};
	private _feet = getPosASL _u;
	private _posRel = [_feet vectorDiff _origin] call CP_vecRound;
	private _eyeLoc = [_u, eyePos _u] call CP_localOffset;
	private _aimLoc = [_u, aimPos _u] call CP_localOffset;
	private _spd = (vectorMagnitude velocity _u) call CP_round2;
	private _dir = (getDir _u) call CP_round2;
	private _lean = (getLeaning _u) call CP_round3;
	private _cmd = currentCommand _u;
	(expectedDestination _u) params [["_planPos", []], ["_planMode", ""]];
	private _planDist = if (_planPos isEqualType [] && { count _planPos >= 2 } && { (_planPos select [0,2]) isNotEqualTo [0,0] }) then {
		(_u distance2D _planPos) call CP_round2
	} else { -1 };

	private _loaded = !isNil "bcombat_fnc_task_get_name";
	private _taskName = if (_loaded) then { [_u] call bcombat_fnc_task_get_name } else { "" };
	private _taskPrio = if (_taskName != "") then { (_u getVariable ["bcombat_task", []]) param [2, -1] } else { -1 };
	private _covMove = if (_loaded) then { [_u] call bcombat_fnc_cover_moving } else { false };
	private _holds = if (_loaded) then { [_u, "move"] call bcombat_fnc_owner_holds } else { false };
	private _hop = if (_loaded) then { [_u] call bcombat_fnc_hop_active } else { false };
	private _peek = _u getVariable ["bcombat_peek_stance", ""];
	private _bcSt = _u getVariable ["bcombat_stance", ""];
	private _sup = (_u getVariable ["bcombat_suppression_level", 0]) call CP_round2;
	private _natSup = (getSuppression _u) call CP_round3;
	private _ini = _u getVariable ["bcombat_initiative", [-1, 0, ""]];
	private _bcState = [_taskName, _taskPrio, _covMove, _holds, _hop, _peek, _bcSt, _sup, _natSup, _ini param [2, ""], _ini param [1, 0]];

	private _prot = [_u, _opps] call CP_evalProtection;

	// Personal knowledge & visual line relative to primary opponent (or nearest living opponent).
	private _opp = _opps param [0, objNull];
	private _liveOpps = _opps select { !isNull _x && { alive _x } && { !captive _x } };
	if ((isNull _opp || { !alive _opp } || { captive _opp }) && { _liveOpps isNotEqualTo [] }) then {
		_opp = _liveOpps select 0;
	};
	private _tkOut = [false, false, -1, -1, -1, -1];
	private _ka = 0;
	private _eyeVis = -1;
	private _muzClr = -1;
	private _asg = false;
	private _atk = false;
	private _oppOut = [false, false, "none", [0,0,0], -1, -1];
	if (!isNull _opp && { alive _opp }) then {
		private _raw = _u targetKnowledge _opp;
		_raw params ["_gKnows", "_uKnows", "_lastSeen", "_lastEnd", "", "_err", "_pPos"];
		private _seenAge = if (_lastSeen > 0) then { ((time - _lastSeen) max 0) call CP_round2 } else { -1 };
		private _endAge = if (_lastEnd > 0) then { ((time - _lastEnd) max 0) call CP_round2 } else { -1 };
		private _posErr = if (_pPos isEqualType [] && { count _pPos == 3 } && { _pPos isNotEqualTo [0,0,0] }) then {
			(_pPos distance2D (getPosASL _opp)) call CP_round2
		} else { -1 };
		_tkOut = [_gKnows, _uKnows, _seenAge, _endAge, _err call CP_round2, _posErr];
		_ka = (_u knowsAbout _opp) call CP_round2;
		_eyeVis = (([_u, "VIEW", _opp] checkVisibility [eyePos _u, aimPos _opp]) call CP_round3);
		_muzClr = parseNumber ([_u, aimPos _opp, _opp] call CP_muzzleClear);
		_asg = (assignedTarget _u) == _opp;
		_atk = (getAttackTarget _u) == _opp;
		private _oShotAge = if ((_opp getVariable ["CP_lastShot", -1e6]) > -1e5) then { (time - (_opp getVariable "CP_lastShot")) call CP_round2 } else { -1 };
		private _oVis = (([_opp, "VIEW", _u] checkVisibility [eyePos _opp, aimPos _u]) call CP_round3);
		_oppOut = [alive _opp, captive _opp, _opp getVariable ["CP_phase", "active"],
			[(getPosASL _opp) vectorDiff _origin] call CP_vecRound, _oShotAge, _oVis];
	};

	["obs", _id, _step, _tRel, true, _posRel, _eyeLoc, _aimLoc, _spd, _dir,
		stance _u, unitPos _u, animationState _u, _lean, _cmd, _planMode, _planDist,
		_bcState, _prot, _tkOut, _ka, _eyeVis, _muzClr, _asg, _atk, _oppOut] call CP_log;
};

// Install read-only bCombat owner_log and cover_choose observers (skipped in --light mode).
CP_installHooks = {
	if (CP_hooksInstalled || { CP_light } || { isNil "bcombat_fnc_owner_log" }) exitWith {};
	CP_hooksInstalled = true;

	CP_orig_owner_log = bcombat_fnc_owner_log;
	bcombat_fnc_owner_log = {
		_this call CP_orig_owner_log;
		private _u = _this select 0;
		private _id = _u getVariable ["CP_id", -1];
		if (_id >= 0 && { (_u getVariable ["CP_role", "subj"]) == "subj" }) then {
			private _origin = _u getVariable ["CP_origin", [0,0,0]];
			private _entry = (_u getVariable ["bcombat_owner_log", []]) select -1;
			private _goal = [_u] call bcombat_fnc_cover_target;
			private _goalRel = if (_goal isEqualTo []) then { [] } else { [(AGLToASL _goal) vectorDiff _origin] call CP_vecRound };
			["owner", _id, (time - CP_t0) call CP_round3, _entry,
				[(getPosASL _u) vectorDiff _origin] call CP_vecRound, _goalRel, diag_frameNo] call CP_log;
		};
	};

	CP_orig_cover_choose = bcombat_fnc_cover_choose;
	bcombat_fnc_cover_choose = {
		private _s = _this select 0;
		private _u = _s get "unit";
		private _id = _u getVariable ["CP_id", -1];
		private _res = _this call CP_orig_cover_choose;
		if (_id >= 0 && { (_u getVariable ["CP_role", "subj"]) == "subj" }) then {
			_res params ["_win", "_options", "", "_counts"];
			private _origin = _u getVariable ["CP_origin", [0,0,0]];
			private _opts = _options apply {
				_x params ["_k", "_sc", "_pl"];
				if (_k in ["press", "smoke"]) then {
					[_k, _sc call CP_round2]
				} else {
					private _m = _pl select 3;
					private _terms = _m getOrDefault ["terms", createHashMap];
					[_k, _sc call CP_round2, [(AGLToASL (_pl select 0)) vectorDiff _origin] call CP_vecRound,
						_m getOrDefault ["height", ""], _m getOrDefault ["engage", ""],
						_m getOrDefault ["engageStatus", ""], (_terms getOrDefault ["engage", 0]) call CP_round2,
						(_terms getOrDefault ["bonus", 0]) call CP_round2, (_terms getOrDefault ["path", 0]) call CP_round2]
				}
			};
			private _winDest = if ((_win select 0) == "cover") then {
				[(AGLToASL ((_win select 2) select 0)) vectorDiff _origin] call CP_vecRound
			} else { [] };
			["choose", _id, (time - CP_t0) call CP_round3, _s get "trigger", _s get "search", _s get "intent",
				_s get "source", _s get "order", _s get "suppression", _counts, _win select 0, (_win select 1) call CP_round2,
				_winDest, _opts] call CP_log;
		};
		_res
	};
};

// Emit all buffered rows cleanly after observation finishes.
CP_flushRows = {
	{
		diag_log text format ["[BCR] %1", _x];
	} forEach CP_rows;
	CP_rows = [];
};
