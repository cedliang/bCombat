// Controlled contact-opportunity experiments on e98f9f6.
// Runs in two separate invocations controlled by params[1] (scene):
//   "controlled"     : default gameplay settings (bcombat_allow_lof_safety = false)
//   "controlled_lof" : optional experimental friendly-obstruction control (lof_safety = true, sidestep = false)
//
// Each case spawns fresh actors in an isolated VR cell so forward, reversed, and
// single-event deliveries start from equivalent, uncontaminated initial conditions.

call compile preprocessFileLineNumbers "common.sqf";
call compile preprocessFileLineNumbers "observe.sqf";

private _scene = _this param [0, "controlled"];
private _isLof = _scene == "controlled_lof";

call CO_installFallbackCheck;
call CO_logSettings;
["full"] call CO_startObserve;

// Verify expected baseline settings before running any case.
[bcombat_enable && { bcombat_degradation_distance == -1 } && { bcombat_danger_fsm_timeout == 0.1 },
	"baseline master, full-detail, and FSM timeout must match defaults"] call BCT_assertTrue;
[!bcombat_allow_lof_safety && { !bcombat_allow_lof_sidestep },
	"LOF safety and sidestep must default off before controlled runs"] call BCT_assertTrue;

private _cellIdx = 0;
private _nextOrigin = {
	private _row = floor (_cellIdx / 6);
	private _col = _cellIdx mod 6;
	_cellIdx = _cellIdx + 1;
	[1600 + _col * 500, 1600 + _row * 500, 0]
};

// Spawn fresh isolated shooter + up to 3 enemies + optional squadmate.
// Returns [origin, shooterGrp, shooter, enemyA, enemyB, enemyC, mate, allUnits, walls]
private _makeFixture = {
	params [
		["_needA", true],
		["_needB", true],
		["_needC", false],
		["_needMate", false],
		["_allowMove", false],
		["_shooterClass", "B_Soldier_F"]
	];
	private _o = call _nextOrigin;
	private _sGrp = createGroup [west, true];
	private _s = _sGrp createUnit [_shooterClass, _o, [], 0, "NONE"];
	private _all = [_s];
	private _mate = objNull;
	if (_needMate) then {
		_mate = _sGrp createUnit ["B_Soldier_F", _o vectorAdd [14, 18, 0], [], 0, "NONE"];
		_all pushBack _mate;
	};
	private _spawnEnemy = {
		params ["_offset"];
		private _eg = createGroup [east, true];
		private _eu = _eg createUnit ["O_Soldier_F", _o vectorAdd _offset, [], 0, "NONE"];
		_eu allowDamage false;
		_eu allowFleeing 0;
		_eu setUnitPos "UP";
		_eg setCombatMode "BLUE";
		removeAllWeapons _eu;
		_eu disableAI "ALL";
		_eu setDir 180;
		_all pushBack _eu;
		_eu
	};
	private _eA = if (_needA) then { [[-8, 36, 0]] call _spawnEnemy } else { objNull };
	private _eB = if (_needB) then { [[8, 36, 0]] call _spawnEnemy } else { objNull };
	private _eC = if (_needC) then { [[0, 38, 0]] call _spawnEnemy } else { objNull };

	_s allowDamage false;
	_s allowFleeing 0;
	_s setUnitPos "UP";
	_sGrp setBehaviour "AWARE";
	_sGrp setCombatMode "BLUE";
	_s setUnitCombatMode "BLUE";
	if (!_allowMove) then {
		_s disableAI "MOVE";
		_s disableAI "PATH";
	};
	_s disableAI "AUTOCOMBAT";
	_s disableAI "FSM";
	_s setDir 0;
	_s doWatch (_o vectorAdd [0, 36, 1.5]);

	if (!isNull _mate) then {
		_mate allowDamage false;
		_mate allowFleeing 0;
		_mate setUnitPos "UP";
		removeAllWeapons _mate;
		_mate disableAI "ALL";
		_mate setDir 0;
	};

	private _initOk = [_s, 8] call BCT_waitUnitInit;
	if (!isNull _mate) then { _initOk = _initOk && { [_mate, 8] call BCT_waitUnitInit }; };
	[_initOk, format ["controlled unit init failed at %1", _o]] call BCT_assertTrue;

	// Normalize skill so escalation threshold is deterministic (default skillScale = 0.5).
	_s setVariable ["bcombat_skill", 0.5];
	_s setVariable ["bcombat_suppression_level", 0];
	_s setVariable ["bcombat_alert", nil];

	CO_idByNet = createHashMap;
	CO_unitById = createHashMap;
	["S", _s] call CO_register;
	if (!isNull _eA) then { ["A", _eA] call CO_register; };
	if (!isNull _eB) then { ["B", _eB] call CO_register; };
	if (!isNull _eC) then { ["C", _eC] call CO_register; };
	if (!isNull _mate) then { ["M", _mate] call CO_register; };

	[_o, _sGrp, _s, _eA, _eB, _eC, _mate, _all, []]
};

// Deliver a single controlled batch atomically (unscheduled, matching danger.fsm),
// then observe scheduled task_fire execution and actual shots for _obsSec seconds.
private _deliverAndRecord = {
	params ["_caseName", "_sGrp", "_s", "_batch", ["_combatMode", "YELLOW"], ["_obsSec", 1.2], ["_eA", objNull], ["_eB", objNull], ["_eC", objNull]];
	CO_activeCase = _caseName;

	private _shots = [];
	private _ehId = _s addEventHandler ["FiredMan", {
		params ["_u"];
		private _arr = _u getVariable ["CO_shots", []];
		_arr pushBack [round (time * 1000) / 1000, [assignedTarget _u] call CO_nameOf, [getAttackTarget _u] call CO_nameOf, round (getDir _u)];
		_u setVariable ["CO_shots", _arr];
	}];
	_s setVariable ["CO_shots", _shots];

	// Record exact pre-call visibility and knowledge of all present enemies.
	private _preContacts = [];
	{
		_x params ["_lbl", "_obj"];
		if (!isNull _obj) then {
			private _k = _s targetKnowledge _obj;
			_preContacts pushBack [
				_lbl,
				round (([_s, _obj] call bcombat_fnc_visibility) * 1000) / 1000,
				round ((_s knowsAbout _obj) * 1000) / 1000,
				_k select 0, _k select 1, (_k select 2) > 0,
				if ((_k select 5) > 999) then { 1000 } else { round ((_k select 5) * 1000) / 1000 },
				_k param [7, false],
				[_s, _obj, false] call bcombat_fnc_lof_can_dispatch,
				_obj in (_s targets [true, 500])
			];
		};
	} forEach [["A", _eA], ["B", _eB], ["C", _eC]];

	private _syncTask = "";
	private _syncTaskEnemy = "";
	private _syncAlert = 0;
	private _syncAlertSrc = "";
	private _syncSup = 0;
	private _syncBeh = "";

	isNil {
		_sGrp setCombatMode _combatMode;
		_s setUnitCombatMode _combatMode;
		[_s, _batch] call bcombat_fnc_danger_handle_queue;
		_syncTask = [_s] call bcombat_fnc_task_get_name;
		if (_syncTask == "bcombat_fnc_task_fire") then {
			private _st = _s getVariable "bcombat_fire_state";
			if (!isNil "_st") then { _syncTaskEnemy = [_st getOrDefault ["enemy", objNull]] call CO_nameOf; };
		};
		_syncAlert = round (([_s] call bcombat_fnc_alert_raw) * 100) / 100;
		_syncAlertSrc = ([_s] call bcombat_fnc_alert_source) param [0, ""];
		_syncSup = _s getVariable ["bcombat_suppression_level", 0];
		_syncBeh = behaviour _s;
	};

	// Let scheduled task_fire run its startup (including mode-1 assignedTarget check & engage).
	sleep 0.25;
	private _midTask = [_s] call bcombat_fnc_task_get_name;
	private _midTaskEnemy = "";
	private _midDirect = false;
	private _midLofRej = false;
	if (_midTask == "bcombat_fnc_task_fire") then {
		private _st = _s getVariable "bcombat_fire_state";
		if (!isNil "_st") then {
			_midTaskEnemy = [_st getOrDefault ["enemy", objNull]] call CO_nameOf;
			_midDirect = _st getOrDefault ["directActive", false];
			_midLofRej = _st getOrDefault ["lofRejected", false];
		};
	};
	private _midAssigned = [assignedTarget _s] call CO_nameOf;
	private _midAttack = [getAttackTarget _s] call CO_nameOf;

	if (_obsSec > 0.25) then { sleep (_obsSec - 0.25); };
	private _shotList = +(_s getVariable ["CO_shots", []]);
	private _endTask = [_s] call bcombat_fnc_task_get_name;
	private _endAssigned = [assignedTarget _s] call CO_nameOf;

	// Cleanly release any live task before resetting combatMode.
	if ([_s] call bcombat_fnc_has_task) then { [_s] call bcombat_fnc_task_clear; };
	_sGrp setCombatMode "BLUE";
	_s setUnitCombatMode "BLUE";
	_s removeEventHandler ["FiredMan", _ehId];

	private _postContacts = [];
	{
		_x params ["_lbl", "_obj"];
		if (!isNull _obj) then {
			private _k = _s targetKnowledge _obj;
			_postContacts pushBack [
				_lbl,
				round ((_s knowsAbout _obj) * 1000) / 1000,
				_k select 0, _k select 1, (_k select 2) > 0,
				if ((_k select 5) > 999) then { 1000 } else { round ((_k select 5) * 1000) / 1000 }
			];
		};
	} forEach [["A", _eA], ["B", _eB], ["C", _eC]];

	[
		"caseResult",
		_caseName,
		_preContacts,
		[_syncTask, _syncTaskEnemy, _syncAlert, _syncAlertSrc, _syncSup, _syncBeh],
		[_midTask, _midTaskEnemy, _midDirect, _midLofRej, _midAssigned, _midAttack],
		[_endTask, _endAssigned, count _shotList, _shotList select [0, 3]],
		_postContacts
	] call BCR_log;
};

private _cleanupFixture = {
	params ["_all", "_walls"];
	{ if (!isNull _x) then { deleteVehicle _x; }; } forEach _walls;
	[_all] call BCT_cleanup;
	sleep 0.15;
};

// =========================================================================
// OPTIONAL LOF-SAFETY CONTROL (separate scene: controlled_lof)
// =========================================================================
if (_isLof) exitWith {
	private _savedLof = bcombat_allow_lof_safety;
	private _savedStep = bcombat_allow_lof_sidestep;

	{
		_x params ["_name", "_lofOn", "_blockA", "_blockB", "_order"];
		bcombat_allow_lof_safety = _lofOn;
		bcombat_allow_lof_sidestep = false;

		([true, true, false, true, false, "B_Soldier_AR_F"] call _makeFixture) params ["_o", "_sGrp", "_s", "_eA", "_eB", "", "_mate", "_all", "_walls"];
		private _mate2 = objNull;
		if (_blockB) then {
			_mate2 = _sGrp createUnit ["B_Soldier_F", _o vectorAdd [4, 18, 0], [], 0, "NONE"];
			_mate2 allowDamage false;
			_mate2 setUnitPos "UP";
			removeAllWeapons _mate2;
			_mate2 disableAI "ALL";
			_all pushBack _mate2;
			["M2", _mate2] call CO_register;
			[_mate2, 8] call BCT_waitUnitInit;
		};

		// Place enemies straight north (A) and offset east (B), matching test_lof_safety geometry.
		_eA setPosATL (_o vectorAdd [0, 42, 0]);
		_eB setPosATL (_o vectorAdd [14, 39, 0]);
		_s setDir 0;
		_s doWatch (_o vectorAdd [5, 40, 1.5]);

		private _seenA = [_s, _eA, 12] call CO_waitPersonalSight;
		private _seenB = [_s, _eB, 12] call CO_waitPersonalSight;
		[_seenA && _seenB, format ["%1: shooter must personally see A and B before LOF check", _name]] call BCT_assertTrue;

		if (_blockA) then { _mate setPosATL (_o vectorAdd [0, 18, 0]); } else { _mate setPosATL (_o vectorAdd [-18, 18, 0]); };
		if (_blockB && { !isNull _mate2 }) then {
			// Put mate2 on the line from _o to _eB (fraction 0.45).
			_mate2 setPosATL (_o vectorAdd [14 * 0.45, 39 * 0.45, 0]);
		};
		sleep 0.1;

		// Verify LOF preconditions when LOF is enabled.
		if (_lofOn) then {
			private _la = [_s, _eA, false] call bcombat_fnc_lof_can_dispatch;
			private _lb = [_s, _eB, false] call bcombat_fnc_lof_can_dispatch;
			[_la == !_blockA && { _lb == !_blockB }, format ["%1: LOF preconditions mismatch (A=%2 B=%3)", _name, _la, _lb]] call BCT_assertTrue;
		};

		private _evA = [8, getPosATL _eA, time + 5, _eA];
		private _evB = [8, getPosATL _eB, time + 5, _eB];
		private _batch = switch (_order) do {
			case "A": { [_evA] };
			case "B": { [_evB] };
			case "AB": { [_evA, _evB] };
			case "BA": { [_evB, _evA] };
			default { [] };
		};

		[_name, _sGrp, _s, _batch, "YELLOW", 1.2, _eA, _eB] call _deliverAndRecord;
		[_all, _walls] call _cleanupFixture;
	} forEach [
		["lof_default_off_AB", false, true, false, "AB"],
		["lof_sole_A_blocked", true, true, false, "A"],
		["lof_sole_B_clear", true, true, false, "B"],
		["lof_pair_AB", true, true, false, "AB"],
		["lof_pair_BA", true, true, false, "BA"],
		["lof_both_blocked", true, true, true, "AB"]
	];

	bcombat_allow_lof_safety = _savedLof;
	bcombat_allow_lof_sidestep = _savedStep;
	call CO_stopObserve;
	call CO_removeFallbackCheck;
	["fallback", CO_fallbackSignal, CO_fallbackStop] call BCR_log;
	true
};

// =========================================================================
// FAMILY 1: Two Cause 8 events (default settings, lost visibility vs clear)
// =========================================================================
{
	_x params ["_name", "_wallA", "_wallB", "_order"];
	([true, true, false, false] call _makeFixture) params ["_o", "_sGrp", "_s", "_eA", "_eB", "", "", "_all", "_walls"];

	private _seenA = [_s, _eA, 12] call CO_waitPersonalSight;
	private _seenB = [_s, _eB, 12] call CO_waitPersonalSight;
	[_seenA && _seenB, format ["%1: shooter must see A and B initially", _name]] call BCT_assertTrue;

	if (_wallA) then { _walls pushBack ([_s, _eA, 12] call CO_placeScreen); };
	if (_wallB) then { _walls pushBack ([_s, _eB, 12] call CO_placeScreen); };
	sleep 0.1;

	private _visA = [_s, _eA] call bcombat_fnc_visibility;
	private _visB = [_s, _eB] call bcombat_fnc_visibility;
	[(_visA <= 0.05) == _wallA && { (_visB <= 0.05) == _wallB },
		format ["%1: visibility control failed (visA=%2 visB=%3)", _name, _visA, _visB]] call BCT_assertTrue;
	[!([_s] call bcombat_fnc_suppression_is_active), format ["%1: shooter must start unsuppressed", _name]] call BCT_assertTrue;

	private _evA = [8, getPosATL _eA, time + 5, _eA];
	private _evB = [8, getPosATL _eB, time + 5, _eB];
	private _batch = switch (_order) do {
		case "A": { [_evA] };
		case "B": { [_evB] };
		case "AB": { [_evA, _evB] };
		case "BA": { [_evB, _evA] };
		case "AA": { [_evA, _evA] };
		case "BB": { [_evB, _evB] };
		case "empty": { [] };
		default { [] };
	};

	[_name, _sGrp, _s, _batch, "YELLOW", 1.2, _eA, _eB] call _deliverAndRecord;
	[_all, _walls] call _cleanupFixture;
} forEach [
	["c8_sole_A_closed", true, false, "A"],
	["c8_sole_B_clear", true, false, "B"],
	["c8_pair_AB", true, false, "AB"],
	["c8_pair_BA", true, false, "BA"],
	["c8_pair_AB_swapwall", false, true, "AB"],
	["c8_pair_BA_swapwall", false, true, "BA"],
	["c8_both_closed", true, true, "AB"],
	["c8_dup_A", true, false, "AA"],
	["c8_dup_B", true, false, "BB"],
	["c8_empty", true, false, "empty"]
];

// =========================================================================
// FAMILY 2: Two Cause 0 events (default settings, first-contact handling)
// =========================================================================
{
	_x params ["_name", "_needA", "_needB", "_wallA", "_wallB", "_scriptOnlyA", "_order"];
	([_needA, _needB, false, false] call _makeFixture) params ["_o", "_sGrp", "_s", "_eA", "_eB", "", "", "_all", "_walls"];

	if (_scriptOnlyA && { !isNull _eA }) then {
		// Rebuild A behind a pre-placed screen so S never acquires visual personal sight of A.
		deleteVehicle _eA;
		_all = _all - [_eA];
		private _wPre = createVehicle ["Land_CncWall4_F", _o vectorAdd [-2.6, 12, 0], [], 0, "CAN_COLLIDE"];
		private _dirPre = _o getDir (_o vectorAdd [-8, 36, 0]);
		_wPre setDir _dirPre;
		_wPre setPosATL (_o vectorAdd [(sin _dirPre) * 12, (cos _dirPre) * 12, 0]);
		_walls pushBack _wPre;
		sleep 0.2;
		private _egA = createGroup [east, true];
		_eA = _egA createUnit ["O_Soldier_F", _o vectorAdd [-8, 36, 0], [], 0, "NONE"];
		_eA setPosATL (_o vectorAdd [-8, 36, 0]);
		_eA allowDamage false; _eA allowFleeing 0; _eA setUnitPos "UP";
		_egA setCombatMode "BLUE"; removeAllWeapons _eA; _eA disableAI "ALL"; _eA setDir 180;
		_all pushBack _eA;
		["A", _eA] call CO_register;
		sleep 0.1;
		_s reveal [_eA, 4];
		sleep 0.1;
	} else {
		if (!isNull _eA) then {
			[[_s, _eA, 12] call CO_waitPersonalSight, format ["%1: shooter must see A", _name]] call BCT_assertTrue;
		};
	};
	if (!isNull _eB) then {
		[[_s, _eB, 12] call CO_waitPersonalSight, format ["%1: shooter must see B", _name]] call BCT_assertTrue;
	};

	if (!_scriptOnlyA && { _wallA } && { !isNull _eA }) then { _walls pushBack ([_s, _eA, 12] call CO_placeScreen); };
	if (_wallB && { !isNull _eB }) then { _walls pushBack ([_s, _eB, 12] call CO_placeScreen); };
	sleep 0.1;

	if (!isNull _eA) then {
		private _va = [_s, _eA] call bcombat_fnc_visibility;
		[(_va <= 0.05) == (_wallA || _scriptOnlyA), format ["%1: visA mismatch (%2)", _name, _va]] call BCT_assertTrue;
		if (_scriptOnlyA) then {
			[((_s targetKnowledge _eA) select 2) < 0, format ["%1: script-only A must have negative lastSeen", _name]] call BCT_assertTrue;
		};
	};
	if (!isNull _eB) then {
		private _vb = [_s, _eB] call bcombat_fnc_visibility;
		[(_vb <= 0.05) == _wallB, format ["%1: visB mismatch (%2)", _name, _vb]] call BCT_assertTrue;
	};
	[!([_s] call bcombat_fnc_suppression_is_active), format ["%1: suppression must be inactive before Cause 0", _name]] call BCT_assertTrue;

	private _evA = if (!isNull _eA) then { [0, getPosATL _eA, time + 5, _eA] } else { [] };
	private _evB = if (!isNull _eB) then { [0, getPosATL _eB, time + 5, _eB] } else { [] };
	private _batch = switch (_order) do {
		case "A": { [_evA] };
		case "B": { [_evB] };
		case "AB": { [_evA, _evB] };
		case "BA": { [_evB, _evA] };
		case "BB": { [_evB, _evB] };
		default { [] };
	};

	[_name, _sGrp, _s, _batch, "YELLOW", 1.2, _eA, _eB] call _deliverAndRecord;
	[_all, _walls] call _cleanupFixture;
} forEach [
	["c0_sole_A_closed", true, false, true, false, false, "A"],
	["c0_sole_B_clear", false, true, false, false, false, "B"],
	["c0_pair_AB", true, true, true, false, false, "AB"],
	["c0_pair_BA", true, true, true, false, false, "BA"],
	["c0_both_closed", true, true, true, true, false, "AB"],
	["c0_dup_B", false, true, false, false, false, "BB"],
	["c0_unseen_A_seen_B", true, true, true, false, true, "AB"],
	["c0_prior_known_A_sole_B", true, true, true, false, false, "B"]
];

// Also test Cause 0 during the pre-confirmation window (lastSeen > 0, groupKnows=false, unitKnows=false)
// to observe bcombat_fnc_reveal firing inside process_danger_queue on order [A,B] vs [B,A].
{
	_x params ["_name", "_order"];
	private _o2 = call _nextOrigin;
	private _wA0 = createVehicle ["Land_CncWall4_F", _o2 vectorAdd [-3, 12, 0], [], 0, "CAN_COLLIDE"];
	private _wB0 = createVehicle ["Land_CncWall4_F", _o2 vectorAdd [3, 12, 0], [], 0, "CAN_COLLIDE"];
	_wA0 setDir 0; _wB0 setDir 0;
	private _sGrp2 = createGroup [west, true];
	private _s2 = _sGrp2 createUnit ["B_Soldier_F", _o2, [], 0, "NONE"];
	_s2 allowDamage false; _s2 allowFleeing 0; _s2 setUnitPos "UP";
	_sGrp2 setBehaviour "AWARE"; _sGrp2 setCombatMode "BLUE"; _s2 setUnitCombatMode "BLUE";
	{ _s2 disableAI _x; } forEach ["MOVE", "PATH", "AUTOCOMBAT", "FSM"];
	_s2 setDir 0; _s2 doWatch (_o2 vectorAdd [0, 36, 1.5]);
	[_s2, 8] call BCT_waitUnitInit;
	_s2 setVariable ["bcombat_skill", 0.5];
	_s2 setVariable ["bcombat_suppression_level", 0];
	_s2 setVariable ["bcombat_alert", nil];
	sleep 0.5;
	private _egA = createGroup [east, true];
	private _egB = createGroup [east, true];
	private _eA2 = _egA createUnit ["O_Soldier_F", _o2 vectorAdd [-8, 36, 0], [], 0, "NONE"];
	private _eB2 = _egB createUnit ["O_Soldier_F", _o2 vectorAdd [8, 36, 0], [], 0, "NONE"];
	{ _x allowDamage false; _x allowFleeing 0; _x setUnitPos "UP"; removeAllWeapons _x; _x disableAI "ALL"; _x setDir 180; } forEach [_eA2, _eB2];
	private _dirA = _s2 getDir _eA2;
	private _dirB = _s2 getDir _eB2;
	_wA0 setDir _dirA; _wA0 setPosATL (_o2 vectorAdd [(sin _dirA) * 12, (cos _dirA) * 12, 0]);
	_wB0 setDir _dirB; _wB0 setPosATL (_o2 vectorAdd [(sin _dirB) * 12, (cos _dirB) * 12, 0]);
	sleep 0.3;
	private _preScreened = ([_s2, _eA2] call bcombat_fnc_visibility) <= 0.05
		&& { ([_s2, _eB2] call bcombat_fnc_visibility) <= 0.05 }
		&& { ((_s2 targetKnowledge _eA2) select 2) < 0 }
		&& { ((_s2 targetKnowledge _eB2) select 2) < 0 };
	CO_idByNet = createHashMap; CO_unitById = createHashMap;
	["S", _s2] call CO_register; ["A", _eA2] call CO_register; ["B", _eB2] call CO_register;

	// Drop both screens simultaneously and wait for BOTH to get lastSeen > 0 while flags are still false.
	deleteVehicle _wA0;
	deleteVehicle _wB0;
	private _caught = [{
		private _kA = _s2 targetKnowledge _eA2;
		private _kB = _s2 targetKnowledge _eB2;
		(_kA select 2) > 0 && { (_kB select 2) > 0 }
	}, 10, 0.02] call BCT_waitUntil;
	private _kA = _s2 targetKnowledge _eA2;
	private _kB = _s2 targetKnowledge _eB2;
	private _preConfirm = _preScreened && _caught && { !(_kA select 0) } && { !(_kA select 1) } && { !(_kB select 0) } && { !(_kB select 1) };
	["preConfirmCheck", _name, _preScreened, _caught, _preConfirm, _kA select [0, 2], (_kA select 2) > 0, _kB select [0, 2], (_kB select 2) > 0] call BCR_log;

	// Now occlude A immediately and deliver Cause 0 batch.
	private _wA1 = [_s2, _eA2, 12] call CO_placeScreen;
	private _evA2 = [0, getPosATL _eA2, time + 5, _eA2];
	private _evB2 = [0, getPosATL _eB2, time + 5, _eB2];
	private _batch2 = if (_order == "AB") then { [_evA2, _evB2] } else { [_evB2, _evA2] };
	[_name, _sGrp2, _s2, _batch2, "YELLOW", 1.2, _eA2, _eB2] call _deliverAndRecord;
	[[_s2, _eA2, _eB2], [_wA1]] call _cleanupFixture;
} forEach [
	["c0_preconfirm_AB", "AB"],
	["c0_preconfirm_BA", "BA"]
];

// =========================================================================
// FAMILY 3: Casualty (Cause 5, prio 12) vs Cause 3 (prio 3) + Cause 8 bracket
// =========================================================================
{
	_x params ["_name", "_wallA", "_order"];
	([true, true, false, true] call _makeFixture) params ["_o", "_sGrp", "_s", "_eA", "_eB", "", "_mate", "_all", "_walls"];

	private _seenA = [_s, _eA, 12] call CO_waitPersonalSight;
	private _seenB = [_s, _eB, 12] call CO_waitPersonalSight;
	[_seenA && _seenB, format ["%1: shooter must see A and B", _name]] call BCT_assertTrue;

	if (_wallA) then { _walls pushBack ([_s, _eA, 12] call CO_placeScreen); };
	// Kill squadmate administratively (with allowDamage true) so Cause 5 references a genuine dead groupmate.
	_mate allowDamage true;
	_mate setDamage 1;
	sleep 0.15;
	[!alive _mate, format ["%1: mate must be dead for Cause 5", _name]] call BCT_assertTrue;

	private _ev5 = [5, getPosATL _mate, time + 5, _mate];
	private _ev3B = [3, getPosATL _eB, time + 5, _eB];
	private _ev3A = [3, getPosATL _eA, time + 5, _eA];
	private _ev8B = [8, getPosATL _eB, time + 5, _eB];
	private _batch = switch (_order) do {
		case "5": { [_ev5] };
		case "3B": { [_ev3B] };
		case "5_3B": { [_ev5, _ev3B] };
		case "3B_5": { [_ev3B, _ev5] };
		case "5_5_3B": { [_ev5, _ev5, _ev3B] };
		case "5_3A": { [_ev5, _ev3A] };
		case "5_8B": { [_ev5, _ev8B] };
		default { [] };
	};

	[_name, _sGrp, _s, _batch, "YELLOW", 1.2, _eA, _eB] call _deliverAndRecord;
	[_all, _walls] call _cleanupFixture;
} forEach [
	["c5_sole", true, "5"],
	["c3_sole_B_clear", true, "3B"],
	["c5_c3_pair_53", true, "5_3B"],
	["c5_c3_pair_35", true, "3B_5"],
	["c5_dup_c3", true, "5_5_3B"],
	["c5_c3_closed", true, "5_3A"],
	["c5_c8_pair_58", true, "5_8B"]
];

// =========================================================================
// FAMILY 4: Useful current activity, protected assignment, hold fire, ignored target
// =========================================================================

// 4a. Running task_fire (prio 1) on C, receive Cause 8 on clear B -> refused at task admission (owner_may_act)
{
	([true, true, true, false] call _makeFixture) params ["_o", "_sGrp", "_s", "_eA", "_eB", "_eC", "", "_all", "_walls"];
	private _ok = ([_s, _eB, 12] call CO_waitPersonalSight) && { [_s, _eC, 12] call CO_waitPersonalSight };
	[_ok, "act_fire_running_diff: must see B and C"] call BCT_assertTrue;
	_sGrp setCombatMode "YELLOW";
	_s setUnitCombatMode "YELLOW";
	private _started = [_s, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_eC, 1]] call bcombat_fnc_task_set;
	[_started, "act_fire_running_diff: initial task_fire on C must start"] call BCT_assertTrue;
	sleep 0.2;
	["act_fire_running_diff", _sGrp, _s, [[8, getPosATL _eB, time + 5, _eB]], "YELLOW", 1.0, _eA, _eB, _eC] call _deliverAndRecord;
	[_all, _walls] call _cleanupFixture;
} call { call _this };

// 4b. Running task_fire (prio 1) on B, receive Cause 8 on same B -> in-place refresh
{
	([false, true, false, false] call _makeFixture) params ["_o", "_sGrp", "_s", "", "_eB", "", "", "_all", "_walls"];
	[[_s, _eB, 12] call CO_waitPersonalSight, "act_fire_running_same: must see B"] call BCT_assertTrue;
	_sGrp setCombatMode "YELLOW";
	_s setUnitCombatMode "YELLOW";
	private _started = [_s, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_eB, 1]] call bcombat_fnc_task_set;
	[_started, "act_fire_running_same: initial task_fire on B must start"] call BCT_assertTrue;
	sleep 0.2;
	["act_fire_running_same", _sGrp, _s, [[8, getPosATL _eB, time + 5, _eB]], "YELLOW", 1.0, objNull, _eB] call _deliverAndRecord;
	[_all, _walls] call _cleanupFixture;
} call { call _this };

// 4c. Running initiative task_fire (prio 0) on C, receive Cause 8 on clear B -> preempts/refreshes to B
{
	([false, true, true, false] call _makeFixture) params ["_o", "_sGrp", "_s", "", "_eB", "_eC", "", "_all", "_walls"];
	private _ok = ([_s, _eB, 12] call CO_waitPersonalSight) && { [_s, _eC, 12] call CO_waitPersonalSight };
	[_ok, "act_init_fire_running: must see B and C"] call BCT_assertTrue;
	_sGrp setCombatMode "YELLOW";
	_s setUnitCombatMode "YELLOW";
	private _started = [_s, "bcombat_fnc_task_fire", bcombat_task_prio_initiative, [_eC, 1]] call bcombat_fnc_task_set;
	[_started, "act_init_fire_running: initiative task_fire on C must start"] call BCT_assertTrue;
	sleep 0.2;
	["act_init_fire_running", _sGrp, _s, [[8, getPosATL _eB, time + 5, _eB]], "YELLOW", 1.0, objNull, _eB, _eC] call _deliverAndRecord;
	[_all, _walls] call _cleanupFixture;
} call { call _this };

// 4d. Running task_move_to_cover (prio 100), receive Cause 8 on clear B -> refused at task admission
{
	([false, true, false, false, true] call _makeFixture) params ["_o", "_sGrp", "_s", "", "_eB", "", "", "_all", "_walls"];
	private _coverWall = createVehicle ["Land_CncWall4_F", _o vectorAdd [-16, 4, 0], [], 0, "CAN_COLLIDE"];
	_coverWall setDir 0;
	_walls pushBack _coverWall;
	[[_s, _eB, 12] call CO_waitPersonalSight, "act_cover_running: must see B"] call BCT_assertTrue;
	_sGrp setCombatMode "YELLOW";
	_s setUnitCombatMode "YELLOW";
	private _coverPos = _o vectorAdd [-16, 2.5, 0];
	private _coverArg = [_coverPos, _coverWall, 0, createHashMapFromArray [["class", "hard"], ["height", "full"], ["threatASL", eyePos _eB]]];
	private _started = [_s, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [_coverArg, _eB, "request", -1, time + 10]] call bcombat_fnc_task_set;
	[_started, "act_cover_running: cover move task must start"] call BCT_assertTrue;
	sleep 0.1;
	[([_s] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_move_to_cover", "act_cover_running: cover task must still be active at batch delivery"] call BCT_assertTrue;
	["act_cover_running", _sGrp, _s, [[8, getPosATL _eB, time + 5, _eB]], "YELLOW", 1.0, objNull, _eB] call _deliverAndRecord;
	[_all, _walls] call _cleanupFixture;
} call { call _this };

// 4e. Protected visible assignment (assignedTarget == C, C visible), receive Cause 8 on B -> admitted on B, mode-1 substitutes C at execution!
{
	([false, true, true, false] call _makeFixture) params ["_o", "_sGrp", "_s", "", "_eB", "_eC", "", "_all", "_walls"];
	private _ok = ([_s, _eB, 12] call CO_waitPersonalSight) && { [_s, _eC, 12] call CO_waitPersonalSight };
	[_ok, "act_assigned_visible: must see B and C"] call BCT_assertTrue;
	_s doTarget _eC;
	private _asg = [{ assignedTarget _s == _eC }, 3, 0.05] call BCT_waitUntil;
	[_asg, "act_assigned_visible: assignedTarget must be C"] call BCT_assertTrue;
	["act_assigned_visible", _sGrp, _s, [[8, getPosATL _eB, time + 5, _eB]], "YELLOW", 1.2, objNull, _eB, _eC] call _deliverAndRecord;
	[_all, _walls] call _cleanupFixture;
} call { call _this };

// 4f. Occluded assignment (assignedTarget == C, C walled), receive Cause 8 on B -> mode-1 does not keep occluded C, engages B
{
	([false, true, true, false] call _makeFixture) params ["_o", "_sGrp", "_s", "", "_eB", "_eC", "", "_all", "_walls"];
	_eB setPosATL (_o vectorAdd [14, 36, 0]);
	private _ok = ([_s, _eB, 12] call CO_waitPersonalSight) && { [_s, _eC, 12] call CO_waitPersonalSight };
	[_ok, "act_assigned_occluded: must see B and C"] call BCT_assertTrue;
	_s doTarget _eC;
	private _asg = [{ assignedTarget _s == _eC }, 3, 0.05] call BCT_waitUntil;
	[_asg, "act_assigned_occluded: assignedTarget must be C"] call BCT_assertTrue;
	_walls pushBack ([_s, _eC, 22] call CO_placeScreen);
	sleep 0.1;
	[[_s, _eC] call bcombat_fnc_visibility <= 0.05 && { [_s, _eB] call bcombat_fnc_visibility > 0.9 },
		format ["act_assigned_occluded: C must be occluded and B clear (visC=%1 visB=%2)", [_s, _eC] call bcombat_fnc_visibility, [_s, _eB] call bcombat_fnc_visibility]] call BCT_assertTrue;
	["act_assigned_occluded", _sGrp, _s, [[8, getPosATL _eB, time + 5, _eB]], "YELLOW", 1.2, objNull, _eB, _eC] call _deliverAndRecord;
	[_all, _walls] call _cleanupFixture;
} call { call _this };

// 4g. Hold fire (GREEN) -> rejected at may_open_fire eligibility gate
{
	([false, true, false, false] call _makeFixture) params ["_o", "_sGrp", "_s", "", "_eB", "", "", "_all", "_walls"];
	[[_s, _eB, 12] call CO_waitPersonalSight, "act_hold_fire: must see B"] call BCT_assertTrue;
	["act_hold_fire", _sGrp, _s, [[8, getPosATL _eB, time + 5, _eB]], "GREEN", 0.8, objNull, _eB] call _deliverAndRecord;
	[_all, _walls] call _cleanupFixture;
} call { call _this };

// 4h. Ignored target A paired with clear B (Cause 8, dist < 50): passes danger_handle_queue, refused in task_set!
{
	_x params ["_name", "_order"];
	([true, true, false, false] call _makeFixture) params ["_o", "_sGrp", "_s", "_eA", "_eB", "", "", "_all", "_walls"];
	private _ok = ([_s, _eA, 12] call CO_waitPersonalSight) && { [_s, _eB, 12] call CO_waitPersonalSight };
	[_ok, format ["%1: must see A and B", _name]] call BCT_assertTrue;
	_sGrp ignoreTarget [_eA, true];
	sleep 0.1;
	[[_s, _eA] call bcombat_fnc_is_target_ignored, format ["%1: A must be ignored", _name]] call BCT_assertTrue;
	private _evA = [8, getPosATL _eA, time + 5, _eA];
	private _evB = [8, getPosATL _eB, time + 5, _eB];
	private _batch = if (_order == "AB") then { [_evA, _evB] } else { [_evB, _evA] };
	[_name, _sGrp, _s, _batch, "YELLOW", 1.2, _eA, _eB] call _deliverAndRecord;
	[_all, _walls] call _cleanupFixture;
} forEach [
	["act_ignored_pair_AB", "AB"],
	["act_ignored_pair_BA", "BA"]
];

call CO_stopObserve;
call CO_removeFallbackCheck;
["fallback", CO_fallbackSignal, CO_fallbackStop] call BCR_log;
true
