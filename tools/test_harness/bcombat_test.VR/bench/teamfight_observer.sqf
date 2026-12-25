// Shared multi-squad teamfight observer for opt-in benchmarks.
// Read-only with respect to gameplay: it never issues AI commands, never calls reveal,
// never sets a bcombat_* setting or unit variable and never feeds ground truth back into
// soldier decisions. Its own state is BTF_* only. A scenario that sets "timeSearches" asks
// for the one write into the mod: a pass-through timer around bcombat_fnc_cover_evaluate for
// the length of the fight (search counts in BTF_PERF), restored afterwards. Off by default.
// In full mode it also raises the mod's own event that switches the action records on for the
// fight and off after it (lib/action.sqf), unless `ab --action-records` left them off for its
// side. The records are the mod's and tell what a soldier knew. What the observer sees of an arrival
// goes into BTF_ACTEFF under the same id, and the mod never reads it.
// Compatible with current master, v1.25 (527e4d9) and later prototypes through guarded
// variable and function lookups.

// Written into BTF_META so that a reader can tell which records a log holds. Raise it with every
// change to what the observer logs or costs. 1: the observer before this number was logged.
// 2: BTF_LEAD, and searches timed only on request.
// 3: action records on in the mod where it has them, BTF_ACTEFF, the netId at the end of a BTF_ROSTER entry and the
// records' level at the end of BTF_META.
// 4: BTF_ACTEFF counts his enemies. Up to 3 it counted the soldiers of his own side, and readers leave it out.
BTF_observerVersion = 4;

BTF_round1 = { (round ((_this) * 10)) / 10 };
BTF_round2 = { (round ((_this) * 100)) / 100 };
BTF_cleanStr = {
	private _s = if (_this isEqualType "") then { _this } else { str _this };
	((_s splitString """") joinString "'")
};

BTF_emitTag = {
	params ["_tag", "_payload"];
	private _line = format ["[%1] %2", _tag, _payload];
	[count _line < 960, format ["BTF line exceeded diag_log budget (%1 bytes): %2", count _line, _tag]] call BCT_assertTrue;
	diag_log _line;
};

BTF_stanceCode = {
	switch (stance _this) do {
		case "STAND": { 0 };
		case "CROUCH": { 1 };
		case "PRONE": { 2 };
		default { 3 };
	}
};

// Behaviour names as numbers for the squad line: CARELESS 0, SAFE 1, AWARE 2, COMBAT 3, STEALTH 4, other 5.
BTF_behCode = {
	switch (_this) do {
		case "CARELESS": { 0 };
		case "SAFE": { 1 };
		case "AWARE": { 2 };
		case "COMBAT": { 3 };
		case "STEALTH": { 4 };
		default { 5 };
	}
};

// expectedDestination planning modes as numbers for BTF_LEAD.
BTF_planCode = {
	switch (toUpper _this) do {
		case "DONOTPLAN": { 0 };
		case "DONOTPLANFORMATION": { 1 };
		case "LEADER PLANNED": { 2 };
		case "LEADER DIRECT": { 3 };
		case "FORMATION PLANNED": { 4 };
		case "VEHICLE PLANNED": { 5 };
		default { 6 };
	}
};

// Number of a soldier in this fight, -1 for nobody or a stranger.
BTF_uidOf = { if (isNull _this) then { -1 } else { _this getVariable ["BTF_uid", -1] } };

BTF_cmdCode = {
	switch (currentCommand _this) do {
		case "": { 0 };
		case "MOVE": { 1 };
		case "STOP": { 2 };
		case "ATTACK";
		case "ATTACKFIRE";
		case "ATTACK AND FIRE": { 3 };
		case "FIRE": { 4 };
		case "HIDE": { 5 };
		case "HEAL";
		case "HEAL SELF": { 6 };
		default { 7 };
	}
};

BTF_taskState = {
	params ["_u"];
	private _tname = if (!isNil "bcombat_fnc_task_get_name") then { [_u] call bcombat_fnc_task_get_name } else { "" };
	private _rec = _u getVariable "bcombat_owner";
	private _hasMoveClaim = !isNil "_rec" && { "move" in (_rec getOrDefault ["claims", createHashMap]) };
	private _cov = if (!isNil "_rec") then { _rec getOrDefault ["cover", createHashMap] } else { createHashMap };
	private _isMovingCov = (_cov getOrDefault ["movingTo", []]) isNotEqualTo [];
	private _isHold = count (_cov getOrDefault ["hold", []]) >= 4;
	private _isScout = !isNil "_rec" && { count (_rec getOrDefault ["scout", createHashMap]) > 0 };
	private _code = switch (true) do {
		case (_tname == "bcombat_fnc_task_move_to_cover" || { _isMovingCov }): { 1 };
		case (_isHold): { 2 };
		case (_tname == "bcombat_fnc_task_fire"): { 3 };
		case (_tname == "bcombat_fnc_task_peek"): { 4 };
		case (_tname == "bcombat_fnc_task_throw"): { 5 };
		case (_isScout): { 6 };
		case (_tname != ""): { 7 };
		default { 0 };
	};
	[_code, _hasMoveClaim, _isMovingCov, _isHold, _tname]
};

// Independent observer torso screening against a specific enemy eyePos (0..3 torso bones occluded).
BTF_torsoScreen = {
	params ["_u", "_enemy"];
	if (isNull _enemy || { !alive _enemy } || { !alive _u }) exitWith { 0 };
	private _from = eyePos _enemy;
	{
		private _to = _u modelToWorldWorld (_u selectionPosition [_x, "HitPoints"]);
		(lineIntersectsSurfaces [_from, _to, _u, _enemy, true, 1, "FIRE", "GEOM"]) isNotEqualTo []
	} count ["pelvis", "spine2", "spine3"]
};

// What the enemy can see of a soldier, for BTF_ACTEFF: how many living enemies know of him, and from how many of
// those fewer than two of his three torso bones are hidden. [-1, -1] for a dead man.
BTF_actTruth = {
	params ["_u"];
	if (!alive _u) exitWith { [-1, -1] };
	private _knowers = (BTF_actSides select ([0, 1] select (_u getVariable ["BTF_isAtk", false]))) select { alive _x && { _x knowsAbout _u > 0 } };
	[count _knowers, { ([_u, _x] call BTF_torsoScreen) < 2 } count _knowers]
};

// Choose primary threat (recent shooter within 10 s, else nearest alive enemy within 350 m)
// and check both torso screening and flank exposure against up to 2 other close enemies.
BTF_evalProtection = {
	params ["_u", "_liveEnemies", "_lastShooter", "_lastSupAt", "_now"];
	if (_liveEnemies isEqualTo [] || { !alive _u }) exitWith { [0, false, objNull] };
	private _primary = objNull;
	if (!isNull _lastShooter && { alive _lastShooter } && { _now - _lastSupAt <= 10 } && { _u distance2D _lastShooter <= 400 }) then {
		_primary = _lastShooter;
	} else {
		private _bestD = 350;
		{
			private _d = _u distance2D _x;
			if (_d < _bestD) then { _bestD = _d; _primary = _x; };
		} forEach _liveEnemies;
	};
	if (isNull _primary) exitWith { [0, false, objNull] };
	private _scr = [_u, _primary] call BTF_torsoScreen;
	private _flankExp = false;
	if (_scr >= 2) then {
		private _checked = 0;
		private _uChest = _u modelToWorldWorld (_u selectionPosition ["spine2", "HitPoints"]);
		{
			if (_x != _primary && { _u distance2D _x <= 250 }) then {
				if ((lineIntersectsSurfaces [eyePos _x, _uChest, _u, _x, true, 1, "FIRE", "GEOM"]) isEqualTo []) exitWith {
					_flankExp = true;
				};
				_checked = _checked + 1;
				if (_checked >= 2) exitWith {};
			};
		} forEach _liveEnemies;
	};
	[_scr, _flankExp, _primary]
};

// Separate observer sight opportunity (geometric visibility to up to 3 nearest enemies or assigned target)
// from soldier's own fresh personal observation (verified targetKnowledge + visibility).
// Also return soldier's primary perceived point and stale-target distance for ground-truth vs knowledge checks.
BTF_evalSightAndKnowledge = {
	params ["_u", "_liveEnemies", "_allEnemies", "_now"];
	if (!alive _u) exitWith { [false, false, [], -1, objNull, -1] };
	private _eyes = eyePos _u;
	private _cand = [];
	private _assigned = assignedTarget _u;
	if (!isNull _assigned && { alive _assigned } && { _assigned in _liveEnemies }) then {
		_cand pushBack _assigned;
	};
	private _atk = getAttackTarget _u;
	if (!isNull _atk && { alive _atk } && { _atk in _liveEnemies } && { !(_atk in _cand) }) then {
		_cand pushBack _atk;
	};
	// Add nearest up to 3 alive enemies within 300 m.
	private _dists = [];
	{
		private _d = _u distance2D _x;
		if (_d <= 300) then { _dists pushBack [_d, _x]; };
	} forEach _liveEnemies;
	_dists sort true;
	{
		private _e = _x select 1;
		if !(_e in _cand) then { _cand pushBack _e; };
		if (count _cand >= 3) exitWith {};
	} forEach _dists;

	private _opp = false;
	private _pers = false;
	private _seenEnemy = objNull;
	// Visibility of the assigned target, which is checked first when it lives. -1 without one.
	private _assignedVis = -1;
	{
		private _e = _x;
		private _vis = ([_u, "VIEW", _e] checkVisibility [_eyes, aimPos _e]) max ([_u, "VIEW", _e] checkVisibility [_eyes, eyePos _e]);
		if (_e isEqualTo _assigned) then { _assignedVis = _vis; };
		if (_vis > 0.35) then {
			_opp = true;
			private _tk = _u targetKnowledge _e;
			if ((_tk param [1, false]) && { (_tk param [2, -1]) > 0 } && { _now - (_tk select 2) <= 3.0 }) then {
				private _repPos = _tk param [6, [0, 0, 0]];
				if ((_repPos distance2D _e) < 5.0) then {
					_pers = true;
					if (isNull _seenEnemy) then { _seenEnemy = _e; };
				};
			};
		};
		if (_opp && { _pers }) exitWith {};
	} forEach _cand;

	// Soldier's own perceived primary enemy position (for replay ghost & stale-point detection).
	private _focus = if (!isNull _seenEnemy) then { _seenEnemy } else {
		if (!isNull _atk && { _atk in _allEnemies }) then { _atk } else {
			if (!isNull _assigned && { _assigned in _allEnemies }) then { _assigned } else {
				_u findNearestEnemy _u
			}
		}
	};
	private _percPos = [];
	private _staleDist = -1;
	if (!isNull _focus && { _focus in _allEnemies }) then {
		private _tk = _u targetKnowledge _focus;
		private _rp = _tk param [6, [0, 0, 0]];
		if (_rp isNotEqualTo [0, 0, 0] && { (_tk param [0, false]) || { _tk param [1, false] } }) then {
			_percPos = _rp;
			if (!alive _focus) then {
				_staleDist = 999;
			} else {
				_staleDist = _rp distance2D _focus;
			};
		};
	};
	[_opp, _pers, _percPos, _staleDist, _focus, _assignedVis]
};

// Percentile helper on a bucketed histogram (bucket upper edges in ms).
BTF_histPercentile = {
	params ["_counts", "_edges", "_q"];
	private _total = 0;
	{ _total = _total + _x; } forEach _counts;
	if (_total == 0) exitWith { 0 };
	private _target = _total * _q;
	private _acc = 0;
	private _res = _edges select ((count _edges) - 1);
	{
		_acc = _acc + _x;
		if (_acc >= _target) exitWith { _res = _edges select _forEachIndex; };
	} forEach _counts;
	_res
};

// Run a complete teamfight observation window over configured squads.
// _cfg HashMap keys:
//   "bench", "scenario", "world", "orientation", "origin", "window", "mode" ("full"|"minimal"),
//   "squads" (array of HashMaps: name, role, isAtk, side, group, units, initPos, goalPos, axisDir,
//             combatMode, formation, editTime, editGoalPos, editAxisDir, shifts),
//   "objects" (array of [class, posATL, dir, w, l, h, kind]),
//   "events" (optional scheduled scenario hooks: array of [timeSec, code, label]),
//   "timeSearches" (optional, default false: wrap bcombat_fnc_cover_evaluate with a timer, full mode only)
BTF_runObservedFight = {
	params ["_cfg"];
	private _scenario = _cfg get "scenario";
	private _world = _cfg get "world";
	private _orient = _cfg get "orientation";
	private _origin = _cfg get "origin";
	private _window = _cfg get "window";
	private _mode = _cfg getOrDefault ["mode", "full"];
	private _squads = _cfg get "squads";
	private _objects = _cfg getOrDefault ["objects", []];
	private _schedEvents = _cfg getOrDefault ["events", []];
	private _isFull = (_mode == "full");

	private _allUnits = [];
	private _atkUnits = [];
	private _defUnits = [];
	private _uidMap = createHashMap;
	private _rosterMeta = [];

	{
		private _sqIdx = _forEachIndex;
		private _sq = _x;
		private _isAtk = _sq get "isAtk";
		private _sideStr = if ((_sq get "side") == west) then { "W" } else { "E" };
		private _uList = _sq get "units";
		private _sqUids = [];
		{
			private _uid = count _allUnits;
			_allUnits pushBack _x;
			_sqUids pushBack _uid;
			_uidMap set [netId _x, _uid];
			_x setVariable ["BTF_uid", _uid];
			_x setVariable ["BTF_sq", _sqIdx];
			_x setVariable ["BTF_isAtk", _isAtk];
			if (_isAtk) then { _atkUnits pushBack _x; } else { _defUnits pushBack _x; };
			_rosterMeta pushBack [_uid, _sqIdx, _forEachIndex, _sideStr, [0, 1] select _isAtk, typeOf _x, netId _x];
		} forEach _uList;
		_sq set ["uids", _sqUids];
		_sq set ["curAxisDir", _sq get "axisDir"];
		_sq set ["curGoalPos", _sq get "goalPos"];
		_sq set ["edited", false];
		_sq set ["editAt", -1];
		_sq set ["samples", 0];
		_sq set ["sync4", 0];
		_sq set ["sync6", 0];
		_sq set ["concFwdSum", 0];
		_sq set ["lagSamp", 0];
		_sq set ["lagDen", 0];
		_sq set ["spreadP90List", []];
		_sq set ["leadPauseCnt", 0];
		_sq set ["leadPaused", false];
		_sq set ["leadPauseSince", -1];
		_sq set ["flwPauseMove", 0];
		_sq set ["flwPauseDen", 0];
		_sq set ["editPlanOk", 0];
		_sq set ["editPlanDen", 0];
		_sq set ["editStartPos", createHashMap];
	} forEach _squads;

	// Frame-time histogram setup (runs in both full and minimal modes).
	BTF_ftEdges = [5, 10, 15, 20, 25, 30, 34, 38, 42, 50, 65, 85, 110, 150, 250, 500, 1000];
	BTF_ftCounts = BTF_ftEdges apply { 0 };
	BTF_ftFrames = 0;
	BTF_ftSumMs = 0;
	BTF_ftMaxMs = 0;
	BTF_fpsMin = 9999;

	private _efEh = addMissionEventHandler ["EachFrame", {
		private _ms = diag_deltaTime * 1000;
		BTF_ftFrames = BTF_ftFrames + 1;
		BTF_ftSumMs = BTF_ftSumMs + _ms;
		if (_ms > BTF_ftMaxMs) then { BTF_ftMaxMs = _ms; };
		private _fps = diag_fps;
		if (_fps > 0 && { _fps < BTF_fpsMin }) then { BTF_fpsMin = _fps; };
		private _idx = count BTF_ftEdges - 1;
		{
			if (_ms <= _x) exitWith { _idx = _forEachIndex; };
		} forEach BTF_ftEdges;
		BTF_ftCounts set [_idx, (BTF_ftCounts select _idx) + 1];
	}];

	// Cover search competition wrapper (only where the scenario asks for it, strictly pass-through).
	BTF_srchCalls = 0;
	BTF_srchMs = [];
	BTF_srchLastFrame = -1;
	BTF_srchCurFrame = 0;
	BTF_srchMaxFrame = 0;
	BTF_srchMultiFrames = 0;
	private _wrappedCoverEval = false;
	if (_isFull && { _cfg getOrDefault ["timeSearches", false] } && { !isNil "bcombat_fnc_cover_evaluate" }) then {
		BTF_origCoverEval = bcombat_fnc_cover_evaluate;
		bcombat_fnc_cover_evaluate = {
			private _t0 = diag_tickTime;
			private _res = _this call BTF_origCoverEval;
			private _ms = (diag_tickTime - _t0) * 1000;
			BTF_srchCalls = BTF_srchCalls + 1;
			BTF_srchMs pushBack _ms;
			private _fn = diag_frameNo;
			if (_fn == BTF_srchLastFrame) then {
				BTF_srchCurFrame = BTF_srchCurFrame + 1;
			} else {
				if (BTF_srchCurFrame > BTF_srchMaxFrame) then { BTF_srchMaxFrame = BTF_srchCurFrame; };
				if (BTF_srchCurFrame >= 2) then { BTF_srchMultiFrames = BTF_srchMultiFrames + 1; };
				BTF_srchLastFrame = _fn;
				BTF_srchCurFrame = 1;
			};
			_res
		};
		_wrappedCoverEval = true;
	};

	// Per-unit accumulators (indexed by uid).
	BTF_t0 = time;
	private _rt0 = diag_tickTime;
	BTF_origin = _origin;
	BTF_isFull = _isFull;
	BTF_shotSeq = 0;
	BTF_uStats = _allUnits apply {
		private _u = _x;
		private _p0 = getPosATL _u;
		createHashMapFromArray [
			["uid", _u getVariable "BTF_uid"],
			["sq", _u getVariable "BTF_sq"],
			["isAtk", _u getVariable "BTF_isAtk"],
			["p0", _p0],
			["prevP", _p0],
			["samples", 0],
			["aliveSamp", 0],
			["localSrvSamp", 0],
			["fwdM", 0],
			["latM", 0],
			["pathM", 0],
			["staleSamp", 0],
			["moveSamp", 0],
			["stillSamp", 0],
			["curStrideM", 0],
			["curStrideS", 0],
			["maxStrideM", 0],
			["strideLens", []],
			["shortBouts", 0],
			["totalBouts", 0],
			["pauseGapS", 0],
			["curStopS", 0],
			["sustStopSamp", 0],
			["scrSamp", 0],
			["protObsSamp", 0],
			["supRecSamp", 0],
			["blindSamp", 0],
			["curBlindS", 0],
			["maxBlindS", 0],
			["expIdleSamp", 0],
			["oppSamp", 0],
			["shots", 0],
			["usefulShots", 0],
			["hitLinks", 0],
			["covHitLinks", 0],
			["lastShotAt", -999],
			["lastBurstLogAt", -999],
			["lastSupEvtAt", -999],
			["lastSupLogAt", -999],
			["lastShooter", objNull],
			["lastScr", 0],
			["lastPers", false],
			["ownerSeenT", -1],
			["ownerSeenSet", createHashMap],
			["covReq", 0],
			["covMov", 0],
			["covArr", 0],
			["covHold", 0],
			["covAband", 0],
			["covRel", 0],
			["everArrCov", false],
			["pendingMovAt", -1],
			["pendingMovPos", []],
			["covPhysOk", 0],
			["covPhysDen", 0],
			["covProtLandOk", 0],
			["covProtLandDen", 0],
			["blindNeedSince", -1],
			["blindNeedSight", false],
			["blindNeedFire", false],
			["regSightList", []],
			["regFireList", []],
			["regSightOpp", 0],
			["regFireOpp", 0],
			["resNeedSince", -1],
			["resStartPos", []],
			["resList", []],
			["resOpp", 0],
			["reachedObj", false],
			["killedAt", -1],
			["killerUid", -1],
			["fleeSamp", 0],
			["lastTickTuple", []],
			["lastLead", []]
		]
	};

	// Emit metadata & obstacles at start (full mode; minimal mode emits minimal meta).
	private _sqMeta = _squads apply {
		private _s = _x;
		private _ip = _s get "initPos";
		private _gp = _s get "goalPos";
		private _eg = _s getOrDefault ["editGoalPos", []];
		[
			_s get "name",
			_s get "role",
			[0, 1] select (_s get "isAtk"),
			if ((_s get "side") == west) then { "W" } else { "E" },
			_s get "combatMode",
			_s get "formation",
			[((_ip select 0) - (_origin select 0)) call BTF_round1, ((_ip select 1) - (_origin select 1)) call BTF_round1],
			if (_gp isEqualTo []) then { [] } else { [((_gp select 0) - (_origin select 0)) call BTF_round1, ((_gp select 1) - (_origin select 1)) call BTF_round1] },
			_s get "axisDir",
			_s getOrDefault ["editTime", -1],
			if (_eg isEqualTo []) then { [] } else { [((_eg select 0) - (_origin select 0)) call BTF_round1, ((_eg select 1) - (_origin select 1)) call BTF_round1] }
		]
	};
	private _obsFlags = [
		[0, 1] select (!isNil "bcombat_fnc_cover_evaluate"),
		[0, 1] select (!isNil "bcombat_fnc_task_get_name"),
		[0, 1] select (!isNil "bcombat_fnc_owner_holds"),
		[0, 1] select (!isNil "bcombat_allow_direct_hop"),
		[0, 1] select (!isNil "bcombat_allow_lean"),
		if (isNil "bcombat_version") then { "unknown" } else { bcombat_version call BTF_cleanStr }
	];
	// A build without the records runs as before, and its log says so here.
	// `ab --action-trace` asks for level 2.
	private _records = (parseNumber (_isFull && { !isNil "bcombat_fnc_action_set" })) * ((missionNamespace getVariable ["BCT_actionRecordsAsked", 1]) max 1);
	["BTF_META", str [_scenario, _world, _orient, _mode, _window, [(_origin select 0) call BTF_round1, (_origin select 1) call BTF_round1], _obsFlags, BTF_observerVersion, _records]] call BTF_emitTag;
	{
		["BTF_SQMETA", str [_forEachIndex, _x]] call BTF_emitTag;
	} forEach _sqMeta;
	// Emit roster in chunks of 8 (one squad per line).
	for "_ri" from 0 to (count _rosterMeta - 1) step 8 do {
		private _chunk = _rosterMeta select [_ri, 8 min (count _rosterMeta - _ri)];
		["BTF_ROSTER", str _chunk] call BTF_emitTag;
	};
	if (_isFull && { count _objects > 0 }) then {
		for "_oi" from 0 to (count _objects - 1) step 6 do {
			private _batch = (_objects select [_oi, 6 min (count _objects - _oi)]) apply {
				_x params ["_cls", "_pos", "_dir", "_w", "_l", "_h", "_kind"];
				[
					_cls call BTF_cleanStr,
					((_pos select 0) - (_origin select 0)) call BTF_round1,
					((_pos select 1) - (_origin select 1)) call BTF_round1,
					round _dir,
					_w call BTF_round1,
					_l call BTF_round1,
					_h call BTF_round1,
					_kind
				]
			};
			["BTF_OBJ", str _batch] call BTF_emitTag;
		};
	};

	// Attach event handlers (build-independent engine EHs).
	{
		private _u = _x;
		_u addEventHandler ["FiredMan", {
			params ["_who", "_weapon", "", "", "", "", "_proj"];
			private _uid = _who getVariable ["BTF_uid", -1];
			if (_uid < 0) exitWith {};
			private _st = BTF_uStats select _uid;
			private _now = time;
			private _relT = (_now - BTF_t0) call BTF_round2;
			private _isPrimary = (_weapon == primaryWeapon _who);
			_st set ["shots", (_st get "shots") + 1];
			_st set ["lastShotAt", _now];
			private _scr = _st get "lastScr";
			private _pers = _st get "lastPers";
			private _useful = _isPrimary && { _scr >= 2 } && { _pers };
			if (_useful) then { _st set ["usefulShots", (_st get "usefulShots") + 1]; };
			if ((_st get "blindNeedFire") && { (_st get "blindNeedSince") >= 0 }) then {
				(_st get "regFireList") pushBack (_now - (_st get "blindNeedSince"));
				_st set ["blindNeedFire", false];
			};
			BTF_shotSeq = BTF_shotSeq + 1;
			if (!isNull _proj) then {
				_proj setVariable ["BTF_shot", [BTF_shotSeq, _uid, _scr, _pers, _isPrimary]];
			};
			if (BTF_isFull && { _now - (_st get "lastBurstLogAt") >= 1.2 || { !_isPrimary } }) then {
				_st set ["lastBurstLogAt", _now];
				private _tgt = assignedTarget _who;
				private _tUid = if (!isNull _tgt) then { _tgt getVariable ["BTF_uid", -1] } else { -1 };
				["BTF_EVT", str [_relT, "shot", _uid, [_tUid, [0, 1] select _isPrimary, _scr, [0, 1] select _pers]]] call BTF_emitTag;
			};
		}];

		_u addEventHandler ["HitPart", {
			(_this select 0) params ["_target", "_shooter", "_proj"];
			private _tUid = _target getVariable ["BTF_uid", -1];
			if (_tUid < 0) exitWith {};
			private _tag = if (!isNull _proj) then { _proj getVariable ["BTF_shot", []] } else { [] };
			if (_tag isEqualTo []) exitWith {};
			_proj setVariable ["BTF_shot", nil];
			_tag params ["_sid", "_sUid", "_scr", "_pers", "_isPrimary"];
			private _sSt = BTF_uStats select _sUid;
			private _tSt = BTF_uStats select _tUid;
			if ((_sSt get "isAtk") != (_tSt get "isAtk")) then {
				_sSt set ["hitLinks", (_sSt get "hitLinks") + 1];
				if (_isPrimary && { _scr >= 2 } && { _pers }) then {
					_sSt set ["covHitLinks", (_sSt get "covHitLinks") + 1];
				};
				if (BTF_isFull) then {
					private _relT = (time - BTF_t0) call BTF_round2;
					["BTF_EVT", str [_relT, "hit", _sUid, [_tUid, _scr, [0, 1] select _pers]]] call BTF_emitTag;
				};
			};
		}];

		_u addEventHandler ["Suppressed", {
			params ["_who", "_dist", "_shooter", "_instigator"];
			private _uid = _who getVariable ["BTF_uid", -1];
			if (_uid < 0) exitWith {};
			private _st = BTF_uStats select _uid;
			private _now = time;
			_st set ["lastSupEvtAt", _now];
			private _src = if (!isNull _instigator) then { _instigator } else { _shooter };
			if (!isNull _src) then { _st set ["lastShooter", _src]; };
			if (BTF_isFull && { _now - (_st get "lastSupLogAt") >= 2.0 }) then {
				_st set ["lastSupLogAt", _now];
				private _sUid = if (!isNull _src) then { _src getVariable ["BTF_uid", -1] } else { -1 };
				["BTF_EVT", str [(_now - BTF_t0) call BTF_round2, "sup", _uid, [_sUid, _dist call BTF_round1]]] call BTF_emitTag;
			};
		}];

		_u addEventHandler ["Killed", {
			params ["_who", "_killer", "_instigator"];
			private _uid = _who getVariable ["BTF_uid", -1];
			if (_uid < 0) exitWith {};
			private _st = BTF_uStats select _uid;
			private _now = time;
			private _src = if (!isNull _instigator) then { _instigator } else { _killer };
			private _kUid = if (!isNull _src) then { _src getVariable ["BTF_uid", -1] } else { -1 };
			_st set ["killedAt", (_now - BTF_t0) call BTF_round2];
			_st set ["killerUid", _kUid];
			if (BTF_isFull) then {
				private _p = getPosATL _who;
				private _rx = ((_p select 0) - (BTF_origin select 0)) call BTF_round1;
				private _ry = ((_p select 1) - (BTF_origin select 1)) call BTF_round1;
				["BTF_EVT", str [(_now - BTF_t0) call BTF_round2, "kill", _uid, [_kUid, _rx, _ry]]] call BTF_emitTag;
			};
		}];
	} forEach _allUnits;

	// The mod's action records for this fight, on every machine. The observer adds what it sees itself of each
	// arrival, at the landing and 3 s later.
	BTF_actSides = [_atkUnits, _defUnits];
	BTF_actFight = (missionNamespace getVariable ["BTF_actFight", 0]) + 1;
	private _actTap = -1;
	if (_records > 0) then {
		BTF_actUnits = createHashMap;
		_actTap = ["bcombat_actionLine", {
			if ((_this select 0) == "OPEN") exitWith { BTF_actUnits set [_this select 1, objectFromNetId (_this select 3)]; };
			if ((_this select 0) != "CLOSE") exitWith {};
			private _u = BTF_actUnits deleteAt (_this select 1);
			if (isNil "_u" || { (_this select 3) != "arrived" } || { (_u getVariable ["BTF_uid", -1]) < 0 }) exitWith {};
			[{ time >= (_this select 2) + 3 || { (_this select 4) != BTF_actFight } }, {
				params ["_id", "_u", "_at", "_landing", "_fight"];
				if (_fight != BTF_actFight) exitWith {};
				["BTF_ACTEFF", str [_id, _u getVariable ["BTF_uid", -1], (_at - BTF_t0) call BTF_round2, _landing, [_u] call BTF_actTruth]] call BTF_emitTag;
			}, [_this select 1, _u, time, [_u] call BTF_actTruth, BTF_actFight]] call CBA_fnc_waitUntilAndExecute;
		}] call CBA_fnc_addEventHandler;
		["bcombat_actionRecord", [_records, _scenario]] call CBA_fnc_globalEvent;
	};

	// Main sampling loop (0.5 s cadence in full mode, staggered into 4 sub-batches of 0.125 s
	// so each batch stays ~1 ms and never stalls a server frame; minimal mode sleeps cleanly).
	private _schedIdx = 0;
	private _obsTickMs = [];
	private _obsTickSum = 0;
	private _obsTickMax = 0;
	private _stepNum = 0;
	private _numBatches = 4;
	private _batchSize = ceil ((count _allUnits) / _numBatches);

	private _processUnit = {
		params ["_u", "_now", "_dt", "_liveAtk", "_liveDef"];
		private _uid = _u getVariable "BTF_uid";
		private _st = BTF_uStats select _uid;
		private _sq = _squads select (_st get "sq");
		_st set ["samples", (_st get "samples") + 1];

		if (!alive _u) exitWith {
			private _p = getPosATL _u;
			private _rx = ((_p select 0) - (_origin select 0)) call BTF_round1;
			private _ry = ((_p select 1) - (_origin select 1)) call BTF_round1;
			_st set ["lastTickTuple", [_uid, _rx, _ry, 0, 0, 3, 0, 0, 0, 0, 100, 0, 0, 0, 0, [], []]];
			_st set ["lastLead", []];
		};

		_st set ["aliveSamp", (_st get "aliveSamp") + 1];
		if (local _u) then { _st set ["localSrvSamp", (_st get "localSrvSamp") + 1]; };
		if (fleeing _u) then { _st set ["fleeSamp", (_st get "fleeSamp") + 1]; };

		private _p = getPosATL _u;
		private _prev = _st get "prevP";
		private _dxW = (_p select 0) - (_prev select 0);
		private _dyW = (_p select 1) - (_prev select 1);
		private _stepDist = sqrt (_dxW * _dxW + _dyW * _dyW);
		_st set ["prevP", _p];
		_st set ["pathM", (_st get "pathM") + _stepDist];

		private _axisDir = _sq get "curAxisDir";
		private _ax = sin _axisDir;
		private _ay = cos _axisDir;
		private _fwdStep = _dxW * _ax + _dyW * _ay;
		private _latStep = abs (_dxW * _ay - _dyW * _ax);
		_st set ["fwdM", (_st get "fwdM") + _fwdStep];
		_st set ["latM", (_st get "latM") + _latStep];

		private _spd = vectorMagnitude (velocity _u);
		private _moving = _spd >= 0.8;
		private _still = _spd < 0.3;
		if (_moving) then { _st set ["moveSamp", (_st get "moveSamp") + 1]; };
		if (_still) then { _st set ["stillSamp", (_st get "stillSamp") + 1]; };

		// Stride continuity & short-start tracking.
		if (_moving && { _fwdStep > 0.1 || { (_sq get "curGoalPos") isEqualTo [] } }) then {
			_st set ["pauseGapS", 0];
			if ((_st get "curStrideS") == 0) then { _st set ["totalBouts", (_st get "totalBouts") + 1]; };
			private _newLen = (_st get "curStrideM") + _stepDist;
			private _newDur = (_st get "curStrideS") + _dt;
			_st set ["curStrideM", _newLen];
			_st set ["curStrideS", _newDur];
			if (_newLen > (_st get "maxStrideM")) then { _st set ["maxStrideM", _newLen]; };
		} else {
			if ((_st get "curStrideS") > 0) then {
				private _gap = (_st get "pauseGapS") + _dt;
				_st set ["pauseGapS", _gap];
				if (_gap >= 1.5) then {
					private _doneLen = _st get "curStrideM";
					(_st get "strideLens") pushBack _doneLen;
					if (_doneLen < 3.0) then { _st set ["shortBouts", (_st get "shortBouts") + 1]; };
					_st set ["curStrideM", 0];
					_st set ["curStrideS", 0];
					_st set ["pauseGapS", 0];
				};
			};
		};

		// Sustained stop tracking (>= 4.0 s below 0.3 m/s).
		if (_still) then {
			private _cs = (_st get "curStopS") + _dt;
			_st set ["curStopS", _cs];
			if (_cs >= 4.0) then { _st set ["sustStopSamp", (_st get "sustStopSamp") + 1]; };
		} else {
			_st set ["curStopS", 0];
		};

		// Objective reach check.
		private _goal = _sq get "curGoalPos";
		if (_goal isNotEqualTo [] && { (_p distance2D _goal) <= 35 }) then {
			_st set ["reachedObj", true];
		};

		// Pending cover move physical progress check (within 4 s of "moving").
		if ((_st get "pendingMovAt") >= 0) then {
			private _movedFrom = _p distance2D (_st get "pendingMovPos");
			if (_movedFrom >= 2.0) then {
				_st set ["covPhysOk", (_st get "covPhysOk") + 1];
				_st set ["covPhysDen", (_st get "covPhysDen") + 1];
				_st set ["pendingMovAt", -1];
			} else {
				if (_now - (_st get "pendingMovAt") >= 4.0) then {
					_st set ["covPhysDen", (_st get "covPhysDen") + 1];
					_st set ["pendingMovAt", -1];
				};
			};
		};

		// Pending resume-after-contact-release check (5 m progress along ordered axis).
		if ((_st get "resNeedSince") >= 0) then {
			private _rp0 = _st get "resStartPos";
			private _rProg = ((_p select 0) - (_rp0 select 0)) * _ax + ((_p select 1) - (_rp0 select 1)) * _ay;
			if (_rProg >= 5.0) then {
				(_st get "resList") pushBack (_now - (_st get "resNeedSince"));
				_st set ["resNeedSince", -1];
			};
		};

		// Protection, sight opportunity & soldier knowledge.
		private _enemiesLive = if (_st get "isAtk") then { _liveDef } else { _liveAtk };
		private _enemiesAll = if (_st get "isAtk") then { _defUnits } else { _atkUnits };
		private _prot = [_u, _enemiesLive, _st get "lastShooter", _st get "lastSupEvtAt", _now] call BTF_evalProtection;
		_prot params ["_scr", "_flankExp"];
		private _screened = (_scr >= 2) && { !_flankExp };
		_st set ["lastScr", _scr];
		if (_screened) then { _st set ["scrSamp", (_st get "scrSamp") + 1]; };

		private _sk = [_u, _enemiesLive, _enemiesAll, _now] call BTF_evalSightAndKnowledge;
		_sk params ["_opp", "_pers", "_percPos", "_staleDist", "", "_targetVis"];
		_st set ["lastPers", _pers];
		if (_opp) then { _st set ["oppSamp", (_st get "oppSamp") + 1]; };

		if (_pers && { _st get "blindNeedSight" } && { (_st get "blindNeedSince") >= 0 }) then {
			(_st get "regSightList") pushBack (_now - (_st get "blindNeedSince"));
			_st set ["blindNeedSight", false];
		};

		// bCombat task, owner & suppression reads (guarded).
		private _ts = [_u] call BTF_taskState;
		_ts params ["_taskCode", "", "_isCovMov", "_isHold"];
		private _supRaw = _u getVariable ["bcombat_suppression_level", -1];
		private _supLevel = if (_supRaw isEqualType 0) then { _supRaw } else { -1 };
		private _supRec = _screened && { (_supLevel >= 15) || { _now - (_st get "lastSupEvtAt") <= 4.0 } };
		private _protObs = _screened && { _pers };
		private _recentShot = (_now - (_st get "lastShotAt")) <= 3.0;
		private _blindStat = _still && { _screened } && { !_supRec } && { !_pers } && { !_recentShot };
		private _expIdle = _still && { !_screened } && { !_recentShot } && { !_isCovMov };

		if (_protObs) then { _st set ["protObsSamp", (_st get "protObsSamp") + 1]; };
		if (_supRec) then { _st set ["supRecSamp", (_st get "supRecSamp") + 1]; };
		if (_blindStat) then {
			_st set ["blindSamp", (_st get "blindSamp") + 1];
			private _cb = (_st get "curBlindS") + _dt;
			_st set ["curBlindS", _cb];
			if (_cb > (_st get "maxBlindS")) then { _st set ["maxBlindS", _cb]; };
			if (!(_st get "blindNeedSight") && { !(_st get "blindNeedFire") } && { _cb >= 2.0 }) then {
				_st set ["blindNeedSince", _now];
				_st set ["blindNeedSight", true];
				_st set ["blindNeedFire", true];
				_st set ["regSightOpp", (_st get "regSightOpp") + 1];
				_st set ["regFireOpp", (_st get "regFireOpp") + 1];
			};
		} else {
			_st set ["curBlindS", 0];
		};
		if (_expIdle) then { _st set ["expIdleSamp", (_st get "expIdleSamp") + 1]; };

		// Stale-point pursuit proxy: moving toward a perceived enemy >15 m from truth,
		// OR after route edit moving along the pre-edit axis instead of edited axis.
		private _staleMove = false;
		if (_moving) then {
			if (_staleDist > 15 && { _percPos isNotEqualTo [] }) then {
				private _toPerc = _p getDir _percPos;
				private _mvDir = _dxW atan2 _dyW;
				if (_mvDir < 0) then { _mvDir = _mvDir + 360; };
				private _ang = abs ((((_mvDir - _toPerc) + 540) mod 360) - 180);
				if (_ang < 40) then { _staleMove = true; };
			};
			if (!_staleMove && { _sq get "edited" } && { _now - (_sq get "editAt") >= 3.0 }) then {
				private _oldDir = _sq get "axisDir";
				private _oldProj = _dxW * (sin _oldDir) + _dyW * (cos _oldDir);
				if (_oldProj > 0.35 && { _fwdStep < 0.15 }) then { _staleMove = true; };
			};
		};
		if (_staleMove) then { _st set ["staleSamp", (_st get "staleSamp") + 1]; };

		// Drain bcombat_owner_log transitions without duplicating same-timestamp entries.
		private _olog = _u getVariable ["bcombat_owner_log", []];
		if (_olog isEqualType [] && { count _olog > 0 }) then {
			private _seenT = _st get "ownerSeenT";
			private _seenSet = _st get "ownerSeenSet";
			{
				_x params [["_et", -1], ["_act", ""], ["_phase", ""], ["_trig", ""], ["_out", ""], ["_rsn", ""]];
				if !(_et isEqualType 0) then { continue; };
				private _key = format ["%1|%2|%3|%4", _act call BTF_cleanStr, _phase call BTF_cleanStr, _trig call BTF_cleanStr, _rsn call BTF_cleanStr];
				private _isNew = false;
				if (_et > _seenT) then {
					_seenT = _et;
					_seenSet = createHashMap;
					_seenSet set [_key, true];
					_isNew = true;
				} else {
					if (_et == _seenT && { !(_key in _seenSet) }) then {
						_seenSet set [_key, true];
						_isNew = true;
					};
				};
				if (_isNew) then {
					if (_act == "cover") then {
						switch (_phase) do {
							case "requested": { _st set ["covReq", (_st get "covReq") + 1]; };
							case "moving": {
								_st set ["covMov", (_st get "covMov") + 1];
								_st set ["pendingMovAt", _now];
								_st set ["pendingMovPos", _p];
							};
							case "arrived": {
								_st set ["covArr", (_st get "covArr") + 1];
								_st set ["everArrCov", true];
								_st set ["covProtLandDen", (_st get "covProtLandDen") + 1];
								if (_scr >= 2) then { _st set ["covProtLandOk", (_st get "covProtLandOk") + 1]; };
							};
							case "holding": {
								_st set ["covHold", (_st get "covHold") + 1];
								_st set ["everArrCov", true];
								_st set ["covProtLandDen", (_st get "covProtLandDen") + 1];
								if (_scr >= 2) then { _st set ["covProtLandOk", (_st get "covProtLandOk") + 1]; };
							};
							case "abandoned": { _st set ["covAband", (_st get "covAband") + 1]; };
							case "released": {
								_st set ["covRel", (_st get "covRel") + 1];
								if ((_sq get "curGoalPos") isNotEqualTo []) then {
									_st set ["resNeedSince", _now];
									_st set ["resStartPos", _p];
									_st set ["resOpp", (_st get "resOpp") + 1];
								};
							};
						};
					};
					["BTF_EVT", str [(_et - BTF_t0) call BTF_round2, "own", _uid, [_act call BTF_cleanStr, _phase call BTF_cleanStr, _trig call BTF_cleanStr, _rsn call BTF_cleanStr]]] call BTF_emitTag;
				};
			} forEach _olog;
			_st set ["ownerSeenT", _seenT];
			_st set ["ownerSeenSet", _seenSet];
		};

		// Compact state code for replay visualization.
		private _modeCode = switch (true) do {
			case (_staleMove): { 3 };
			case (_moving && { _fwdStep >= 0.2 }): { 1 };
			case (_moving): { 2 };
			case (_protObs): { 4 };
			case (_supRec): { 5 };
			case (_blindStat): { 6 };
			case (_expIdle): { 7 };
			default { 8 };
		};
		private _edFull = expectedDestination _u;
		private _ed = _edFull param [0, []];
		private _edRel = if (_ed isEqualType [] && { count _ed >= 2 } && { !(_ed isEqualTo [0, 0, 0]) }) then {
			[round ((_ed select 0) - (_origin select 0)), round ((_ed select 1) - (_origin select 1))]
		} else { [] };
		private _pRel = if (_percPos isNotEqualTo []) then {
			[round ((_percPos select 0) - (_origin select 0)), round ((_percPos select 1) - (_origin select 1))]
		} else { [] };
		_st set ["lastTickTuple", [
			_uid,
			((_p select 0) - (_origin select 0)) call BTF_round1,
			((_p select 1) - (_origin select 1)) call BTF_round1,
			round (getDir _u),
			_spd call BTF_round1,
			_u call BTF_stanceCode,
			_modeCode,
			_u call BTF_cmdCode,
			_taskCode,
			if (_supLevel < 0) then { -1 } else { round _supLevel },
			round ((damage _u) * 100),
			1,
			_scr,
			[0, 1] select _opp,
			[0, 1] select _pers,
			_pRel,
			_edRel
		]];
		// Whom he follows, how his move is planned, whom he is assigned and how well he sees him, and any speed
		// limit forced on him: what decides whether he waits for someone. For the BTF_LEAD line.
		_st set ["lastLead", [
			_uid,
			(formLeader _u) call BTF_uidOf,
			(formationLeader _u) call BTF_uidOf,
			(_edFull param [1, ""]) call BTF_planCode,
			(assignedTarget _u) call BTF_uidOf,
			if (_targetVis < 0) then { -1 } else { round (_targetVis * 100) },
			(getForcedSpeed _u) call BTF_round1
		]];
	};

	private _processSquads = {
		params ["_now", "_dt"];
		{
			private _sqIdx = _forEachIndex;
			private _sq = _x;
			private _uList = _sq get "units";
			private _goal = _sq get "curGoalPos";
			private _axisDir = _sq get "curAxisDir";
			private _ax = sin _axisDir;
			private _ay = cos _axisDir;
			private _ip = _sq get "initPos";

			private _live = _uList select { alive _x };
			private _concFwd = 0;
			private _progs = [];
			private _cx = 0;
			private _cy = 0;
			{
				private _v = velocity _x;
				private _vFwd = (_v select 0) * _ax + (_v select 1) * _ay;
				if ((vectorMagnitude _v) >= 0.8 && { _vFwd >= 0.45 }) then { _concFwd = _concFwd + 1; };
				private _p = getPosATL _x;
				_cx = _cx + (_p select 0);
				_cy = _cy + (_p select 1);
				private _prog = ((_p select 0) - (_ip select 0)) * _ax + ((_p select 1) - (_ip select 1)) * _ay;
				_progs pushBack [_prog, _x];
			} forEach _live;

			_sq set ["samples", (_sq get "samples") + 1];
			_sq set ["concFwdSum", (_sq get "concFwdSum") + _concFwd];
			if (_concFwd >= 4) then { _sq set ["sync4", (_sq get "sync4") + 1]; };
			if (_concFwd >= 6) then { _sq set ["sync6", (_sq get "sync6") + 1]; };

			if (count _live > 0) then {
				_cx = _cx / (count _live);
				_cy = _cy / (count _live);
				private _cDists = _live apply { (getPosATL _x) distance2D [_cx, _cy, 0] };
				_cDists sort true;
				private _p90Idx = floor (((count _cDists) - 1) * 0.9);
				(_sq get "spreadP90List") pushBack (_cDists select _p90Idx);

				_progs sort true;
				private _medProg = (_progs select (floor ((count _progs) / 2))) select 0;
				private _ldr = leader (_sq get "group");
				private _ldrProg = if (!isNull _ldr && { alive _ldr }) then {
					private _lp = getPosATL _ldr;
					((_lp select 0) - (_ip select 0)) * _ax + ((_lp select 1) - (_ip select 1)) * _ay
				} else { _medProg };

				// Laggards: living squad members >25 m behind squad median or >30 m behind leader while advancing.
				if (_goal isNotEqualTo []) then {
					private _lagCnt = {
						private _pr = _x select 0;
						(_medProg - _pr > 25) || { _ldrProg - _pr > 30 }
					} count _progs;
					_sq set ["lagSamp", (_sq get "lagSamp") + _lagCnt];
					_sq set ["lagDen", (_sq get "lagDen") + (count _uList)];
				};

				// Leader pause detection & follower movement during leader pause.
				if (!isNull _ldr && { alive _ldr } && { _goal isNotEqualTo [] } && { (_ldr distance2D _goal) > 35 }) then {
					private _lSpd = vectorMagnitude (velocity _ldr);
					if (_lSpd < 0.3) then {
						if ((_sq get "leadPauseSince") < 0) then { _sq set ["leadPauseSince", _now]; };
						if (!(_sq get "leadPaused") && { _now - (_sq get "leadPauseSince") >= 2.0 }) then {
							_sq set ["leadPaused", true];
							_sq set ["leadPauseCnt", (_sq get "leadPauseCnt") + 1];
							["BTF_EVT", str [(_now - BTF_t0) call BTF_round2, "lpause", _ldr getVariable ["BTF_uid", -1], [_sqIdx, 1]]] call BTF_emitTag;
						};
						if (_sq get "leadPaused") then {
							{
								if (_x != _ldr && { alive _x }) then {
									private _ts = [_x] call BTF_taskState;
									if !(_ts select 1) then {
										_sq set ["flwPauseDen", (_sq get "flwPauseDen") + 1];
										private _fv = velocity _x;
										if ((vectorMagnitude _fv) >= 0.8 && { ((_fv select 0) * _ax + (_fv select 1) * _ay) >= 0.35 }) then {
											_sq set ["flwPauseMove", (_sq get "flwPauseMove") + 1];
										};
									};
								};
							} forEach _live;
						};
					} else {
						if (_sq get "leadPaused") then {
							["BTF_EVT", str [(_now - BTF_t0) call BTF_round2, "lpause", _ldr getVariable ["BTF_uid", -1], [_sqIdx, 0]]] call BTF_emitTag;
						};
						_sq set ["leadPaused", false];
						_sq set ["leadPauseSince", -1];
					};
				};

				// Post-edit route plan obedience check.
				if ((_sq get "edited") && { _now - (_sq get "editAt") >= 4.0 } && { !isNull _ldr } && { alive _ldr }) then {
					private _ed = (expectedDestination _ldr) param [0, []];
					_sq set ["editPlanDen", (_sq get "editPlanDen") + 1];
					if (_ed isEqualType [] && { count _ed >= 2 } && { (_ed distance2D _goal) <= 25 }) then {
						_sq set ["editPlanOk", (_sq get "editPlanOk") + 1];
					};
				};
			};
		} forEach _squads;
	};

	// The leader line of the last replay frame, built with the frame and written one step later, so that one server
	// frame does not carry both. Per squad: the frame's second and exact time, the squad, its real leader
	// ("leader group", -1 if none lives), its current waypoint and one BTF_LEAD tuple per living soldier.
	private _leadPending = [];
	private _emitLeadPending = {
		{ ["BTF_LEAD", str _x] call BTF_emitTag; } forEach _leadPending;
		_leadPending = [];
	};

	private _emitTickAll = {
		params ["_relSec", "_exact"];
		_leadPending = [];
		{
			private _grp = _x get "group";
			private _ldr = if (isNull _grp) then { objNull } else { leader _grp };
			_leadPending pushBack [
				_relSec, _exact call BTF_round2, _forEachIndex,
				if (alive _ldr) then { _ldr call BTF_uidOf } else { -1 },
				if (isNull _grp) then { -1 } else { currentWaypoint _grp },
				((_x get "uids") apply { (BTF_uStats select _x) get "lastLead" }) select { _x isNotEqualTo [] }
			];
		} forEach _squads;
		{
			private _sqIdx = _forEachIndex;
			private _uids = _x get "uids";
			private _tuples = _uids apply { (BTF_uStats select _x) get "lastTickTuple" };
			["BTF_TICK", str [_relSec, _sqIdx, _tuples]] call BTF_emitTag;
		} forEach _squads;
		// Per squad: Arma's alarm ("combatBehaviour group"), the leader's order ("combatBehaviour unit"), how many
		// living members are ordered COMBAT, how many live, and whether a group record "bcombat_combat_order" exists
		// (a build that hands its COMBAT order back keeps one while it holds that order). Read only.
		private _beh = _squads apply {
			private _grp = _x get "group";
			private _live = (_x get "units") select { alive _x };
			private _ldr = leader _grp;
			if (isNull _grp || { _live isEqualTo [] }) then { [-1, -1, 0, 0, 0] } else {
				[
					(combatBehaviour _grp) call BTF_behCode,
					if (!isNull _ldr && { alive _ldr }) then { (combatBehaviour _ldr) call BTF_behCode } else { -1 },
					{ combatBehaviour _x == "COMBAT" } count _live,
					count _live,
					[0, 1] select (!isNil { _grp getVariable "bcombat_combat_order" })
				]
			}
		};
		["BTF_SQBEH", str [_relSec, _beh]] call BTF_emitTag;
	};

	while { time - BTF_t0 < _window } do {
		private _now = time;
		private _elapsed = _now - BTF_t0;

		// Fire scheduled scenario events (e.g., waypoint edit, opponent shift, reserve counter-move).
		while { _schedIdx < count _schedEvents && { _elapsed >= ((_schedEvents select _schedIdx) select 0) } } do {
			(_schedEvents select _schedIdx) params ["_evtT", "_evtCode", "_evtLabel"];
			_schedIdx = _schedIdx + 1;
			[_squads, _allUnits, _elapsed] call _evtCode;
			if (_isFull) then {
				["BTF_EVT", str [_elapsed call BTF_round2, "scen", -1, [_evtLabel call BTF_cleanStr]]] call BTF_emitTag;
			};
			// After opponent shifts, start sight/fire reacquisition clocks for living opposing soldiers without sight.
			if ("shift" in (toLower _evtLabel)) then {
				{
					private _st = BTF_uStats select (_x getVariable "BTF_uid");
					if (alive _x && { _st get "isAtk" } && { !(_st get "lastPers") }) then {
						_st set ["blindNeedSince", _now];
						_st set ["blindNeedSight", true];
						_st set ["blindNeedFire", true];
						_st set ["regSightOpp", (_st get "regSightOpp") + 1];
						_st set ["regFireOpp", (_st get "regFireOpp") + 1];
					};
				} forEach _atkUnits;
			};
		};

		if (_isFull) then {
			private _sub = _stepNum mod _numBatches;
			private _startIdx = _sub * _batchSize;
			private _tms = 0;
			isNil {
				private _tickT0 = diag_tickTime;
				private _liveAtk = _atkUnits select { alive _x };
				private _liveDef = _defUnits select { alive _x };
				if (_startIdx < count _allUnits) then {
					private _batch = _allUnits select [_startIdx, _batchSize min ((count _allUnits) - _startIdx)];
					{ [_x, _now, 0.5, _liveAtk, _liveDef] call _processUnit; } forEach _batch;
				};
				if (_sub == (_numBatches - 1)) then {
					[_now, 0.5] call _processSquads;
				};
				// Emit 1.0 s replay frame every 8 sub-steps (after all 4 batches updated).
				if ((_stepNum mod (_numBatches * 2)) == (_numBatches - 1)) then {
					[round _elapsed, _elapsed] call _emitTickAll;
				} else {
					if (_leadPending isNotEqualTo []) then { call _emitLeadPending; };
				};
				_tms = (diag_tickTime - _tickT0) * 1000;
			};
			_obsTickMs pushBack _tms;
			_obsTickSum = _obsTickSum + _tms;
			if (_tms > _obsTickMax) then { _obsTickMax = _tms; };
			_stepNum = _stepNum + 1;
			sleep 0.125;
		} else {
			// Minimal observation mode: zero raycasts, zero tick logs, sleep 0.5 s.
			sleep 0.5;
		};
	};

	if (_leadPending isNotEqualTo []) then { call _emitLeadPending; };

	// Close out final search frame counter and remove handlers/wrappers.
	if (BTF_srchCurFrame > BTF_srchMaxFrame) then { BTF_srchMaxFrame = BTF_srchCurFrame; };
	if (BTF_srchCurFrame >= 2) then { BTF_srchMultiFrames = BTF_srchMultiFrames + 1; };
	removeMissionEventHandler ["EachFrame", _efEh];
	// The flush: every machine closes its open actions, so that opened equals closed in each log.
	BTF_actFight = BTF_actFight + 1;
	if (_records > 0) then {
		["bcombat_actionRecord", [0]] call CBA_fnc_globalEvent;
		["bcombat_actionLine", _actTap] call CBA_fnc_removeEventHandler;
		BTF_actUnits = nil;
	};
	if (_wrappedCoverEval) then {
		bcombat_fnc_cover_evaluate = BTF_origCoverEval;
		BTF_origCoverEval = nil;
	};

	private _simElapsed = time - BTF_t0;
	private _wallElapsed = (diag_tickTime - _rt0) max 0.001;
	private _simWall = _simElapsed / _wallElapsed;
	private _fpsMean = if (BTF_ftSumMs > 0) then { (BTF_ftFrames * 1000) / BTF_ftSumMs } else { 0 };
	private _ftP50 = [BTF_ftCounts, BTF_ftEdges, 0.50] call BTF_histPercentile;
	private _ftP95 = [BTF_ftCounts, BTF_ftEdges, 0.95] call BTF_histPercentile;
	private _ftP99 = [BTF_ftCounts, BTF_ftEdges, 0.99] call BTF_histPercentile;
	private _obsMeanMs = if (count _obsTickMs > 0) then { _obsTickSum / (count _obsTickMs) } else { 0 };
	private _obsPct = (_obsTickSum / (_wallElapsed * 1000)) * 100;
	private _srchMeanMs = 0;
	private _srchP95Ms = 0;
	if (count BTF_srchMs > 0) then {
		private _ssum = 0;
		{ _ssum = _ssum + _x; } forEach BTF_srchMs;
		_srchMeanMs = _ssum / (count BTF_srchMs);
		BTF_srchMs sort true;
		_srchP95Ms = BTF_srchMs select (floor (((count BTF_srchMs) - 1) * 0.95));
	};

	// Finalize per-unit open stride bouts & compute per-unit, per-squad, and mission summaries.
	private _atkCount = (count _atkUnits) max 1;
	private _defCount = (count _defUnits) max 1;
	private _allCount = (count _allUnits) max 1;

	private _aAlive = 0;
	private _dAlive = 0;
	private _aDmgSum = 0;
	private _dDmgSum = 0;
	private _aObjArr = 0;
	private _aEvFire = 0;
	private _aEvCov = 0;
	private _aMaxStrideSum = 0;
	private _aShortBouts = 0;
	private _aTotalBouts = 0;
	private _aFwdSum = 0;
	private _aLatSum = 0;
	private _aAliveSampSum = 0;
	private _aMoveSampSum = 0;
	private _aStaleSampSum = 0;
	private _aSustStopSum = 0;
	private _allAliveSamp = 0;
	private _allLocalSrv = 0;
	private _allProtObs = 0;
	private _allSupRec = 0;
	private _allBlind = 0;
	private _allBlind12 = 0;
	private _allExpIdle = 0;
	private _allOpp = 0;
	private _allCovUseSh = 0;
	private _allCovHitLk = 0;
	private _covReq = 0;
	private _covMov = 0;
	private _covArr = 0;
	private _covHold = 0;
	private _covAband = 0;
	private _covPhysOk = 0;
	private _covPhysDen = 0;
	private _covProtOk = 0;
	private _covProtDen = 0;
	private _regSightVals = [];
	private _regFireVals = [];
	private _resVals = [];

	{
		private _u = _x;
		private _uid = _u getVariable "BTF_uid";
		private _st = BTF_uStats select _uid;
		private _sq = _squads select (_st get "sq");
		if ((_st get "curStrideS") > 0) then {
			private _dl = _st get "curStrideM";
			(_st get "strideLens") pushBack _dl;
			if (_dl < 3.0) then { _st set ["shortBouts", (_st get "shortBouts") + 1]; };
		};
		private _isAlive = alive _u;
		private _dmg = if (_isAlive) then { damage _u } else { 1.0 };
		private _pEnd = getPosATL _u;
		private _p0 = _st get "p0";
		private _axis0 = _sq get "axisDir";
		private _netFwd = ((_pEnd select 0) - (_p0 select 0)) * (sin _axis0) + ((_pEnd select 1) - (_p0 select 1)) * (cos _axis0);
		if (!_isFull) then {
			_st set ["fwdM", _netFwd];
			private _goal = _sq get "curGoalPos";
			if (_goal isNotEqualTo [] && { (_pEnd distance2D _goal) <= 35 }) then { _st set ["reachedObj", true]; };
		};

		if (_st get "isAtk") then {
			if (_isAlive) then { _aAlive = _aAlive + 1; };
			_aDmgSum = _aDmgSum + _dmg;
			if (_st get "reachedObj") then { _aObjArr = _aObjArr + 1; };
			if ((_st get "shots") > 0) then { _aEvFire = _aEvFire + 1; };
			if (_st get "everArrCov") then { _aEvCov = _aEvCov + 1; };
			_aMaxStrideSum = _aMaxStrideSum + (_st get "maxStrideM");
			_aShortBouts = _aShortBouts + (_st get "shortBouts");
			_aTotalBouts = _aTotalBouts + (_st get "totalBouts");
			_aFwdSum = _aFwdSum + (_st get "fwdM");
			_aLatSum = _aLatSum + (_st get "latM");
			_aAliveSampSum = _aAliveSampSum + (_st get "aliveSamp");
			_aMoveSampSum = _aMoveSampSum + (_st get "moveSamp");
			_aStaleSampSum = _aStaleSampSum + (_st get "staleSamp");
			_aSustStopSum = _aSustStopSum + (_st get "sustStopSamp");
		} else {
			if (_isAlive) then { _dAlive = _dAlive + 1; };
			_dDmgSum = _dDmgSum + _dmg;
		};

		private _as = (_st get "aliveSamp") max 1;
		_allAliveSamp = _allAliveSamp + (_st get "aliveSamp");
		_allLocalSrv = _allLocalSrv + (_st get "localSrvSamp");
		_allProtObs = _allProtObs + (_st get "protObsSamp");
		_allSupRec = _allSupRec + (_st get "supRecSamp");
		_allBlind = _allBlind + (_st get "blindSamp");
		if ((_st get "maxBlindS") >= 12.0) then { _allBlind12 = _allBlind12 + 1; };
		_allExpIdle = _allExpIdle + (_st get "expIdleSamp");
		_allOpp = _allOpp + (_st get "oppSamp");
		_allCovUseSh = _allCovUseSh + (_st get "usefulShots");
		_allCovHitLk = _allCovHitLk + (_st get "covHitLinks");
		_covReq = _covReq + (_st get "covReq");
		_covMov = _covMov + (_st get "covMov");
		_covArr = _covArr + (_st get "covArr");
		_covHold = _covHold + (_st get "covHold");
		_covAband = _covAband + (_st get "covAband");
		_covPhysOk = _covPhysOk + (_st get "covPhysOk");
		_covPhysDen = _covPhysDen + (_st get "covPhysDen");
		_covProtOk = _covProtOk + (_st get "covProtLandOk");
		_covProtDen = _covProtDen + (_st get "covProtLandDen");
		_regSightVals append (_st get "regSightList");
		_regFireVals append (_st get "regFireList");
		_resVals append (_st get "resList");

		if (_isFull) then {
			["BTF_UNIT_SUM", str [
				_uid,
				_st get "sq",
				[0, 1] select (_st get "isAtk"),
				[0, 1] select _isAlive,
				_dmg call BTF_round2,
				(_st get "fwdM") call BTF_round1,
				(_st get "latM") call BTF_round1,
				(_st get "pathM") call BTF_round1,
				(_st get "maxStrideM") call BTF_round1,
				((_st get "sustStopSamp") / _as) call BTF_round2,
				((_st get "scrSamp") / _as) call BTF_round2,
				((_st get "protObsSamp") / _as) call BTF_round2,
				((_st get "supRecSamp") / _as) call BTF_round2,
				((_st get "blindSamp") / _as) call BTF_round2,
				(_st get "maxBlindS") call BTF_round1,
				((_st get "expIdleSamp") / _as) call BTF_round2,
				((_st get "oppSamp") / _as) call BTF_round2,
				_st get "shots",
				_st get "usefulShots",
				_st get "hitLinks",
				_st get "covHitLinks",
				_st get "covReq",
				_st get "covMov",
				_st get "covArr",
				_st get "covHold",
				_st get "covAband",
				[0, 1] select (_st get "reachedObj"),
				_st get "killedAt",
				_st get "regSightOpp",
				count (_st get "regSightList"),
				_st get "regFireOpp",
				count (_st get "regFireList")
			]] call BTF_emitTag;
		};
	} forEach _allUnits;

	// Per-squad summaries & objective-held count.
	private _aSync4Sum = 0;
	private _aSync6Sum = 0;
	private _aConcFwdSum = 0;
	private _aSqSampSum = 0;
	private _aLagSum = 0;
	private _aLagDen = 0;
	private _aSlowestGains = [];
	private _aLeadPauses = 0;
	private _aFlwPauMove = 0;
	private _aFlwPauDen = 0;
	private _editPlanOk = 0;
	private _editPlanDen = 0;
	private _editGains = [];
	private _aObjHeld = 0;

	{
		private _sqIdx = _forEachIndex;
		private _sq = _x;
		private _uList = _sq get "units";
		private _isAtk = _sq get "isAtk";
		private _sqSamp = (_sq get "samples") max 1;
		private _sqSync4 = (_sq get "sync4") / _sqSamp;
		private _sqSync6 = (_sq get "sync6") / _sqSamp;
		private _sqConc = (_sq get "concFwdSum") / _sqSamp;
		private _sqLag = if ((_sq get "lagDen") > 0) then { (_sq get "lagSamp") / (_sq get "lagDen") } else { 0 };
		private _sqAlive = { alive _x } count _uList;

		// Slowest surviving original member's forward gain along initial axis.
		private _axis0 = _sq get "axisDir";
		private _survGains = [];
		private _allGains = [];
		{
			private _st = BTF_uStats select (_x getVariable "BTF_uid");
			private _pEnd = getPosATL _x;
			private _p0 = _st get "p0";
			private _g = ((_pEnd select 0) - (_p0 select 0)) * (sin _axis0) + ((_pEnd select 1) - (_p0 select 1)) * (cos _axis0);
			_allGains pushBack _g;
			if (alive _x) then { _survGains pushBack _g; };
		} forEach _uList;
		private _slowest = if (count _survGains > 0) then { selectMin _survGains } else { selectMin _allGains };
		private _meanGain = 0;
		{ _meanGain = _meanGain + _x; } forEach _allGains;
		_meanGain = _meanGain / ((count _allGains) max 1);

		// Post-edit physical gain along edited axis.
		private _sqEditGain = 0;
		private _hasEdit = _sq get "edited";
		if (_hasEdit) then {
			private _edAxis = _sq get "curAxisDir";
			private _esMap = _sq get "editStartPos";
			private _egSum = 0;
			private _egCnt = 0;
			{
				private _uid = _x getVariable "BTF_uid";
				private _ep0 = _esMap getOrDefault [_uid, []];
				if (_ep0 isNotEqualTo []) then {
					private _pEnd = getPosATL _x;
					private _eg = ((_pEnd select 0) - (_ep0 select 0)) * (sin _edAxis) + ((_pEnd select 1) - (_ep0 select 1)) * (cos _edAxis);
					_egSum = _egSum + _eg;
					_egCnt = _egCnt + 1;
				};
			} forEach _uList;
			if (_egCnt > 0) then {
				_sqEditGain = _egSum / _egCnt;
				_editGains pushBack _sqEditGain;
			};
			_editPlanOk = _editPlanOk + (_sq get "editPlanOk");
			_editPlanDen = _editPlanDen + (_sq get "editPlanDen");
		};

		// Objective held at end: >=4 alive attackers within 35 m and outnumbering defenders within 35 m.
		private _goal = _sq get "curGoalPos";
		private _objHeld = 0;
		if (_isAtk && { _goal isNotEqualTo [] }) then {
			private _atkNear = { alive _x && { (_x distance2D _goal) <= 35 } } count _atkUnits;
			private _defNear = { alive _x && { (_x distance2D _goal) <= 35 } } count _defUnits;
			if (_atkNear >= 4 && { _atkNear > _defNear }) then { _objHeld = 1; };
			_aObjHeld = _aObjHeld + _objHeld;
		};

		if (_isAtk) then {
			_aSync4Sum = _aSync4Sum + (_sq get "sync4");
			_aSync6Sum = _aSync6Sum + (_sq get "sync6");
			_aConcFwdSum = _aConcFwdSum + (_sq get "concFwdSum");
			_aSqSampSum = _aSqSampSum + (_sq get "samples");
			_aLagSum = _aLagSum + (_sq get "lagSamp");
			_aLagDen = _aLagDen + (_sq get "lagDen");
			_aSlowestGains pushBack _slowest;
			_aLeadPauses = _aLeadPauses + (_sq get "leadPauseCnt");
			_aFlwPauMove = _aFlwPauMove + (_sq get "flwPauseMove");
			_aFlwPauDen = _aFlwPauDen + (_sq get "flwPauseDen");
		};

		private _spList = _sq get "spreadP90List";
		private _spMean = 0;
		if (count _spList > 0) then {
			{ _spMean = _spMean + _x; } forEach _spList;
			_spMean = _spMean / (count _spList);
		};

		if (_isFull) then {
			["BTF_SQUAD_SUM", str [
				_sqIdx,
				_sq get "name",
				[0, 1] select _isAtk,
				count _uList,
				_sqAlive,
				_sqSync4 call BTF_round2,
				_sqSync6 call BTF_round2,
				_sqConc call BTF_round2,
				_sqLag call BTF_round2,
				_meanGain call BTF_round1,
				_slowest call BTF_round1,
				_spMean call BTF_round1,
				_sq get "leadPauseCnt",
				if ((_sq get "flwPauseDen") > 0) then { ((_sq get "flwPauseMove") / (_sq get "flwPauseDen")) call BTF_round2 } else { -1 },
				if (_hasEdit && { (_sq get "editPlanDen") > 0 }) then { ((_sq get "editPlanOk") / (_sq get "editPlanDen")) call BTF_round2 } else { -1 },
				if (_hasEdit) then { _sqEditGain call BTF_round1 } else { -999 },
				_objHeld
			]] call BTF_emitTag;
		};
	} forEach _squads;

	// Emit performance telemetry record (both full and minimal modes).
	["BTF_PERF", str [
		_mode,
		_simElapsed call BTF_round2,
		_wallElapsed call BTF_round2,
		_simWall call BTF_round2,
		_fpsMean call BTF_round1,
		(if (BTF_fpsMin > 9000) then { 0 } else { BTF_fpsMin }) call BTF_round1,
		_ftP50,
		_ftP95,
		_ftP99,
		BTF_ftMaxMs call BTF_round1,
		BTF_ftFrames,
		_obsMeanMs call BTF_round2,
		_obsTickMax call BTF_round2,
		_obsPct call BTF_round2,
		[-1, BTF_srchCalls] select _wrappedCoverEval,
		[-1, BTF_srchMaxFrame] select _wrappedCoverEval,
		[-1, BTF_srchMultiFrames] select _wrappedCoverEval,
		[-1, _srchMeanMs call BTF_round2] select _wrappedCoverEval,
		[-1, _srchP95Ms call BTF_round2] select _wrappedCoverEval,
		BTF_ftCounts
	]] call BTF_emitTag;

	// Compute canonical [BCOMBAT_BENCH] row (strictly < 950 bytes).
	private _avgArr = {
		if (count _this == 0) exitWith { "na" };
		private _s = 0;
		{ _s = _s + _x; } forEach _this;
		(_s / (count _this)) toFixed 1
	};
	private _aSqDen = _aSqSampSum max 1;
	private _aAliveDen = _aAliveSampSum max 1;
	private _allAliveDen = _allAliveSamp max 1;

	private _pairs = if (_isFull) then {
		[
			["aSync4", (_aSync4Sum / _aSqDen) toFixed 2],
			["aSync6", (_aSync6Sum / _aSqDen) toFixed 2],
			["aConcFwd", (_aConcFwdSum / _aSqDen) toFixed 2],
			["aStrideM", (_aMaxStrideSum / _atkCount) toFixed 1],
			["aShortMv", if (_aTotalBouts > 0) then { (_aShortBouts / _aTotalBouts) toFixed 2 } else { "na" }],
			["aSustStp", (_aSustStopSum / _aAliveDen) toFixed 2],
			["aLagFrac", if (_aLagDen > 0) then { (_aLagSum / _aLagDen) toFixed 2 } else { "na" }],
			["aSlowGn", _aSlowestGains call _avgArr],
			["aLeadPau", _aLeadPauses],
			["aFlwPauM", if (_aFlwPauDen > 0) then { (_aFlwPauMove / _aFlwPauDen) toFixed 2 } else { "na" }],
			["aResS", _resVals call _avgArr],
			["aFwdM", (_aFwdSum / _atkCount) toFixed 1],
			["aLatM", (_aLatSum / _atkCount) toFixed 1],
			["aStaleM", if (_aMoveSampSum > 0) then { (_aStaleSampSum / _aMoveSampSum) toFixed 2 } else { "na" }],
			["covReq", _covReq],
			["covMov", _covMov],
			["covArr", _covArr],
			["covHold", _covHold],
			["covAband", _covAband],
			["covPhysM", if (_covPhysDen > 0) then { (_covPhysOk / _covPhysDen) toFixed 2 } else { "na" }],
			["covProtL", if (_covProtDen > 0) then { (_covProtOk / _covProtDen) toFixed 2 } else { "na" }],
			["protObs", (_allProtObs / _allAliveDen) toFixed 2],
			["covUseSh", (_allCovUseSh / _allCount) toFixed 1],
			["covHitLk", (_allCovHitLk / _allCount) toFixed 2],
			["supRec", (_allSupRec / _allAliveDen) toFixed 2],
			["blindSt", (_allBlind / _allAliveDen) toFixed 2],
			["blind12", (_allBlind12 / _allCount) toFixed 2],
			["expIdle", (_allExpIdle / _allAliveDen) toFixed 2],
			["sightOpp", (_allOpp / _allAliveDen) toFixed 2],
			["regSightS", _regSightVals call _avgArr],
			["regFireS", _regFireVals call _avgArr],
			["aEvFire", (_aEvFire / _atkCount) toFixed 2],
			["aEvCov", (_aEvCov / _atkCount) toFixed 2],
			["aAlive", (_aAlive / _atkCount) toFixed 2],
			["dAlive", (_dAlive / _defCount) toFixed 2],
			["aDmg", (_aDmgSum / _atkCount) toFixed 2],
			["dDmg", (_dDmgSum / _defCount) toFixed 2],
			["aObjArr", (_aObjArr / _atkCount) toFixed 2],
			["aObjEnd", _aObjHeld],
			["editPlan", if (_editPlanDen > 0) then { (_editPlanOk / _editPlanDen) toFixed 2 } else { "na" }],
			["editGain", _editGains call _avgArr],
			["simWall", _simWall toFixed 2],
			["fpsMean", _fpsMean toFixed 1],
			["ftP95", _ftP95],
			["ftP99", _ftP99],
			["obsMs", _obsMeanMs toFixed 2],
			["srchTot", if (_wrappedCoverEval) then { BTF_srchCalls } else { "na" }],
			["srchMaxF", if (_wrappedCoverEval) then { BTF_srchMaxFrame } else { "na" }],
			["locSrv", (_allLocalSrv / _allAliveDen) toFixed 2]
		]
	} else {
		// Minimal-observation control: only start/end positions, shots, casualties, objectives & perf.
		[
			["aFwdM", (_aFwdSum / _atkCount) toFixed 1],
			["aSlowGn", _aSlowestGains call _avgArr],
			["aEvFire", (_aEvFire / _atkCount) toFixed 2],
			["aAlive", (_aAlive / _atkCount) toFixed 2],
			["dAlive", (_dAlive / _defCount) toFixed 2],
			["aDmg", (_aDmgSum / _atkCount) toFixed 2],
			["dDmg", (_dDmgSum / _defCount) toFixed 2],
			["aObjArr", (_aObjArr / _atkCount) toFixed 2],
			["aObjEnd", _aObjHeld],
			["simWall", _simWall toFixed 2],
			["fpsMean", _fpsMean toFixed 1],
			["ftP95", _ftP95],
			["ftP99", _ftP99],
			["obsMs", "0.00"],
			["srchTot", "na"],
			["srchMaxF", "na"],
			["locSrv", "na"]
		]
	};

	// Check serialized bench line stays below diag_log 1023-byte limit before emitting.
	private _benchPreview = format [
		"[BCOMBAT_BENCH] bench=%1 scenario=%2 trial=%3 %4",
		BCT_currentTest, _scenario, 0,
		(_pairs apply { format ["%1=%2", _x select 0, _x select 1] }) joinString " "
	];
	[count _benchPreview < 950, format ["BCOMBAT_BENCH line too long (%1 bytes) in %2", count _benchPreview, _scenario]] call BCT_assertTrue;
	[_scenario, 0, _pairs] call BCB_emit;

	BTF_uStats = nil;
	BTF_ftEdges = nil;
	BTF_ftCounts = nil;
	BTF_srchMs = nil;
};
