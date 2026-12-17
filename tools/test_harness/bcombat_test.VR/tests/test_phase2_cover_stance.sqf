// Cover and stance integration tests:
// Cover solver (threat-directional cover solver, hard/soft scoring, rotated walls, <5m exposed vs occluded, unknown non-leak),
// Building cover (occlusion-scored building cover, multi-unit slot sharing, floor-aware reservations & physical occupancy),
// Stance (low-cover prone guard, active-fire peeking & drop-back lifecycle, cover-transit priority, roll safety).

private _savedDangerMax = bcombat_danger_max_distance;
private _savedDegrade = bcombat_degradation_distance;
private _savedCoverRadius = bcombat_cover_radius;
private _savedFancy = bcombat_allow_prone_rolls;
private _savedFancyFreq = bcombat_prone_roll_chance;
private _savedAllowSmoke = bcombat_allow_smoke_grenades;

bcombat_danger_max_distance = -1;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_smoke_grenades = false;

private _cleanupObjs = [];
private _cleanupUnits = [];

// =========================================================================
// Solver-1: Rotated wall (Land_Stone_8m_F) - exposed < 5m moves to leeward side;
//       already-occluded soldier on leeward side stays put.
// =========================================================================
private _wall = createVehicle ["Land_Stone_8m_F", [5000, 2000, 0], [], 0, "CAN_COLLIDE"];
_wall setDir 35;
_cleanupObjs pushBack _wall;

private _enemy4 = [east, [5000, 2065, 0]] call BCT_spawnUnit;
_enemy4 allowDamage false;
removeAllWeapons _enemy4;
_enemy4 disableAI "ALL";
_cleanupUnits pushBack _enemy4;
[_enemy4, 8] call BCT_waitUnitInit;

// Compute exact world positions 2.0m on the exposed (enemy-facing) side and 1.2m on the leeward side.
private _wallThreatModel = _wall worldToModel (getPosATL _enemy4);
private _exposedSide = [-1, 1] select ((_wallThreatModel select 1) > 0);
private _exposedPos = _wall modelToWorld [0, _exposedSide * 2.0, 0];
_exposedPos set [2, 0];
private _leewardPos = _wall modelToWorld [0, -(_exposedSide) * 1.2, 0];
_leewardPos set [2, 0];

private _uExposed = [west, _exposedPos] call BCT_spawnUnit;
private _uCovered = [west, _leewardPos] call BCT_spawnUnit;
{
	_x allowDamage false;
	_x allowFleeing 0;
	removeAllWeapons _x;
	_x disableAI "AUTOCOMBAT";
	(group _x) setBehaviour "COMBAT";
	(group _x) setCombatMode "BLUE";
	_cleanupUnits pushBack _x;
	[_x, 8] call BCT_waitUnitInit;
	_x reveal [_enemy4, 4];
} forEach [_uExposed, _uCovered];

private _t4AnchorExp = [_uExposed, _enemy4] call bcombat_fnc_get_threat_anchor;
[_t4AnchorExp select 0, "solver: revealed enemy should provide a valid perceived threat anchor"] call BCT_assertTrue;
private _t4ThreatASL = _t4AnchorExp select 1;

// Exposed soldier < 5m from rotated wall must NOT be considered in cover and MUST receive a leeward destination.
[([_uExposed, _t4ThreatASL, _enemy4] call bcombat_fnc_unit_in_cover) select 0, "exposed soldier 2m in front of rotated wall must not count as in cover"] call BCT_assertFalse;

private _wallCover = [_uExposed, _enemy4, [25, 0]] call bcombat_fnc_find_cover_pos;
[!isNil "_wallCover", "exposed soldier within 5m of rotated wall should find leeward cover instead of early-aborting"] call BCT_assertTrue;
if (!isNil "_wallCover") then {
	private _cPos = _wallCover select 0;
	private _cObj = _wallCover select 1;
	private _cKind = _wallCover select 2;
	private _cMeta = _wallCover select 3;

	[_cObj, _wall, "rotated wall should be selected as cover object"] call BCT_assertEqual;
	[_cKind, 2, "outdoor wall cover kind should be 2"] call BCT_assertEqual;
	[_cMeta get "class", "hard", "stone wall should be classified as hard cover"] call BCT_assertEqual;
	[_cMeta get "height", "full", "2.4m stone wall should be classified as full height cover"] call BCT_assertEqual;

	// Leeward side must be opposite the enemy in wall model space and not at object center.
	private _cPosModel = _wall worldToModel _cPos;
	[(_cPosModel select 1) * _exposedSide < -0.5, format ["cover point must lie on leeward side of rotated wall (modelY=%1 exposedSide=%2)", _cPosModel select 1, _exposedSide]] call BCT_assertTrue;
	[_cPos distance2D (getPosATL _wall) > 0.7, "cover point must use standoff clearance, not wall origin"] call BCT_assertTrue;

	private _cLowASL = (AGLToASL _cPos) vectorAdd [0, 0, 0.60];
	[[_t4ThreatASL, _cLowASL, _uExposed, _enemy4] call bcombat_fnc_is_hard_occluded, "projected leeward cover point must be FIRE-occluded from threat"] call BCT_assertTrue;

	// Execute real task_move_to_cover for the short (< 5m) step around the wall and verify arrival occlusion.
	private _dispatchedWall = [_uExposed, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [_wallCover, _enemy4]] call bcombat_fnc_task_set;
	[_dispatchedWall, "short move (< 5m) to leeward side of rotated wall should dispatch"] call BCT_assertTrue;

	private _movedBehindWall = [{
		!([_uExposed] call bcombat_fnc_has_task)
			&& { ([_uExposed, _t4ThreatASL, _enemy4] call bcombat_fnc_unit_in_cover) select 0 }
	}, 12, 0.1] call BCT_waitUntil;
	[_movedBehindWall, format ["exposed soldier should walk around rotated wall and arrive occluded (pos=%1 model=%2)", getPosATL _uExposed, _wall worldToModel (getPosATL _uExposed)]] call BCT_assertTrue;
	[_uExposed] call bcombat_fnc_task_clear;
};

// Soldier already occluded on the leeward side of the rotated wall must stay put.
[([_uCovered, _t4ThreatASL, _enemy4] call bcombat_fnc_unit_in_cover) select 0, "soldier on leeward side of rotated wall should report already in cover"] call BCT_assertTrue;
private _alreadyCoverRes = [_uCovered, _enemy4, [25, 0]] call bcombat_fnc_find_cover_pos;
[isNil "_alreadyCoverRes", "already-occluded soldier should not receive a new cover move"] call BCT_assertTrue;

bcombat_cover_radius = [25, 0];
_uCovered setVariable ["bcombat_move_to_cover_checktime", -10];
_uCovered setVariable ["bcombat_suppression_level", 40];
private _reactCovered = [_uCovered, _enemy4, true, 65, 0] call bcombat_fnc_react_cover;
[_reactCovered, "react_cover should return false (stay put) when soldier is already occluded behind wall"] call BCT_assertFalse;
[!([_uCovered] call bcombat_fnc_has_task), "already-occluded soldier must not start a cover move task"] call BCT_assertTrue;

// =========================================================================
// Solver-2: Low hard cover (Land_BagFence_Long_F 0.91m & Land_CncBarrier_F 0.71m)
// =========================================================================
private _bagFence = createVehicle ["Land_BagFence_Long_F", [5100, 2000, 0], [], 0, "CAN_COLLIDE"];
_bagFence setDir 0;
_cleanupObjs pushBack _bagFence;

private _uBag = [west, [5106, 1995, 0]] call BCT_spawnUnit;
private _eBag = [east, [5100, 2065, 0]] call BCT_spawnUnit;
{
	_x allowDamage false;
	removeAllWeapons _x;
	_x disableAI "ALL";
	_cleanupUnits pushBack _x;
	[_x, 8] call BCT_waitUnitInit;
} forEach [_uBag, _eBag];
_uBag reveal [_eBag, 4];

private _bagCover = [_uBag, _eBag, [25, 0]] call bcombat_fnc_find_cover_pos;
[!isNil "_bagCover", "0.91m Land_BagFence_Long_F should be accepted as hard low cover"] call BCT_assertTrue;
if (!isNil "_bagCover") then {
	[_bagCover select 1, _bagFence, "bag fence should be selected"] call BCT_assertEqual;
	[(_bagCover select 3) get "class", "hard", "bag fence should be classified hard"] call BCT_assertEqual;
	[(_bagCover select 3) get "height", "low", "0.91m bag fence should be classified low height"] call BCT_assertEqual;
	[((_bagCover select 0) select 1) < 2000, "bag fence cover spot should lie south (leeward) of fence"] call BCT_assertTrue;
};

private _cncBarrier = createVehicle ["Land_CncBarrier_F", [5150, 2000, 0], [], 0, "CAN_COLLIDE"];
_cncBarrier setDir 0;
_cleanupObjs pushBack _cncBarrier;

private _uCnc = [west, [5155, 1995, 0]] call BCT_spawnUnit;
private _eCnc = [east, [5150, 2065, 0]] call BCT_spawnUnit;
{
	_x allowDamage false;
	removeAllWeapons _x;
	_x disableAI "ALL";
	_cleanupUnits pushBack _x;
	[_x, 8] call BCT_waitUnitInit;
} forEach [_uCnc, _eCnc];
_uCnc reveal [_eCnc, 4];

private _cncCover = [_uCnc, _eCnc, [25, 0]] call bcombat_fnc_find_cover_pos;
[!isNil "_cncCover", "0.71m Land_CncBarrier_F should pass 0.65m height threshold as hard low cover"] call BCT_assertTrue;
if (!isNil "_cncCover") then {
	[_cncCover select 1, _cncBarrier, "concrete barrier should be selected"] call BCT_assertEqual;
	[(_cncCover select 3) get "class", "hard", "concrete barrier should be classified hard"] call BCT_assertEqual;
	[(_cncCover select 3) get "height", "low", "0.71m concrete barrier should be classified low height"] call BCT_assertEqual;
};

// =========================================================================
// Solver-3: Utility scoring - hard vs soft & away-from-threat vs advancing-toward-threat
// =========================================================================
private _uScore = [west, [5200, 2000, 0]] call BCT_spawnUnit;
private _eScore = [east, [5200, 2070, 0]] call BCT_spawnUnit;
{
	_x allowDamage false;
	removeAllWeapons _x;
	_x disableAI "ALL";
	_cleanupUnits pushBack _x;
	[_x, 8] call BCT_waitUnitInit;
} forEach [_uScore, _eScore];
_uScore reveal [_eScore, 4];

private _wallToward = createVehicle ["Land_Stone_8m_F", [5200, 2009, 0], [], 0, "CAN_COLLIDE"];
private _wallAway = createVehicle ["Land_Stone_8m_F", [5200, 1989, 0], [], 0, "CAN_COLLIDE"];
_cleanupObjs append [_wallToward, _wallAway];

private _dirScoreCover = [_uScore, _eScore, [30, 0]] call bcombat_fnc_find_cover_pos;
[!isNil "_dirScoreCover", "directional score test should find cover"] call BCT_assertTrue;
if (!isNil "_dirScoreCover") then {
	[_dirScoreCover select 1, _wallAway, "solver should prefer cover 11m away over sprinting 9m toward the shooter"] call BCT_assertEqual;
};
deleteVehicle _wallToward;
deleteVehicle _wallAway;

// Hard cover vs soft concealment score comparison at comparable distance (hard 10m vs soft 7m).
private _uSoftPos = getPosASL _uScore;
private _tSoftASL = ([_uScore, _eScore] call bcombat_fnc_get_threat_anchor) select 1;
private _hardScore10 = [_uSoftPos, _uSoftPos vectorAdd [10, 0, 0], _tSoftASL, true, "hard", "low", false, 0] call bcombat_fnc_cover_score;
private _softScore7 = [_uSoftPos, _uSoftPos vectorAdd [7, 0, 0], _tSoftASL, true, "soft", "low", false, 0] call bcombat_fnc_cover_score;
[_hardScore10 > _softScore7, format ["hard low cover at 10m (%1) should decisively outscore soft concealment at 7m (%2)", _hardScore10, _softScore7]] call BCT_assertTrue;

// =========================================================================
// Solver-4: Two same-group squadmates sharing a long wall without stacking
// =========================================================================
private _shareWall = createVehicle ["Land_Stone_8m_F", [5250, 2000, 0], [], 0, "CAN_COLLIDE"];
_shareWall setDir 0;
_cleanupObjs pushBack _shareWall;

private _shareGrp = createGroup [west, true];
private _mate1 = _shareGrp createUnit ["B_Soldier_F", [5250, 1994, 0], [], 0, "NONE"];
private _mate2 = _shareGrp createUnit ["B_Soldier_F", [5250.4, 1994, 0], [], 0, "NONE"];
private _shareEnemy = [east, [5250, 2065, 0]] call BCT_spawnUnit;
{
	_x allowDamage false;
	removeAllWeapons _x;
	_x disableAI "ALL";
	_cleanupUnits pushBack _x;
	[_x, 8] call BCT_waitUnitInit;
} forEach [_mate1, _mate2, _shareEnemy];
_cleanupUnits pushBack _shareGrp;
_mate1 reveal [_shareEnemy, 4];
_mate2 reveal [_shareEnemy, 4];

private _mate1Cover = [_mate1, _shareEnemy, [25, 0]] call bcombat_fnc_find_cover_pos;
[!isNil "_mate1Cover", "first squadmate should find a slot on long wall"] call BCT_assertTrue;
if (!isNil "_mate1Cover") then {
	[_mate1, _mate1Cover select 0, 25] call bcombat_fnc_cover_blacklist_add;
	private _mate2Cover = [_mate2, _shareEnemy, [25, 0]] call bcombat_fnc_find_cover_pos;
	[!isNil "_mate2Cover", "second squadmate should find an alternate slot on the same 8m wall"] call BCT_assertTrue;
	if (!isNil "_mate2Cover") then {
		[_mate2Cover select 1, _shareWall, "second squadmate should share the same long wall"] call BCT_assertEqual;
		private _sepSqr = (AGLToASL (_mate1Cover select 0)) distanceSqr (AGLToASL (_mate2Cover select 0));
		[_sepSqr >= 3.0, format ["squadmates sharing a wall should be spaced >= 1.73m apart (distSqr=%1)", _sepSqr]] call BCT_assertTrue;
	};
	[_mate1] call bcombat_fnc_cover_blacklist_release;
	[(_shareGrp getVariable ["bcombat_cover_blacklist", []]), [], "cover_blacklist_release should clear unit's reservation"] call BCT_assertEqual;
};

// =========================================================================
// Solver-5: Unknown contact non-leak invariance check
// =========================================================================
private _unkWall = createVehicle ["Land_Stone_8m_F", [5300, 2000, 0], [], 0, "CAN_COLLIDE"];
_unkWall setDir 0;
_cleanupObjs pushBack _unkWall;

private _uUnk = [west, [5300, 1994, 0]] call BCT_spawnUnit;
private _eUnk = [east, [5300, 2065, 0]] call BCT_spawnUnit;
{
	_x allowDamage false;
	removeAllWeapons _x;
	_x disableAI "ALL";
	_cleanupUnits pushBack _x;
	[_x, 8] call BCT_waitUnitInit;
} forEach [_uUnk, _eUnk];

[([_uUnk, _eUnk] call bcombat_fnc_get_target_knowledge) select 0, "unknown contact should have isKnown=false"] call BCT_assertFalse;
private _unkCoverN = [_uUnk, _eUnk, [25, 0]] call bcombat_fnc_find_cover_pos;
_eUnk setPosATL [5300, 1935, 0]; // Move hidden shooter to opposite South side
private _unkCoverS = [_uUnk, _eUnk, [25, 0]] call bcombat_fnc_find_cover_pos;
_eUnk setPosATL [5365, 2000, 0]; // Move hidden shooter to East
private _unkCoverE = [_uUnk, _eUnk, [25, 0]] call bcombat_fnc_find_cover_pos;

[!isNil "_unkCoverN" && { !isNil "_unkCoverS" } && { !isNil "_unkCoverE" }, "unknown-contact fallback should still find nearby hard shelter"] call BCT_assertTrue;
if (!isNil "_unkCoverN" && { !isNil "_unkCoverS" } && { !isNil "_unkCoverE" }) then {
	[(_unkCoverN select 0) distance2D (_unkCoverS select 0) < 0.01, "unknown contact cover choice must not leak shooter North vs South position"] call BCT_assertTrue;
	[(_unkCoverN select 0) distance2D (_unkCoverE select 0) < 0.01, "unknown contact cover choice must not leak shooter North vs East position"] call BCT_assertTrue;
};

// =========================================================================
// Building-1: Occlusion-scored building cover (Land_Cargo_HQ_V1_F, 13 slots, enemy 80m North)
//     + multi-unit reservation + physical occupancy + 3D floor separation + real travel
// =========================================================================
private _hq = createVehicle ["Land_Cargo_HQ_V1_F", [5400, 2000, 0], [], 0, "CAN_COLLIDE"];
_hq setDir 0;
_cleanupObjs pushBack _hq;

private _hqSlots = _hq buildingPos -1;
[count _hqSlots >= 10, format ["Land_Cargo_HQ_V1_F should expose >= 10 buildingPos slots (got %1)", count _hqSlots]] call BCT_assertTrue;

private _hqEnemy = [east, [5400, 2080, 0]] call BCT_spawnUnit;
_hqEnemy allowDamage false;
removeAllWeapons _hqEnemy;
_hqEnemy disableAI "ALL";
_cleanupUnits pushBack _hqEnemy;
[_hqEnemy, 8] call BCT_waitUnitInit;

private _hqGrp = createGroup [west, true];
private _hqUnit1 = _hqGrp createUnit ["B_Soldier_F", [5400, 1986, 0], [], 0, "NONE"];
private _hqUnit2 = _hqGrp createUnit ["B_Soldier_F", [5402, 1986, 0], [], 0, "NONE"];
private _hqOcc = [west, [5380, 1986, 0]] call BCT_spawnUnit; // Separate group garrison occupant
{
	_x allowDamage false;
	_x allowFleeing 0;
	removeAllWeapons _x;
	_x disableAI "AUTOCOMBAT";
	(group _x) setBehaviour "COMBAT";
	(group _x) setCombatMode "BLUE";
	_cleanupUnits pushBack _x;
	[_x, 8] call BCT_waitUnitInit;
} forEach [_hqUnit1, _hqUnit2, _hqOcc];
_cleanupUnits pushBack _hqGrp;
_hqOcc disableAI "ALL";
_hqUnit1 reveal [_hqEnemy, 4];
_hqUnit2 reveal [_hqEnemy, 4];

private _hqThreatASL = ([_hqUnit1, _hqEnemy] call bcombat_fnc_get_threat_anchor) select 1;
// Verify fixture geometry: at least one exposed slot and multiple occluded slots from 80m North.
private _exposedSlots = _hqSlots select {
	!([_hqThreatASL, (AGLToASL _x) vectorAdd [0, 0, 0.85], _hqUnit1, _hqEnemy] call bcombat_fnc_is_hard_occluded)
};
private _occludedSlots = _hqSlots - _exposedSlots;
[count _exposedSlots >= 1 && { count _occludedSlots >= 4 }, format ["Cargo HQ north fixture should have both exposed (%1) and occluded (%2) slots", count _exposedSlots, count _occludedSlots]] call BCT_assertTrue;

private _hqCover1 = [_hqUnit1, _hqEnemy, [0, 30]] call bcombat_fnc_find_cover_pos;
[!isNil "_hqCover1", "building cover: should find an occluded building slot in Cargo HQ"] call BCT_assertTrue;
if (!isNil "_hqCover1") then {
	private _slot1 = _hqCover1 select 0;
	[_hqCover1 select 1, _hq, "building cover: cover object should be Cargo HQ"] call BCT_assertEqual;
	[_hqCover1 select 2, 1, "building cover: cover kind should be 1 (building)"] call BCT_assertEqual;
	[!(_slot1 in _exposedSlots), "building cover: must avoid exposed north roof/balcony slots"] call BCT_assertTrue;
	[[_hqThreatASL, (AGLToASL _slot1) vectorAdd [0, 0, 0.85], _hqUnit1, _hqEnemy] call bcombat_fnc_is_hard_occluded, "building cover: chosen slot must be occluded from North threat"] call BCT_assertTrue;
	[(_slot1 select 2) < 1.5, format ["building cover: should prefer ground-floor occluded slot over upper floor (z=%1)", _slot1 select 2]] call BCT_assertTrue;

	// 3D floor separation check: reserving _slot1 must NOT block a point 3.4m vertically above it.
	[_hqUnit1, _slot1, 35] call bcombat_fnc_cover_blacklist_add;
	[[_hqGrp, AGLToASL _slot1] call bcombat_fnc_cover_is_reserved, "reserved building slot should report reserved"] call BCT_assertTrue;
	[[_hqGrp, (AGLToASL _slot1) vectorAdd [0, 0, 3.4]] call bcombat_fnc_cover_is_reserved, "reservation on ground floor must not block vertically stacked upper floor"] call BCT_assertFalse;

	// Pick next best slot for _hqUnit2, then physically place _hqOcc on it to verify physical occupancy skipping too.
	private _hqCover2Preview = [_hqUnit2, _hqEnemy, [0, 30]] call bcombat_fnc_find_cover_pos;
	[!isNil "_hqCover2Preview", "second squadmate should find a second occluded slot in the same Cargo HQ"] call BCT_assertTrue;
	if (!isNil "_hqCover2Preview") then {
		private _slot2 = _hqCover2Preview select 0;
		[_slot2 isNotEqualTo _slot1, "second squadmate must receive a distinct slot from reserved slot1"] call BCT_assertTrue;

		_hqOcc setPosATL _slot2;
		sleep 0.05;
		private _hqCover2AfterOcc = [_hqUnit2, _hqEnemy, [0, 30]] call bcombat_fnc_find_cover_pos;
		[!isNil "_hqCover2AfterOcc", "second squadmate should skip physically occupied slot and pick a third occluded slot"] call BCT_assertTrue;
		if (!isNil "_hqCover2AfterOcc") then {
			private _slot3 = _hqCover2AfterOcc select 0;
			[_slot3 isNotEqualTo _slot1 && { _slot3 isNotEqualTo _slot2 }, "third slot must avoid both reserved slot1 and physically occupied slot2"] call BCT_assertTrue;
		};
	};

	// Real AI travel to the chosen ground-floor Cargo HQ slot.
	private _hqMoved = [_hqUnit1, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [_hqCover1, _hqEnemy]] call bcombat_fnc_task_set;
	[_hqMoved, "building cover: ground-floor building cover task should dispatch"] call BCT_assertTrue;
	private _hqArrived = [{
		!([_hqUnit1] call bcombat_fnc_has_task)
			&& { _hqUnit1 distance _slot1 <= 2.5 }
	}, 32, 0.1] call BCT_waitUntil;
	if (!_hqArrived) then {
		diag_log format [
			"[BCOMBAT_TEST] building HQ DIAG dist=%1 pos=%2 slot=%3 cmd=%4 expDest=%5 task=%6 ready=%7 fail=%8 inCover=%9",
			_hqUnit1 distance _slot1,
			getPosATL _hqUnit1,
			_slot1,
			currentCommand _hqUnit1,
			expectedDestination _hqUnit1,
			[_hqUnit1] call bcombat_fnc_task_get_name,
			unitReady _hqUnit1,
			moveToFailed _hqUnit1,
			[_hqUnit1, _hqThreatASL, _hqEnemy] call bcombat_fnc_unit_in_cover
		];
	};
	[_hqArrived, format ["soldier should navigate into reachable Cargo HQ ground-floor slot (dist=%1 pos=%2 target=%3)", _hqUnit1 distance _slot1, getPosATL _hqUnit1, _slot1]] call BCT_assertTrue;
	[_hqUnit1] call bcombat_fnc_task_clear;
	[_hqUnit1] call bcombat_fnc_cover_blacklist_release;
};

// =========================================================================
// Stance-1: Low-cover prone guard (open ground -> Down; bag fence & CncBarrier -> Middle)
// =========================================================================
private _t6Enemy = [east, [5500, 2080, 0]] call BCT_spawnUnit;
_t6Enemy allowDamage false;
removeAllWeapons _t6Enemy;
_t6Enemy disableAI "ALL";
_t6Enemy setUnitPos "UP";
_cleanupUnits pushBack _t6Enemy;
[_t6Enemy, 8] call BCT_waitUnitInit;

private _t6Unit = [west, [5500, 2000, 0]] call BCT_spawnUnit;
_t6Unit allowDamage false;
_t6Unit allowFleeing 0;
_t6Unit disableAI "PATH";
_t6Unit disableAI "AUTOCOMBAT";
_t6Unit disableAI "FSM";
(group _t6Unit) setBehaviour "COMBAT";
(group _t6Unit) setCombatMode "BLUE";
_t6Unit setDir 0;
_t6Unit setUnitPos "UP";
_cleanupUnits pushBack _t6Unit;
[_t6Unit, 8] call BCT_waitUnitInit;
_t6Unit reveal [_t6Enemy, 4];

// Open-ground control (> 50m enemy, inside timeout_min): baseline must still choose "Down".
private _openStance = [_t6Unit, time + 10, time + 20, time + 30] call bcombat_fnc_stance_set;
[_openStance, "Down", "open-ground rifleman with threat at 80m inside timeout_min should choose Down"] call BCT_assertEqual;

// Behind Land_BagFence_Long_F (0.91m): low-cover prone guard must select "Middle" instead of blinding in "Down".
private _t6Fence = createVehicle ["Land_BagFence_Long_F", [5500, 2001.2, 0], [], 0, "CAN_COLLIDE"];
_t6Fence setDir 0;
_cleanupObjs pushBack _t6Fence;

private _bagStance = [_t6Unit, time + 10, time + 20, time + 30] call bcombat_fnc_stance_set;
[_bagStance, "Middle", "rifleman behind 0.91m Land_BagFence_Long_F should select Middle instead of Down"] call BCT_assertEqual;

// Trigger suppression and verify actual physical stance settles into CROUCH behind bag fence.
_t6Unit setUnitPos "AUTO";
[_t6Unit, 1, 40, time + 20, time + 30, time + 45, _t6Enemy] call bcombat_fnc_fsm_trigger;
private _crouchedBehindBag = [{ stance _t6Unit == "CROUCH" }, 4, 0.05] call BCT_waitUntil;
[_crouchedBehindBag, format ["suppressed rifleman behind bag fence should physically crouch (stance=%1 unitPos=%2)", stance _t6Unit, unitPos _t6Unit]] call BCT_assertTrue;

// Cover-transit priority override: moving to cover must still return "Up" even when crouched behind low cover.
[_t6Unit, [5510, 2000, 0]] call bcombat_fnc_cover_begin;
[[_t6Unit, time + 10, time + 20, time + 30] call bcombat_fnc_stance_set, "Up", "cover-transit override must still take priority over low-cover Middle"] call BCT_assertEqual;
[_t6Unit] call bcombat_fnc_cover_end_move;

// =========================================================================
// Stance-2: Active-fire peek lifecycle on PATH-disabled garrison defender behind bag fence
//       (entry at level 40 -> drop on level > 65 -> re-enter -> drop on empty mag ->
//        re-enter -> drop on sight loss -> re-enter -> drop on task_fire end)
// =========================================================================
(group _t6Unit) setCombatMode "YELLOW";
private _peekStarted = [_t6Unit, "bcombat_fnc_task_fire", bcombat_task_prio_return_fire, [_t6Enemy, 2]] call bcombat_fnc_task_set;
[_peekStarted, "garrisoned defender behind bag fence should start task_fire"] call BCT_assertTrue;
private _t6FireState = _t6Unit getVariable ["bcombat_fire_state", createHashMap];
_t6FireState set ["engageUntil", time + 30];

private _enteredPeek = [{
	(_t6Unit getVariable ["bcombat_peek_stance", ""]) == "Up"
		&& { (toUpper (unitPos _t6Unit)) == "UP" }
}, 3, 0.05] call BCT_waitUntil;
if (!_enteredPeek) then {
	private _dbgAnc = [_t6Unit, _t6Enemy] call bcombat_fnc_get_threat_anchor;
	private _dbgASL = _dbgAnc select 1;
	private _dbgBase = getPosASL _t6Unit;
	private _dbgEye = [_dbgBase select 0, _dbgBase select 1, (_dbgBase select 2) + 1.55];
	diag_log format [
		"[BCOMBAT_TEST] peek DIAG task=%1 lvl=%2 wep=%3 wState=%4 anc=%5 clr85=%6 clr150=%7 visUp=%8 stance=%9 unitPos=%10",
		[_t6Unit] call bcombat_fnc_task_get_name,
		_t6Unit getVariable ["bcombat_suppression_level", -1],
		currentWeapon _t6Unit,
		weaponState _t6Unit,
		_dbgAnc,
		[_t6Unit, _dbgASL, 0.80, _t6Enemy, 2.5] call bcombat_fnc_muzzle_probe_clear,
		[_t6Unit, _dbgASL, 1.50, _t6Enemy, 2.5] call bcombat_fnc_muzzle_probe_clear,
		[_t6Unit, "VIEW", _t6Enemy] checkVisibility [_dbgEye, aimPos _t6Enemy],
		stance _t6Unit,
		unitPos _t6Unit
	];
};
[_enteredPeek, format ["crouched soldier behind 0.91m bag fence should peek Up at suppression 40 (peek=%1 unitPos=%2 stance=%3)", _t6Unit getVariable ["bcombat_peek_stance", ""], unitPos _t6Unit, stance _t6Unit]] call BCT_assertTrue;

// Heavy suppression (> 65) must drop peek immediately back to Middle.
[_t6Unit, 1, 60, time + 20, time + 30, time + 45, _t6Enemy] call bcombat_fnc_fsm_trigger;
[(_t6Unit getVariable ["bcombat_suppression_level", 0]) > 65, "heavy bullet trigger should push suppression above 65"] call BCT_assertTrue;
[_t6Unit getVariable ["bcombat_peek_stance", ""], "", "suppression > 65 should immediately clear bcombat_peek_stance"] call BCT_assertEqual;
[toUpper (unitPos _t6Unit), "MIDDLE", "dropping peek behind bag fence under heavy suppression must restore MIDDLE"] call BCT_assertEqual;

// Lower suppression back to 40 and wait for soldier to crouch and re-enter peek cleanly.
private _t6Wep = currentWeapon _t6Unit;
private _t6SavedAmmo = _t6Unit ammo _t6Wep;
_t6Unit setAmmo [_t6Wep, _t6SavedAmmo max 25];
_t6FireState set ["engageUntil", time + 25];
_t6Unit setVariable ["bcombat_suppression_level", 40];
private _rePeeked1 = [{ (_t6Unit getVariable ["bcombat_peek_stance", ""]) == "Up" }, 4, 0.05] call BCT_waitUntil;
[_rePeeked1, "lowering suppression to 40 should allow re-entering peek over bag fence"] call BCT_assertTrue;

// Empty magazine / reload drop: setting weapon ammo to 0 must drop peek back behind cover.
_t6Unit setAmmo [_t6Wep, 0];
private _droppedOnDry = [{
	(_t6Unit getVariable ["bcombat_peek_stance", ""]) == ""
		&& { (toUpper (unitPos _t6Unit)) == "MIDDLE" }
}, 2, 0.05] call BCT_waitUntil;
[_droppedOnDry, format ["empty magazine / reload should drop peek back to MIDDLE (peek=%1 unitPos=%2)", _t6Unit getVariable ["bcombat_peek_stance", ""], unitPos _t6Unit]] call BCT_assertTrue;

// Restore ammo, let any triggered reload animation finish, wait for peek re-entry, then obstruct sightline.
_t6Unit setAmmo [_t6Wep, _t6SavedAmmo max 25];
_t6FireState set ["engageUntil", time + 25];
[{ ((weaponState _t6Unit) param [6, 0]) == 0 }, 5, 0.05] call BCT_waitUntil;
private _rePeeked2 = [{ (_t6Unit getVariable ["bcombat_peek_stance", ""]) == "Up" }, 5, 0.05] call BCT_waitUntil;
[_rePeeked2, "reloaded rifleman should re-enter peek over bag fence"] call BCT_assertTrue;

private _t6BlockWall = createVehicle ["Land_CncWall4_F", [5500, 2030, 0], [], 0, "CAN_COLLIDE"];
_t6BlockWall setDir 0;
_cleanupObjs pushBack _t6BlockWall;

private _droppedOnLostView = [{
	(_t6Unit getVariable ["bcombat_peek_stance", ""]) == ""
		&& { (toUpper (unitPos _t6Unit)) == "MIDDLE" }
}, 3, 0.05] call BCT_waitUntil;
[_droppedOnLostView, format ["losing sight to target should drop peek back to MIDDLE (peek=%1 unitPos=%2)", _t6Unit getVariable ["bcombat_peek_stance", ""], unitPos _t6Unit]] call BCT_assertTrue;

deleteVehicle _t6BlockWall;
_t6Unit setAmmo [_t6Wep, _t6SavedAmmo max 25];
_t6FireState set ["engageUntil", time + 25];
private _rePeeked3 = [{ (_t6Unit getVariable ["bcombat_peek_stance", ""]) == "Up" }, 4, 0.05] call BCT_waitUntil;
[_rePeeked3, "regaining clear sightline should re-enter peek"] call BCT_assertTrue;

// Wound (event 11) below heavy-suppression threshold (<= 60) must clear peek AND hold it cleared during the 3s wound stance lock.
_t6Unit setAmmo [_t6Wep, _t6SavedAmmo max 25];
_t6FireState set ["engageUntil", time + 20];
_t6Unit setVariable ["bcombat_suppression_level", 20];
[_t6Unit, 11, 20, time + 20, time + 30, time + 45, _t6Enemy] call bcombat_fnc_fsm_trigger;
[(_t6Unit getVariable ["bcombat_suppression_level", 0]) <= 60, "sub-threshold wound test should keep suppression <= 60"] call BCT_assertTrue;
[_t6Unit getVariable ["bcombat_peek_stance", ""], "", "wound event 11 should immediately clear active peek"] call BCT_assertEqual;
[toUpper (unitPos _t6Unit), "MIDDLE", "wound event 11 should drop peeking unit back to MIDDLE"] call BCT_assertEqual;
sleep 0.8;
[_t6Unit getVariable ["bcombat_peek_stance", ""], "", "wound priority-50 stance lock must block immediate peek re-entry below suppression 60"] call BCT_assertEqual;
_t6Unit setVariable ["bcombat_suppression_stance_wait", time - 0.1];
private _rePeekedAfterWound = [{ (_t6Unit getVariable ["bcombat_peek_stance", ""]) == "Up" }, 3, 0.05] call BCT_waitUntil;
[_rePeekedAfterWound, "peek should be allowed again once wound stance lock expires"] call BCT_assertTrue;

// Post-fire release: clearing task_fire must drop peek back to MIDDLE while suppressed.
[_t6Unit] call bcombat_fnc_task_clear;
[_t6Unit getVariable ["bcombat_peek_stance", ""], "", "task_fire cleanup must clear bcombat_peek_stance"] call BCT_assertEqual;
[toUpper (unitPos _t6Unit), "MIDDLE", "post-fire release behind bag fence while suppressed must restore MIDDLE"] call BCT_assertEqual;

// Behind shorter 0.71m Land_CncBarrier_F: prone guard still selects Middle (and crouch clears 0.85m without needing to stand!).
deleteVehicle _t6Fence;
private _t6Cnc = createVehicle ["Land_CncBarrier_F", [5500, 2001.2, 0], [], 0, "CAN_COLLIDE"];
_t6Cnc setDir 0;
_cleanupObjs pushBack _t6Cnc;
[_t6Unit] call bcombat_fnc_suppression_end;
_t6Unit setUnitPos "UP";
[{ stance _t6Unit == "STAND" }, 4, 0.05] call BCT_waitUntil;
_t6Unit setUnitPos "AUTO";
[[_t6Unit, time + 10, time + 20, time + 30] call bcombat_fnc_stance_set, "Middle", "rifleman behind 0.71m Land_CncBarrier_F should also select Middle"] call BCT_assertEqual;
[[_t6Unit, aimPos _t6Enemy, 0.85, _t6Enemy, 2.5] call bcombat_fnc_muzzle_probe_clear, "0.85m crouch muzzle probe should clear 0.71m Land_CncBarrier_F"] call BCT_assertTrue;
deleteVehicle _t6Cnc;

// =========================================================================
// Stance-3: Prone roll safety (garrisoned / PATH-locked unit must NOT play roll anim)
// =========================================================================
bcombat_allow_prone_rolls = true;
bcombat_prone_roll_chance = 1;
[_t6Unit] call bcombat_fnc_suppression_end;
(group _t6Unit) setCombatMode "BLUE";
_t6Unit setUnitPos "DOWN";
private _wentProne = [{ stance _t6Unit == "PRONE" }, 4, 0.05] call BCT_waitUntil;
[_wentProne, "roll safety unit should settle into PRONE"] call BCT_assertTrue;

private _posBeforeRoll = getPosATL _t6Unit;
_t6Unit setVariable ["bcombat_suppression_stance_anim", -10];
[_t6Unit, 1, 30, time + 10, time + 20, time + 30, _t6Enemy] call bcombat_fnc_fsm_trigger;
sleep 0.3;
[(toLower (animationState _t6Unit)) find "evas" == -1, format ["PATH-locked unit must not trigger evasive prone roll (anim=%1)", animationState _t6Unit]] call BCT_assertTrue;
[_t6Unit distance2D _posBeforeRoll < 0.3, "PATH-locked prone unit must not translate on roll trigger"] call BCT_assertTrue;

[_t6Unit] call bcombat_fnc_suppression_end;

// =========================================================================
// Review Regressions:
//   - Solver-6: End-on elongated wall (far-end candidate behind wall long axis)
//   - Solver-7: Parallel walls 1.1m apart (solid GEOM standing-space clearance)
//   - Solver-8: Local object deduplication by identity (netId 0:0 / same hashValue)
//   - Building-2: Departed group member reservation invalidated during purge
// =========================================================================

// Solver-6: End-on elongated wall (threat aligned with wall's long axis).
private _endWall = createVehicle ["Land_Stone_8m_F", [5600, 2000, 0], [], 0, "CAN_COLLIDE"];
_endWall setDir 90;
_cleanupObjs pushBack _endWall;

private _uEnd = [west, [5608, 1995, 0]] call BCT_spawnUnit;
private _eEnd = [east, [5600, 2065, 0]] call BCT_spawnUnit;
{
	_x allowDamage false;
	removeAllWeapons _x;
	_x disableAI "ALL";
	_cleanupUnits pushBack _x;
	[_x, 8] call BCT_waitUnitInit;
} forEach [_uEnd, _eEnd];
_uEnd reveal [_eEnd, 4];

private _endCover = [_uEnd, _eEnd, [25, 0]] call bcombat_fnc_find_cover_pos;
[!isNil "_endCover", "end-on elongated wall should offer occluded cover behind its far end"] call BCT_assertTrue;
if (!isNil "_endCover") then {
	[_endCover select 1, _endWall, "end-on wall should be selected"] call BCT_assertEqual;
	[((_endCover select 0) select 1) < 1996, format ["end-on cover spot should lie behind far South end of wall (pos=%1)", _endCover select 0]] call BCT_assertTrue;
	private _endThreatASL = ([_uEnd, _eEnd] call bcombat_fnc_get_threat_anchor) select 1;
	[[_endThreatASL, (AGLToASL (_endCover select 0)) vectorAdd [0, 0, 0.60], _uEnd, _eEnd] call bcombat_fnc_is_hard_occluded, "end-on cover spot must be FIRE-occluded by the wall"] call BCT_assertTrue;
};

// Solver-7: Two parallel walls 1.1m apart must not place cover inside the second wall's solid geometry.
private _pWall1 = createVehicle ["Land_Stone_8m_F", [5650, 2000, 0], [], 0, "CAN_COLLIDE"];
private _pWall2 = createVehicle ["Land_Stone_8m_F", [5650, 1998.9, 0], [], 0, "CAN_COLLIDE"];
_pWall1 setDir 0;
_pWall2 setDir 0;
_cleanupObjs append [_pWall1, _pWall2];

private _uPar = [west, [5656, 1995, 0]] call BCT_spawnUnit;
private _ePar = [east, [5650, 2065, 0]] call BCT_spawnUnit;
{
	_x allowDamage false;
	removeAllWeapons _x;
	_x disableAI "ALL";
	_cleanupUnits pushBack _x;
	[_x, 8] call BCT_waitUnitInit;
} forEach [_uPar, _ePar];
_uPar reveal [_ePar, 4];

private _parCover = [_uPar, _ePar, [25, 0]] call bcombat_fnc_find_cover_pos;
[!isNil "_parCover", "parallel walls 1.1m apart should still yield a clear leeward cover spot"] call BCT_assertTrue;
if (!isNil "_parCover") then {
	private _parPos = _parCover select 0;
	[[AGLToASL _parPos, _uPar] call bcombat_fnc_cover_pos_clear, format ["chosen spot between/behind parallel walls must clear solid GEOM (pos=%1)", _parPos]] call BCT_assertTrue;
	[(_parPos select 1) < 1998.5, format ["solver must reject spot inside second wall and step behind Wall 2 (pos=%1)", _parPos]] call BCT_assertTrue;
};

// Solver-8: Distinct locally created objects (shared netId 0:0 / hashValue) must not collide during deduplication.
private _locWallFar = "Land_Stone_8m_F" createVehicleLocal [5700, 2016, 0];
private _locWallNear = "Land_Stone_8m_F" createVehicleLocal [5700, 1992, 0];
_locWallFar setDir 0;
_locWallNear setDir 0;
_cleanupObjs append [_locWallFar, _locWallNear];

private _uLoc = [west, [5700, 2000, 0]] call BCT_spawnUnit;
private _eLoc = [east, [5700, 2070, 0]] call BCT_spawnUnit;
{
	_x allowDamage false;
	removeAllWeapons _x;
	_x disableAI "ALL";
	_cleanupUnits pushBack _x;
	[_x, 8] call BCT_waitUnitInit;
} forEach [_uLoc, _eLoc];
_uLoc reveal [_eLoc, 4];

[hashValue _locWallFar, hashValue _locWallNear, "two createVehicleLocal walls should share identical hashValue in repro"] call BCT_assertEqual;
private _locCover = [_uLoc, _eLoc, [30, 0]] call bcombat_fnc_find_cover_pos;
[!isNil "_locCover", "local-object cover search should find cover"] call BCT_assertTrue;
if (!isNil "_locCover") then {
	[_locCover select 1, _locWallNear, "deduplication by object identity must evaluate both local walls and pick the better nearer away wall"] call BCT_assertEqual;
};

// Building-2: Reservation owned by a soldier who leaves the group must be invalidated on purge.
private _depGrpA = createGroup [west, true];
private _depGrpB = createGroup [west, true];
private _depUnit = _depGrpA createUnit ["B_Soldier_F", [5750, 2000, 0], [], 0, "NONE"];
_depUnit allowDamage false;
_depUnit disableAI "ALL";
_cleanupUnits append [_depUnit, _depGrpA, _depGrpB];
[_depUnit, 8] call BCT_waitUnitInit;

[_depUnit, [5755, 2000, 0], 30] call bcombat_fnc_cover_blacklist_add;
[count ([_depGrpA] call bcombat_fnc_cover_blacklist_purge), 1, "original group should hold active reservation while unit belongs to it"] call BCT_assertEqual;
[_depUnit] joinSilent _depGrpB;
[([_depGrpA] call bcombat_fnc_cover_blacklist_purge), [], "original group purge must invalidate reservation once owner joins another group"] call BCT_assertEqual;

// =========================================================================
// Solver-9: Player-led individual micro-cover (shared cover radius, CBA toggle, STOP/Move/1-1 respect, tether rejoin)
// =========================================================================
private _savedAllowPlayerCover = bcombat_allow_player_group_cover;
private _origIsPlayerLed = bcombat_fnc_is_player_led;

private _plGrp = createGroup [west, true];
private _plLdr = _plGrp createUnit ["B_Soldier_F", [5815, 2015, 0], [], 0, "NONE"];
private _plSub = _plGrp createUnit ["B_Soldier_F", [5820, 2010, 0], [], 0, "NONE"];
private _plEnemy = [east, [5820, 2075, 0]] call BCT_spawnUnit;
private _plWall = createVehicle ["Land_Stone_8m_F", [5820, 2004, 0], [], 0, "CAN_COLLIDE"];
_plWall setDir 0;
_cleanupObjs pushBack _plWall;
_cleanupUnits append [_plLdr, _plSub, _plEnemy, _plGrp];

{
	_x allowDamage false;
	_x allowFleeing 0;
	[_x, 8] call BCT_waitUnitInit;
} forEach [_plLdr, _plSub, _plEnemy];
removeAllWeapons _plLdr;
removeAllWeapons _plEnemy;
_plLdr disableAI "MOVE";
_plLdr disableAI "PATH";
_plLdr disableAI "AUTOCOMBAT";
_plSub disableAI "AUTOCOMBAT";
_plLdr setDir 0;
_plEnemy disableAI "ALL";
_plGrp setBehaviour "AWARE";
_plGrp setCombatMode "BLUE";
_plSub reveal [_plEnemy, 4];

BCT_fakePlayerLeader = _plLdr;
bcombat_fnc_is_player_led = {
	params [["_u", objNull, [objNull]]];
	!isNull _u && { leader _u == BCT_fakePlayerLeader }
};

private _plFormReady = [{ [_plSub] call bcombat_fnc_can_move_to_cover }, 4, 0.05] call BCT_waitUntil;
[_plFormReady, format ["freshly spawned player-led subordinate in formation should pass can_move_to_cover (cmd=%1 dest=%2 fl=%3)", currentCommand _plSub, expectedDestination _plSub, formLeader _plSub]] call BCT_assertTrue;

bcombat_cover_radius = [40, 25];
bcombat_allow_player_group_cover = true;
_plSub setVariable ["bcombat_suppression_level", 40];
_plSub setVariable ["bcombat_move_to_cover_checktime", -999];

// 1. CBA toggle false blocks player-led cover.
bcombat_allow_player_group_cover = false;
[[_plSub, _plEnemy, true, 65, 0] call bcombat_fnc_react_cover, "bcombat_allow_player_group_cover=false must block player-led micro-cover"] call BCT_assertFalse;
bcombat_allow_player_group_cover = true;

// 2. Shared cover radius: player-led subordinates use global bcombat_cover_radius (22m wall valid at 40m, excluded at 15m).
_plWall setPosATL [5820, 1988, 0];
bcombat_cover_radius = [15, 0];
_plSub setVariable ["bcombat_move_to_cover_checktime", -999];
[[_plSub, _plEnemy, true, 65, 0] call bcombat_fnc_react_cover, "player-led cover must respect global bcombat_cover_radius when narrowed"] call BCT_assertFalse;
bcombat_cover_radius = [40, 25];
_plSub setVariable ["bcombat_move_to_cover_checktime", -999];
[[_plSub, _plEnemy, true, 65, 0] call bcombat_fnc_react_cover, "player-led cover should share full global bcombat_cover_radius (40m) when enabled"] call BCT_assertTrue;
[_plSub] call bcombat_fnc_task_clear;
_plSub doFollow _plLdr;
[{ [_plSub] call bcombat_fnc_can_move_to_cover }, 4, 0.05] call BCT_waitUntil;

// 3. Explicit player STOP (1-6) blocks micro-cover.
_plWall setPosATL [5820, 2004, 0];
doStop _plSub;
[{ currentCommand _plSub == "STOP" }, 2, 0.05] call BCT_waitUntil;
_plSub setVariable ["bcombat_move_to_cover_checktime", -999];
[[_plSub, _plEnemy, true, 65, 0] call bcombat_fnc_react_cover, "player-issued STOP must block player-led micro-cover"] call BCT_assertFalse;

// 4. Explicit player Move there (in transit AND arrived out-of-formation) blocks micro-cover.
_plSub doMove [5832, 2010, 0];
private _plMoving = [{ currentCommand _plSub == "MOVE" && { !([_plSub] call bcombat_fnc_in_formation) } }, 3, 0.05] call BCT_waitUntil;
[_plMoving, "player doMove should place subordinate into explicit MOVE outside formation"] call BCT_assertTrue;
_plSub setVariable ["bcombat_move_to_cover_checktime", -999];
[[_plSub, _plEnemy, true, 65, 0] call bcombat_fnc_react_cover, "explicit player Move transit must not be hijacked by micro-cover"] call BCT_assertFalse;

_plSub setPosATL [5832, 2010, 0];
private _plMoveDone = [{ currentCommand _plSub != "MOVE" }, 4, 0.05] call BCT_waitUntil;
[_plMoveDone, "player doMove should complete at assigned post"] call BCT_assertTrue;
_plWall setPosATL [5832, 2004, 0];
_plSub setVariable ["bcombat_move_to_cover_checktime", -999];
[[_plSub, _plEnemy, true, 65, 0] call bcombat_fnc_react_cover, format ["subordinate holding an explicit player-assigned Move post must not be pulled back into formation (cmd=%1 dest=%2 fl=%3)", currentCommand _plSub, expectedDestination _plSub, formLeader _plSub]] call BCT_assertFalse;

// 5. Formation subordinate takes nearby micro-cover (<= 15m), arrives occluded, and honors tether rejoin.
// The soldier starts 2 m past the wall's east end, on the threat side, so the leeward slot is a short step
// round the end. Starting behind the middle of the wall, the walk round either end took 6-10.2 s against
// task_move_to_cover's 10 s outdoor travel deadline, so a slow run timed out a few metres short and rejoined
// formation instead of holding. The enemy moves 30 m west for this case: a slot near the end is inset only
// 0.55 m, and Arma stops a move about 0.5 m short, so a threat straight down the middle only grazes the
// arrival point, while one from the west keeps it well inside the wall's shadow.
_plWall setPosATL [5820, 2004, 0];
_plEnemy setPosATL [5790, 2075, 0];
_plSub reveal [_plEnemy, 4];
_plSub setPosATL [5826, 2005.5, 0];
[_plSub] call bcombat_fnc_suppression_end;
_plSub setUnitPos "UP";
[{ stance _plSub == "STAND" }, 3, 0.05] call BCT_waitUntil;
_plSub setUnitPos "AUTO";
_plSub setVariable ["bcombat_suppression_level", 40];
_plSub doFollow _plLdr;
private _plReformed1 = [{ [_plSub] call bcombat_fnc_can_move_to_cover }, 4, 0.05] call BCT_waitUntil;
[_plReformed1, format ["subordinate should return to player formation before live micro-cover test (cmd=%1 dest=%2 fl=%3 ready=%4)", currentCommand _plSub, expectedDestination _plSub, formLeader _plSub, unitReady _plSub]] call BCT_assertTrue;
_plSub setVariable ["bcombat_move_to_cover_checktime", -999];
private _plCoverT0 = time;
private _plReacted = [_plSub, _plEnemy, true, 65, 0] call bcombat_fnc_react_cover;
[_plReacted, format ["suppressed formation subordinate in player-led group should take nearby micro-cover (can=%1 hidden=%2 stance=%3 lvl=%4 dest=%5)", [_plSub] call bcombat_fnc_can_move_to_cover, isHidden _plSub, stance _plSub, _plSub getVariable ["bcombat_suppression_level", 0], expectedDestination _plSub]] call BCT_assertTrue;

private _plArrived = [{
	!([_plSub] call bcombat_fnc_has_task)
		&& { [_plSub, "move"] call bcombat_fnc_owner_holds }
		&& { currentCommand _plSub == "STOP" }
}, 12, 0.05] call BCT_waitUntil;
diag_log format ["[BCOMBAT_TEST] INFO test_phase2_cover_stance: player-led micro-cover arrived=%1 after %2 s at %3", _plArrived, (time - _plCoverT0) toFixed 2, getPosATL _plSub];
[_plArrived, format ["player-led subordinate should arrive and hold behind nearby wall (pos=%1 cmd=%2 handoff=%3)", getPosATL _plSub, currentCommand _plSub, _plSub getVariable ["bcombat_owner", "NIL"]]] call BCT_assertTrue;
if (_plArrived) then {
	private _plThreatASL = ([_plSub, _plEnemy] call bcombat_fnc_get_threat_anchor) select 1;
	[([_plSub, _plThreatASL, _plEnemy] call bcombat_fnc_unit_in_cover) select 0, "player-led subordinate should be hard-occluded behind leeward wall face on arrival"] call BCT_assertTrue;
	[([_plSub] call bcombat_fnc_cover_hold) select 0, _plLdr, "player-led cover handoff should anchor to player leader"] call BCT_assertEqual;
};

// 5a. Player pressing 1-1 Return to Formation during cover hold clears handoff cleanly via task_rejoin.
_plSub doFollow _plLdr;
[{ currentCommand _plSub != "STOP" }, 2, 0.05] call BCT_waitUntil;
[_plSub] call bcombat_fnc_task_rejoin;
[!([_plSub, "move"] call bcombat_fnc_owner_holds), "1-1 Return to Formation during cover hold should release the cover hold"] call BCT_assertTrue;

// 5b. Player walking beyond cohesion tether (> 80 m) releases cover hold via task_rejoin.
doStop _plSub;
[{ currentCommand _plSub == "STOP" }, 2, 0.05] call BCT_waitUntil;
_plSub setVariable ["bcombat_suppression_level", 40];
[_plSub, _plLdr, getPosATL _plSub, [], time + 6, time + 12] call BCT_fakeCoverHold;
isNil {
	private _here = getPosATL _plSub;
	_plLdr setPosATL (_here vectorAdd [40, 0, 0]);
	[_plSub] call bcombat_fnc_task_rejoin;
	[[_plSub, "move"] call bcombat_fnc_owner_holds, "a player 40 m away must not end a suppressed hold by distance alone"] call BCT_assertTrue;
	_plLdr setPosATL (_here vectorAdd [85, 0, 0]);
	[_plSub] call bcombat_fnc_task_rejoin;
};
private _plTetherReleased = [{ currentCommand _plSub != "STOP" && { !([_plSub, "move"] call bcombat_fnc_owner_holds) } }, 3, 0.05] call BCT_waitUntil;
[_plTetherReleased, "player moving past cohesion tether must release subordinate cover hold"] call BCT_assertTrue;

// 6. Player pressing 1-1 Return to Formation mid-cover-sprint immediately cancels task_move_to_cover without STOP.
_plEnemy setPosATL [5820, 2075, 0];
_plSub reveal [_plEnemy, 4];
_plLdr setPosATL [5815, 2015, 0];
_plSub setPosATL [5820, 2010, 0];
_plWall setPosATL [5820, 1998, 0];
[_plSub] call bcombat_fnc_suppression_end;
_plSub setUnitPos "UP";
[{ stance _plSub == "STAND" }, 3, 0.05] call BCT_waitUntil;
_plSub setUnitPos "AUTO";
_plSub setVariable ["bcombat_suppression_level", 40];
_plSub doFollow _plLdr;
[{ [_plSub] call bcombat_fnc_can_move_to_cover }, 4, 0.05] call BCT_waitUntil;
_plSub setVariable ["bcombat_move_to_cover_checktime", -999];
[[_plSub, _plEnemy, true, 65, 0] call bcombat_fnc_react_cover, format ["subordinate should start micro-cover sprint before 1-1 cancel (can=%1 hidden=%2 stance=%3 dest=%4)", [_plSub] call bcombat_fnc_can_move_to_cover, isHidden _plSub, stance _plSub, expectedDestination _plSub]] call BCT_assertTrue;
private _plSprintStarted = [{ currentCommand _plSub == "MOVE" && { getForcedSpeed _plSub == 20 } }, 4, 0.05] call BCT_waitUntil;
[_plSprintStarted, "micro-cover sprint should enter MOVE before 1-1 Return to Formation"] call BCT_assertTrue;
sleep 0.2;
_plSub doFollow _plLdr;
private _plCancelDone = [{ !([_plSub] call bcombat_fnc_has_task) }, 2, 0.05] call BCT_waitUntil;
[_plCancelDone, "1-1 Return to Formation mid-cover-sprint must cancel task_move_to_cover promptly"] call BCT_assertTrue;
[currentCommand _plSub != "STOP", format ["1-1 cancel mid-sprint must not leave unit in STOP (cmd=%1)", currentCommand _plSub]] call BCT_assertTrue;
[!([_plSub, "move"] call bcombat_fnc_owner_holds), "1-1 cancel mid-sprint must release the cover hold"] call BCT_assertTrue;
[_plSub checkAIFeature "AUTOTARGET", "1-1 cancel mid-sprint must restore AUTOTARGET"] call BCT_assertTrue;
[getForcedSpeed _plSub, -1, "1-1 cancel mid-sprint must restore forceSpeed"] call BCT_assertEqual;

// 7. Player-led subordinate engaging under COMBAT + RED (commandTarget/doTarget) remains cover-eligible.
_plSub enableAI "AUTOCOMBAT";
_plGrp setBehaviour "COMBAT";
_plGrp setCombatMode "RED";
_plSub setUnitCombatMode "RED";
_plGrp enableAttack true;
_plSub commandTarget _plEnemy;
_plSub doTarget _plEnemy;
sleep 0.2;
[[_plSub] call bcombat_fnc_can_move_to_cover, format ["player-led subordinate engaging in COMBAT RED should remain eligible for cover (cmd=%1 dest=%2)", currentCommand _plSub, expectedDestination _plSub]] call BCT_assertTrue;
[_plSub] call bcombat_fnc_task_clear;
_plGrp setCombatMode "BLUE";

bcombat_fnc_is_player_led = _origIsPlayerLed;
BCT_fakePlayerLeader = nil;
bcombat_allow_player_group_cover = _savedAllowPlayerCover;

// Restore globals & clean up all fixtures.
bcombat_danger_max_distance = _savedDangerMax;
bcombat_degradation_distance = _savedDegrade;
bcombat_cover_radius = _savedCoverRadius;
bcombat_allow_prone_rolls = _savedFancy;
bcombat_prone_roll_chance = _savedFancyFreq;
bcombat_allow_smoke_grenades = _savedAllowSmoke;
bcombat_player_positions_until = -1;

{ if (!isNull _x) then { deleteVehicle _x; }; } forEach _cleanupObjs;
[_cleanupUnits] call BCT_cleanup;
