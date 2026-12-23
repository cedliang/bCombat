// The direction of incoming fire as a threat anchor for a shooter the soldier cannot place
// (bcombat_fnc_fire_bearing_record / bcombat_fnc_get_fire_bearing in lib/geometry.sqf, used by evasive_cover).
// Shooters are hidden and silenced. Each live case asserts that the shooter stays unplaced.
// Rounds are spawned with setShotParents and fly through the engine, so the
// Suppressed EH delivers them with their projectile.

// Set through CBA, as test_mp_hearing does, rather than by plain assignment.
private _origDegrade = ["bcombat_degradation_distance", "server"] call CBA_settings_fnc_get;
private _origDegradePriority = ["bcombat_degradation_distance", "server"] call CBA_settings_fnc_priority;
["bcombat_degradation_distance", -1, 2, "server"] call CBA_settings_fnc_set;
bcombat_player_positions_until = -1;
private _savedRadius = bcombat_cover_radius;
private _savedSmoke = bcombat_allow_smoke_grenades;
bcombat_cover_radius = [40, 25];
// No smoke throw may replace the cover reaction under test.
bcombat_allow_smoke_grenades = false;

private _cleanup = [];

// A shooter nobody can perceive: hidden from sight and silenced.
private _hiddenShooter = {
	params ["_pos", ["_side", east]];
	private _e = [_side, _pos] call BCT_spawnUnit;
	_e allowDamage false;
	_e disableAI "ALL";
	_e hideObjectGlobal true;
	_e addPrimaryWeaponItem "muzzle_snds_H";
	_cleanup pushBack _e;
	_e
};
// A soldier that keeps its rifle but holds fire, so return fire cannot change the picture.
private _subject = {
	params ["_pos", ["_frozen", false]];
	private _u = [west, _pos] call BCT_spawnUnit;
	_u allowDamage false;
	_u allowFleeing 0;
	_u disableAI "AUTOCOMBAT";
	if (_frozen) then { _u disableAI "MOVE"; _u disableAI "PATH"; };
	(group _u) setBehaviour "COMBAT";
	(group _u) setCombatMode "BLUE";
	_cleanup pushBack _u;
	_u
};
// Equal pass and draws. Evaluate the actual record twice without advancing
// simulation time. Later movement must never move a recorded bearing.
private _pairUnit = [[7350,7950,0],true] call _subject;
private _pairEnemy = [[7350,8010,0]] call _hiddenShooter;
[_pairUnit] call BCT_waitUnitInit;
isNil {
	private _pass = createVehicle ["B_65x39_Caseless",[0,0,1000],[],0,"CAN_COLLIDE"];
	_pass setPosASL ((getPosASL _pairUnit) vectorAdd [1,0,1.5]);
	_pass setVelocity [0,-800,0];
	_pairUnit setVariable ["bcombat_fire_bearing_draws",[[_pairEnemy,0.5,0.8]]];
	[_pairUnit,_pairEnemy,_pass,60] call bcombat_fnc_fire_bearing_record;
	private _nearFix = [_pairUnit,_pairEnemy] call bcombat_fnc_get_fire_bearing;
	[_nearFix select 0,"equal pass records a direction"] call BCT_assertTrue;
	_pairEnemy setPosATL [7350,8070,0];
	[[_pairUnit,_pairEnemy] call bcombat_fnc_get_fire_bearing,_nearFix,"movement after the pass cannot steer protection"] call BCT_assertEqual;
	[_pairUnit,_pairEnemy,_pass,120] call bcombat_fnc_fire_bearing_record;
	diag_log text format ["bearing equal pass near=%1 far=%2",_nearFix,[_pairUnit,_pairEnemy] call bcombat_fnc_get_fire_bearing];
	deleteVehicle _pass;
};
// A round from _shooter's eyes passing _side metres east of _unit's chest.
private _fireRound = {
	params ["_shooter", "_unit", ["_side", 1.5]];
	private _from = eyePos _shooter;
	private _to = (getPosASL _unit) vectorAdd [_side, 0, 1.3];
	private _dir = vectorNormalized (_to vectorDiff _from);
	private _b = createVehicle ["B_65x39_Caseless", [0, 0, 1000], [], 0, "CAN_COLLIDE"];
	_b setPosASL _from;
	_b setShotParents [_shooter, _shooter];
	_b setVectorDirAndUp [_dir, [0, 0, 1]];
	_b setVelocity (_dir vectorMultiply 800);
};
// Signed difference of two azimuths, in degrees.
private _azDiff = {
	params ["_a", "_b"];
	private _d = _a - _b;
	if (_d > 180) then { _d = _d - 360 };
	if (_d < -180) then { _d = _d + 360 };
	_d
};
// A bearing record as fire_bearing_record leaves it, for a round passing _unit from _from (ASL), with the range
// perceived exactly (clamped as the record clamps it).
private _craftBearing = {
	params ["_unit", "_from", "_shooter", ["_offset", 0], ["_spread", 4]];
	private _pass = (getPosASL _unit) vectorAdd [0, 0, 1.3];
	bcombat_fire_bearing_range params ["_rangeMin", "_rangeMax"];
	private _range = (_pass distance _from) max _rangeMin min _rangeMax;
	_unit setVariable ["bcombat_fire_bearing", [time, _pass, vectorNormalized (_from vectorDiff _pass), _shooter, _offset, _spread, _range]];
};
// The threat point of the cover move evasive_cover queued, [] for none or no anchor, "none" without a move.
private _queuedThreat = {
	params ["_unit"];
	private _task = _unit getVariable ["bcombat_task", []];
	if ((_task param [1, ""]) != "bcombat_fnc_task_move_to_cover") exitWith { "none" };
	private _meta = ((_task param [3, []]) param [0, []]) param [3, createHashMap];
	if !(_meta isEqualType createHashMap) exitWith { [] };
	_meta getOrDefault ["threatASL", []]
};
// One incoming-fire reaction, as a bullet window runs it, for a round that passed _proximity metres away.
private _react = {
	params ["_unit", "_shooter", ["_proximity", -1]];
	_unit setVariable ["bcombat_move_to_cover_checktime", -10];
	_unit setVariable ["bcombat_evasive_cover", nil];
	[_unit, _shooter, true, false, [], "", _proximity] call bcombat_fnc_evasive_cover
};

// ------------------------------------------------------------------------------------------------
// F1. A round through the engine records a bearing within the soldier's spread of the true direction.
// ------------------------------------------------------------------------------------------------
private _b1 = [5200, 3200, 0];
private _s1 = [_b1, true] call _subject;
private _e1 = [_b1 vectorAdd [60, 103.92, 0]] call _hiddenShooter; // 120 m at azimuth 30
private _e1b = [_b1 vectorAdd [-103.92, 60, 0]] call _hiddenShooter; // 120 m at azimuth 300
{ [[_x, 8] call BCT_waitUnitInit, "F1: fixture units should initialize"] call BCT_assertTrue; } forEach [_s1, _e1, _e1b];
_s1 setVariable ["bcombat_skill", 0.5];

// Every pass the engine reports, through F3: it separates a round never delivered from one bCombat did not record.
_s1 setVariable ["bct_f1_passes", []];
private _f1Eh = _s1 addEventHandler ["Suppressed", {
	params ["_unit", "_distance", "_shooter"];
	(_unit getVariable "bct_f1_passes") pushBack [time toFixed 2, _distance toFixed 2, _shooter];
}];
private _f1Fired = time;
[_e1, _s1] call _fireRound;
private _recorded = [{ (_s1 getVariable ["bcombat_fire_bearing", []]) isNotEqualTo [] }, 3, 0.05] call BCT_waitUntil;
[_recorded, format ["F1: a round from an unseen shooter should record a fire bearing (fired at %1, engine passes %2, ai=%3 detail=%4 init=%5 fps=%6)",
	_f1Fired toFixed 2, _s1 getVariable "bct_f1_passes", [_s1] call bcombat_fnc_is_ai_unit, [_s1] call bcombat_fnc_is_in_detail_range,
	_s1 getVariable ["bcombat_init_done", false], diag_fps toFixed 0]] call BCT_assertTrue;
// Every F1 and F2 check below reads this first record. Without it they could only add script errors.
if (_recorded) then {
	[([_s1, _e1] call bcombat_fnc_get_threat_anchor) select 0, "F1: fixture: the soldier should not be able to place the shooter"] call BCT_assertFalse;
	private _rec1 = _s1 getVariable ["bcombat_fire_bearing", []];
	[(_rec1 param [3, objNull]) isEqualTo _e1, "F1: the record should name the shooter whose round passed"] call BCT_assertTrue;
	// Spread for skill 0.5 at 120 m: (2 + 10 * 0.5) * (0.5 + 120 / 300) = 6.3 deg.
	[_rec1 param [5, -1], 6.3, 0.05, "F1: the spread should follow skill and distance"] call BCT_assertNear;
	([_s1, _e1] call bcombat_fnc_get_fire_bearing) params ["_has1", "_point1", "_err1"];
	[_has1, "F1: the fresh bearing should give an anchor for its shooter"] call BCT_assertTrue;
	// The perceived range: the distance from where the round passed, times a factor between
	// 1 - bcombat_fire_bearing_range_noise and 1, so never past the shooter.
	private _range1 = _rec1 param [6, -1];
	private _passDist1 = (_rec1 select 1) vectorDistance (aimPos _e1);
	[_range1 >= _passDist1 * (1 - bcombat_fire_bearing_range_noise) - 0.01 && { _range1 <= _passDist1 + 0.01 }, format ["F1: the perceived range should fall short of the shooter by at most its noise (%1 m of %2 m)", _range1, _passDist1]] call BCT_assertTrue;
	[_err1, _range1 * (tan 6.3), 0.2, "F1: the error should be the spread at the perceived range"] call BCT_assertNear;
	[(_rec1 select 1) distance _point1, _range1, 1, "F1: the point should lie at the perceived range along the bearing"] call BCT_assertNear;
	private _dev1 = [_s1 getDir _point1, _s1 getDir _e1] call _azDiff;
	[abs _dev1 <= 6.3 + 1.5, format ["F1: the bearing should point at the shooter within the spread (off by %1 deg)", _dev1]] call BCT_assertTrue;
	[([_s1, objNull] call bcombat_fnc_get_fire_bearing) select 0, "F1: any fire should answer for a null enemy"] call BCT_assertTrue;
	[([_s1, _e1b] call bcombat_fnc_get_fire_bearing) select 0, "F1: the bearing should not answer for another shooter"] call BCT_assertFalse;

	// F2. Decide once: the next round from the same shooter keeps the soldier's errors; another shooter's round
	// replaces the record; the first shooter's next round brings its own errors back; an old bearing is gone.
	private _t1 = _rec1 select 0;
	[_e1, _s1, -1.5] call _fireRound;
	[[{ ((_s1 getVariable ["bcombat_fire_bearing", []]) param [0, -1]) > _t1 }, 3, 0.05] call BCT_waitUntil, "F2: a second round should refresh the record"] call BCT_assertTrue;
	private _rec2 = _s1 getVariable ["bcombat_fire_bearing", []];
	[_rec2 param [4, 9], _rec1 select 4, 0.0001, "F2: the same shooter should keep the soldier's offset"] call BCT_assertNear;
	private _point2 = ([_s1, _e1] call bcombat_fnc_get_fire_bearing) select 1;
	private _drift = [_s1 getDir _point2, _s1 getDir _point1] call _azDiff;
	[abs _drift < 2, format ["F2: the bearing should not jitter between rounds (moved %1 deg)", _drift]] call BCT_assertTrue;

	[_e1b, _s1] call _fireRound;
	private _replaced = [{ ((_s1 getVariable ["bcombat_fire_bearing", []]) param [3, objNull]) isEqualTo _e1b }, 3, 0.05] call BCT_waitUntil;
	[_replaced, format ["F2: another shooter's round should replace the record (engine passes %1, record %2)",
		_s1 getVariable "bct_f1_passes", ((_s1 getVariable ["bcombat_fire_bearing", []]) select [0, 1]) + ((_s1 getVariable ["bcombat_fire_bearing", []]) select [3, 1])]] call BCT_assertTrue;
	[([_s1, _e1] call bcombat_fnc_get_fire_bearing) select 0, "F2: the first shooter's bearing should be gone"] call BCT_assertFalse;
	// Without the new record there is no bearing to measure.
	if (_replaced) then {
		private _dev1b = [_s1 getDir (([_s1, _e1b] call bcombat_fnc_get_fire_bearing) select 1), _s1 getDir _e1b] call _azDiff;
		[abs _dev1b <= 6.3 + 1.5, format ["F2: the new bearing should point at the new shooter (off by %1 deg)", _dev1b]] call BCT_assertTrue;
	};
	[_e1, _s1] call _fireRound;
	[[{ ((_s1 getVariable ["bcombat_fire_bearing", []]) param [3, objNull]) isEqualTo _e1 }, 3, 0.05] call BCT_waitUntil, "F2: the first shooter's next round should replace the record again"] call BCT_assertTrue;
	private _rec2b = _s1 getVariable ["bcombat_fire_bearing", []];
	[_rec2b param [4, 9], _rec1 select 4, 0.0001, "F2: fire that alternates between shooters should keep each one's offset"] call BCT_assertNear;
	// The range runs from where each round passed, so compare the factors.
	[((_rec2b param [6, -1]) / (((_rec2b select 1) vectorDistance (aimPos _e1)) max 1)) / ((_range1 / _passDist1) max 0.01), 1, 0.01, "F2: fire that alternates between shooters should keep each one's perceived range"] call BCT_assertNear;
	(_s1 getVariable "bcombat_fire_bearing") set [0, time - bcombat_fire_bearing_lifetime - 0.5];
	[([_s1, objNull] call bcombat_fnc_get_fire_bearing) select 0, "F2: a bearing older than its lifetime should be gone"] call BCT_assertFalse;
};

// F3. Only an enemy's measured round records: a friendly round, a Cause 9 (no projectile) and a null projectile do not.
// The engine does not hand a friendly round to the Suppressed EH at all (logged below), so bullet_incoming's guard is
// also tested on direct calls with a live round, next to an enemy call with the same round as the control.
// bcombat_suppression_time is set to now for these calls, so they open no bullet window on the soldier.
private _f1 = [_b1 vectorAdd [0, -120, 0], west] call _hiddenShooter;
[[_f1, 8] call BCT_waitUnitInit, "F3: friendly fixture should initialize"] call BCT_assertTrue;
_s1 setVariable ["bcombat_fire_bearing", nil];
_s1 setVariable ["bct_f3_suppressed", 0];
private _f3Eh = _s1 addEventHandler ["Suppressed", {
	params ["_unit"];
	_unit setVariable ["bct_f3_suppressed", (_unit getVariable ["bct_f3_suppressed", 0]) + 1];
}];
[_f1, _s1] call _fireRound;
sleep 1;
_s1 removeEventHandler ["Suppressed", _f3Eh];
_s1 removeEventHandler ["Suppressed", _f1Eh];
diag_log format ["[BCOMBAT_TEST] INFO test_fire_bearing F3 friendly round Suppressed events=%1", _s1 getVariable ["bct_f3_suppressed", 0]];
[(_s1 getVariable ["bcombat_fire_bearing", []]) isEqualTo [], format ["F3: a friendly round should record nothing (record %1, engine passes %2)",
	((_s1 getVariable ["bcombat_fire_bearing", []]) select [0, 1]) + ((_s1 getVariable ["bcombat_fire_bearing", []]) select [3, 1]), _s1 getVariable "bct_f1_passes"]] call BCT_assertTrue;
private _f3Friendly = [];
private _f3Cause9 = [];
private _f3Null = [];
private _f3Enemy = [];
isNil {
	private _round = createVehicle ["B_65x39_Caseless", [0, 0, 1000], [], 0, "CAN_COLLIDE"];
	_round setPosASL (eyePos _f1);
	_round setVelocity ((vectorNormalized ((eyePos _s1) vectorDiff (eyePos _f1))) vectorMultiply 800);
	_s1 setVariable ["bcombat_suppression_time", time];
	// Each call starts from no record, so a check reads only what its own call wrote.
	_s1 setVariable ["bcombat_fire_bearing", nil];
	[_s1, _f1, getPosATL _f1, 1.5, _round] call bcombat_fnc_bullet_incoming;
	_f3Friendly = _s1 getVariable ["bcombat_fire_bearing", []];
	_s1 setVariable ["bcombat_fire_bearing", nil];
	[_s1, _e1, getPosATL _e1, 1.5] call bcombat_fnc_bullet_incoming;
	_f3Cause9 = _s1 getVariable ["bcombat_fire_bearing", []];
	_s1 setVariable ["bcombat_fire_bearing", nil];
	[_s1, _e1, objNull, 120] call bcombat_fnc_fire_bearing_record;
	_f3Null = _s1 getVariable ["bcombat_fire_bearing", []];
	[_s1, _e1, getPosATL _e1, 1.5, _round] call bcombat_fnc_bullet_incoming;
	_f3Enemy = _s1 getVariable ["bcombat_fire_bearing", []];
	deleteVehicle _round;
	_s1 setVariable ["bcombat_fire_bearing", nil];
};
[_f3Friendly isEqualTo [], "F3: a friendly shooter's live round should record nothing"] call BCT_assertTrue;
[_f3Cause9 isEqualTo [], "F3: a pass without a projectile should record nothing"] call BCT_assertTrue;
[_f3Null isEqualTo [], "F3: a null projectile should record nothing"] call BCT_assertTrue;
[(_f3Enemy param [3, objNull]) isEqualTo _e1, "F3: control: an enemy's live round should record"] call BCT_assertTrue;

// ------------------------------------------------------------------------------------------------
// F4. Which anchor evasive_cover takes. Each case: a soldier just past the east end of an 8 m wall, in line with
// it, so it is exposed from north and south alike, and a hidden shooter 100 m north.
// ------------------------------------------------------------------------------------------------
private _wallCase = {
	params ["_base", ["_shooterOff", [0, 100, 0]]];
	private _wall = createVehicle ["Land_Stone_8m_F", _base, [], 0, "CAN_COLLIDE"];
	_wall setDir 0;
	_cleanup pushBack _wall;
	private _u = [_base vectorAdd [5.5, 0, 0]] call _subject;
	private _e = [_base vectorAdd _shooterOff] call _hiddenShooter;
	{ [[_x, 8] call BCT_waitUnitInit, format ["F4: fixture at %1 should initialize", _base]] call BCT_assertTrue; } forEach [_u, _e];
	_u setVariable ["bcombat_skill", 0.5];
	[_u, _e, _wall]
};

// F4a. No knowledge: the bearing is the anchor, and the cover move is solved against its point.
([[5500, 3200, 0]] call _wallCase) params ["_u4a", "_e4a"];
private _q4a = [];
private _p4a = [];
isNil {
	[_u4a, eyePos _e4a, _e4a] call _craftBearing;
	_p4a = ([_u4a, _e4a] call bcombat_fnc_get_fire_bearing) select 1;
	[_u4a, _e4a] call _react;
	_q4a = [_u4a] call _queuedThreat;
};
[_q4a isEqualType [] && { _q4a isNotEqualTo [] } && { (_q4a distance _p4a) < 0.5 }, format ["F4a: with no knowledge the move should be solved against the bearing (threat=%1 bearing=%2)", _q4a, _p4a]] call BCT_assertTrue;

// F4b. A precise knowledge anchor wins over a bearing that points elsewhere.
([[5560, 3200, 0], [0, 30, 0]] call _wallCase) params ["_u4b", "_e4b"];
_u4b reveal [_e4b, 4];
[[{ (([_u4b, _e4b] call bcombat_fnc_get_threat_anchor) param [2, 1000]) < 1 }, 3, 0.05] call BCT_waitUntil, "F4b: fixture: the revealed shooter should be placed precisely"] call BCT_assertTrue;
private _q4b = [];
private _k4b = [];
isNil {
	[_u4b, (getPosASL _u4b) vectorAdd [0, -100, 1.5], _e4b] call _craftBearing;
	_k4b = ([_u4b, _e4b] call bcombat_fnc_get_threat_anchor) select 1;
	[_u4b, _e4b] call _react;
	_q4b = [_u4b] call _queuedThreat;
};
[_q4b isEqualType [] && { _q4b isNotEqualTo [] } && { (_q4b distance _k4b) < 1 }, format ["F4b: a precise knowledge anchor should win (threat=%1 knowledge=%2)", _q4b, _k4b]] call BCT_assertTrue;

// F4c. Knowledge too coarse for evasion (5 m at 15 m, over the 3 m gate) falls back to the bearing.
([[5620, 3200, 0], [0, 15, 0]] call _wallCase) params ["_u4c", "_e4c"];
_u4c reveal [_e4c, 1];
private _coarse = [{
	([_u4c, _e4c] call bcombat_fnc_get_threat_anchor) params ["_has", "_pos", "_err"];
	_has && { _err > 2 max (0.2 * ((getPosASL _u4c) distance2D _pos)) }
}, 3, 0.05] call BCT_waitUntil;
[_coarse, format ["F4c: fixture: the shooter should be placed, but coarsely (%1)", [_u4c, _e4c] call bcombat_fnc_get_threat_anchor]] call BCT_assertTrue;
private _q4c = [];
private _p4c = [];
isNil {
	[_u4c, eyePos _e4c, _e4c, 0, 2] call _craftBearing;
	_p4c = ([_u4c, _e4c] call bcombat_fnc_get_fire_bearing) select 1;
	[_u4c, _e4c] call _react;
	_q4c = [_u4c] call _queuedThreat;
};
[_q4c isEqualType [] && { _q4c isNotEqualTo [] } && { (_q4c distance _p4c) < 0.5 }, format ["F4c: a coarse knowledge anchor should give way to the bearing (threat=%1 bearing=%2)", _q4c, _p4c]] call BCT_assertTrue;

// F4d. Too coarse a bearing (15 deg: 27 m at 100 m, over the 20 m gate) is no anchor.
([[5680, 3200, 0]] call _wallCase) params ["_u4d", "_e4d"];
private _q4d = [];
isNil {
	[_u4d, eyePos _e4d, _e4d, 0, 15] call _craftBearing;
	[_u4d, _e4d] call _react;
	_q4d = [_u4d] call _queuedThreat;
};
[_q4d isEqualTo "none" || { _q4d isEqualTo [] }, format ["F4d: a bearing beyond the precision gate should not be used (threat=%1)", _q4d]] call BCT_assertTrue;

// F4e. An explicit request (react_cover) does not use the bearing: incoming fire is the cue.
([[5740, 3200, 0]] call _wallCase) params ["_u4e", "_e4e"];
private _q4e = [];
isNil {
	[_u4e, eyePos _e4e, _e4e] call _craftBearing;
	_u4e setVariable ["bcombat_move_to_cover_checktime", -10];
	[_u4e, _e4e] call bcombat_fnc_react_cover;
	_q4e = [_u4e] call _queuedThreat;
};
[_q4e isEqualTo "none" || { _q4e isEqualTo [] }, format ["F4e: an explicit request should not use the bearing (threat=%1)", _q4e]] call BCT_assertTrue;

// F4f. Already behind the wall from the bearing's side: the soldier stays, and the cover it stays in remembers
// the bearing point (suppression recovery and the prone guard read it).
private _wall4f = createVehicle ["Land_Stone_8m_F", [5800, 3200, 0], [], 0, "CAN_COLLIDE"];
_wall4f setDir 0;
_cleanup pushBack _wall4f;
private _u4f = [[5800, 3198.8, 0]] call _subject;
private _e4f = [[5800, 3300, 0]] call _hiddenShooter;
{ [[_x, 8] call BCT_waitUnitInit, "F4f: fixture should initialize"] call BCT_assertTrue; } forEach [_u4f, _e4f];
private _r4f = "";
private _p4f = [];
isNil {
	[_u4f, eyePos _e4f, _e4f] call _craftBearing;
	_p4f = ([_u4f, _e4f] call bcombat_fnc_get_fire_bearing) select 1;
	_r4f = [_u4f, _e4f] call _react;
};
[_r4f, "stay", "F4f: a soldier sheltered from the bearing should stay"] call BCT_assertEqual;
private _meta4f = _u4f getVariable ["bcombat_cover_meta", []];
[((_meta4f param [4, []]) isNotEqualTo []) && { ((_meta4f select 4) distance _p4f) < 0.5 }, "F4f: the cover stayed in should remember the bearing point"] call BCT_assertTrue;

// F4g. Hit by a shooter it cannot place, after a round from it went past: the Hit reaction moves the soldier
// against the bearing. Without one, that reaction requires an anchor and so would not move it at all.
([[5860, 3200, 0]] call _wallCase) params ["_u4g", "_e4g"];
private _q4g = [];
private _p4g = [];
isNil {
	[_u4g, eyePos _e4g, _e4g] call _craftBearing;
	_p4g = ([_u4g, _e4g] call bcombat_fnc_get_fire_bearing) select 1;
	_u4g setVariable ["bcombat_move_to_cover_checktime", -10];
	[_u4g, _e4g, 0.2, _e4g] call bcombat_fnc_eh_hit;
	_q4g = [_u4g] call _queuedThreat;
};
[_q4g isEqualType [] && { _q4g isNotEqualTo [] } && { (_q4g distance _p4g) < 0.5 }, format ["F4g: a hit should move the soldier against the bearing (threat=%1 bearing=%2)", _q4g, _p4g]] call BCT_assertTrue;

// F4h. Close quarters. Inside a house, with the shooter 3 m or more off in the same room, the point stops at the
// shooter, so the wall behind the shooter is no cover against it (close_cover_probe counts a house's walls anywhere
// on the ray for a soldier inside it). The soldier does not "stay" in the open room.
private _house4h = createVehicle ["Land_Cargo_House_V1_F", [5920, 3260, 0], [], 0, "CAN_COLLIDE"];
_house4h setDir 0;
_cleanup pushBack _house4h;
[{ (_house4h buildingPos -1) isNotEqualTo [] }, 3, 0.1] call BCT_waitUntil;
// The house has one building position. The shooter's spot is the farthest of a few offsets from it (model
// coordinates) with floor under it and an open line to the soldier at standing height.
private _uAGL4h = (_house4h buildingPos -1) param [0, []];
private _eAGL4h = [];
if (_uAGL4h isNotEqualTo []) then {
	private _uModel = _house4h worldToModel _uAGL4h;
	private _uEye = (AGLToASL _uAGL4h) vectorAdd [0, 0, 1.45];
	private _best = 0;
	{
		private _cAGL = _house4h modelToWorld (_uModel vectorAdd [_x select 0, _x select 1, 0]);
		private _cASL = AGLToASL _cAGL;
		private _gap = _uAGL4h distance2D _cAGL;
		if (
			_gap > _best
			&& { (lineIntersectsSurfaces [_uEye, _cASL vectorAdd [0, 0, 1.45], objNull, objNull, true, 1, "FIRE", "NONE"]) isEqualTo [] }
			&& { ((lineIntersectsSurfaces [_cASL vectorAdd [0, 0, 0.5], _cASL vectorAdd [0, 0, -0.3], objNull, objNull, true, 1, "GEOM", "NONE"]) param [0, []]) param [3, objNull] isEqualTo _house4h }
		) then { _best = _gap; _eAGL4h = _cAGL; };
	} forEach [[4.4, 0], [3.5, 0], [0, 3.5], [0, -3.5], [3, 2], [3, -2], [2.5, 0], [0, 2.5], [0, -2.5]];
};
[_eAGL4h isNotEqualTo [] && { (_uAGL4h distance2D _eAGL4h) >= 2.5 }, format ["F4h: fixture: the room should hold the shooter 2.5 m or more from the soldier (pos=%1 shooter=%2)", _uAGL4h, _eAGL4h]] call BCT_assertTrue;
if (_eAGL4h isNotEqualTo [] && { (_uAGL4h distance2D _eAGL4h) >= 2.5 }) then {
	private _u4h = [_uAGL4h] call _subject;
	private _e4h = [_eAGL4h] call _hiddenShooter;
	_u4h setPosATL _uAGL4h;
	_e4h setPosATL _eAGL4h;
	{ [[_x, 8] call BCT_waitUnitInit, "F4h: fixture should initialize"] call BCT_assertTrue; } forEach [_u4h, _e4h];
	_u4h setVariable ["bcombat_skill", 0.5];
	sleep 0.5;
	private _r4h = "";
	private _farStay4h = false;
	private _placed4h = [];
	isNil {
		// So close, the engine can know the hidden shooter by proximity: forget it, so the bearing is the anchor.
		(group _u4h) forgetTarget _e4h;
		_placed4h = [_u4h, _e4h] call bcombat_fnc_get_threat_anchor;
		[_u4h, eyePos _e4h, _e4h] call _craftBearing;
		private _rec = _u4h getVariable "bcombat_fire_bearing";
		// Fixture: a point 20 m out, past the shooter, would find the wall behind it.
		private _far = (_rec select 1) vectorAdd ((_rec select 2) vectorMultiply 20);
		_farStay4h = ([getPosASL _u4h, 1.45, _far, _u4h, _e4h] call bcombat_fnc_close_cover_probe) select 0;
		_r4h = [_u4h, _e4h] call _react;
	};
	diag_log format ["[BCOMBAT_TEST] INFO test_fire_bearing F4h gap=%1 farStay=%2 result=%3 knowledge=%4", (_uAGL4h distance2D _eAGL4h) toFixed 2, _farStay4h, _r4h, _placed4h];
	[_placed4h param [0, true], format ["F4h: fixture: the soldier should not place the shooter (%1)", _placed4h]] call BCT_assertFalse;
	[_farStay4h, "F4h: fixture: a point past the shooter should find the wall behind it"] call BCT_assertTrue;
	[_r4h != "stay", format ["F4h: the wall behind a close shooter should not count as cover (got %1)", _r4h]] call BCT_assertTrue;
};

// F4i. A bearing never picks a spot to fire from (the "fight" intent): the point stands for an enemy the soldier
// has not perceived. A loose 4 m pass, a calm soldier free to fire: with a knowledge anchor that would be "fight".
([[5350, 3400, 0]] call _wallCase) params ["_u4i", "_e4i"];
(group _u4i) setCombatMode "YELLOW";
private _q4i = [];
private _p4i = [];
private _wouldFight4i = "";
private _intent4i = "";
isNil {
	_u4i setVariable ["bcombat_suppression_level", 0];
	_wouldFight4i = [_u4i, true, 4, ""] call bcombat_fnc_cover_reactive_intent;
	[_u4i, eyePos _e4i, _e4i] call _craftBearing;
	_p4i = ([_u4i, _e4i] call bcombat_fnc_get_fire_bearing) select 1;
	[_u4i, _e4i, 4] call _react;
	_q4i = [_u4i] call _queuedThreat;
	private _task = _u4i getVariable ["bcombat_task", []];
	private _meta = ((_task param [3, []]) param [0, []]) param [3, createHashMap];
	if (_meta isEqualType createHashMap) then { _intent4i = _meta getOrDefault ["intent", ""]; };
};
[_wouldFight4i, "fight", "F4i: fixture: a placed enemy and a 4 m pass should give the fight intent"] call BCT_assertEqual;
[_q4i isEqualType [] && { _q4i isNotEqualTo [] } && { (_q4i distance _p4i) < 0.5 }, format ["F4i: the move should be solved against the bearing (threat=%1)", _q4i]] call BCT_assertTrue;
[_intent4i, "evade", "F4i: a bearing should give the evade intent"] call BCT_assertEqual;
(group _u4i) setCombatMode "BLUE";

// ------------------------------------------------------------------------------------------------
// F5. The outcome. A soldier at the end of a wall, fired on by an unseen shooter from the north and, mirrored,
// from the south, takes cover on the far side of the wall from it, through the full engine path.
// ------------------------------------------------------------------------------------------------
private _trials = [
	[[6000, 3200, 0], [0, 100, 0], "north"],
	[[6000, 3500, 0], [0, -100, 0], "south"]
];
private _live = _trials apply {
	_x params ["_base", "_off", "_label"];
	private _wall = createVehicle ["Land_Stone_8m_F", _base, [], 0, "CAN_COLLIDE"];
	_wall setDir 0;
	_cleanup pushBack _wall;
	private _u = [_base vectorAdd [5.5, 0, 0]] call _subject;
	private _e = [_base vectorAdd _off] call _hiddenShooter;
	[_u, _e, _base, _label, false, false]
};
{
	_x params ["_u", "_e"];
	{ [[_x, 8] call BCT_waitUnitInit, "F5: fixture should initialize"] call BCT_assertTrue; } forEach [_u, _e];
	_u setVariable ["bcombat_skill", 0.5];
} forEach _live;
// The trials' own exposure: a FIRE ray from the shooter's eyes to the chest, or to a low point when prone.
private _exposedTo = {
	params ["_u", "_e"];
	private _h = [1.0, 0.35] select (stance _u == "PRONE");
	(lineIntersectsSurfaces [eyePos _e, (getPosASL _u) vectorAdd [0, 0, _h], _u, _e, true, 1, "FIRE", "GEOM"]) isEqualTo []
};
{ [[_x select 0, _x select 1] call _exposedTo, format ["F5 %1: fixture: the soldier should start exposed", _x select 3]] call BCT_assertTrue; } forEach _live;
{ [_x select 1, _x select 0, 1.2] call _fireRound; } forEach _live;
// Track the cover task and any knowledge of the shooter until each soldier has finished its move.
private _deadline = time + 15;
waitUntil {
	sleep 0.1;
	{
		_x params ["_u", "_e"];
		if (([_u] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_move_to_cover") then { _x set [4, true]; };
		if (([_u, _e] call bcombat_fnc_get_threat_anchor) select 0) then { _x set [5, true]; };
	} forEach _live;
	time > _deadline || { (_live findIf { !(_x select 4) || { [_x select 0] call bcombat_fnc_has_task } }) == -1 }
};
{
	_x params ["_u", "_e", "_base", "_label", "_moved", "_knew"];
	[_knew, format ["F5 %1: fixture: the soldier should never place the shooter", _label]] call BCT_assertFalse;
	[_moved, format ["F5 %1: the unseen shooter's round should send the soldier to cover", _label]] call BCT_assertTrue;
	private _dy = ((getPosASL _u) select 1) - (_base select 1);
	diag_log format ["[BCOMBAT_TEST] INFO test_fire_bearing F5 %1 moved=%2 offset=%3 dx=%4 dy=%5 stance=%6 waited=%7",
		_label, _moved, ((_u getVariable ["bcombat_fire_bearing", []]) param [4, "na"]),
		(((getPosASL _u) select 0) - (_base select 0)) toFixed 2, _dy toFixed 2, stance _u, (time - _deadline + 15) toFixed 1];
	private _farSide = [_dy > 0, _dy < 0] select (_label == "north");
	[_farSide, format ["F5 %1: the soldier should end on the far side of the wall (dy=%2)", _label, _dy toFixed 2]] call BCT_assertTrue;
	[[_u, _e] call _exposedTo, format ["F5 %1: the soldier should end shielded from the unseen shooter (pos=%2)", _label, getPosATL _u]] call BCT_assertFalse;
} forEach _live;

// ------------------------------------------------------------------------------------------------
// F6. The cover hold's exit keeps asking perceived knowledge. With a fresh bearing and the shooter unplaced, the way
// back still counts as exposed (the control below shows the same way is hidden from a placed shooter), and a hold
// whose fire has paused ends as "threat lost".
// ------------------------------------------------------------------------------------------------
private _b6 = [5200, 3600, 0];
private _wall6 = createVehicle ["Land_CncWall4_F", _b6, [], 0, "CAN_COLLIDE"];
_wall6 setDir 0;
_cleanup pushBack _wall6;
private _g6 = createGroup [west, true];
private _u6 = _g6 createUnit ["B_Soldier_F", _b6 vectorAdd [-1, -1.6, 0], [], 0, "CAN_COLLIDE"];
private _m6 = _g6 createUnit ["B_Soldier_F", _b6 vectorAdd [1, -1.6, 0], [], 0, "CAN_COLLIDE"];
{
	_x allowDamage false;
	_x allowFleeing 0;
	_x disableAI "PATH";
	_cleanup pushBack _x;
} forEach [_u6, _m6];
_g6 setBehaviour "COMBAT";
_g6 setCombatMode "BLUE";
private _e6 = [_b6 vectorAdd [0, 100, 0]] call _hiddenShooter;
{ [[_x, 8] call BCT_waitUnitInit, "F6: fixture should initialize"] call BCT_assertTrue; } forEach [_u6, _m6, _e6];
private _exposed6 = false;
private _reason6 = "";
isNil {
	[_u6, eyePos _e6, _e6] call _craftBearing;
	_exposed6 = [_u6, _m6, _e6] call bcombat_fnc_cover_rejoin_exposed;
	_u6 setVariable ["bcombat_suppression_time", time - 10];
	_u6 setVariable ["bcombat_suppression_level", 0];
	_reason6 = [_u6, [objNull, [], [], time - 1, time + 60, 4, _e6, -1, -1], objNull] call bcombat_fnc_cover_exit_reason;
};
[([_u6, _e6] call bcombat_fnc_get_fire_bearing) select 0, "F6: fixture: the bearing should be fresh"] call BCT_assertTrue;
[_exposed6, "F6: a bearing should not make the way back count as hidden"] call BCT_assertTrue;
[_reason6, "threat lost", "F6: a bearing should not keep a quiet hold"] call BCT_assertEqual;
_u6 reveal [_e6, 4];
[[{ (([_u6, _e6] call bcombat_fnc_get_threat_anchor) param [2, 1000]) < 1 }, 3, 0.05] call BCT_waitUntil, "F6: control: the revealed shooter should be placed"] call BCT_assertTrue;
[[_u6, _m6, _e6] call bcombat_fnc_cover_rejoin_exposed, "F6: control: the way back should be hidden from the placed shooter"] call BCT_assertFalse;

{ [_x] call bcombat_fnc_task_clear; } forEach (_cleanup select { _x isKindOf "CAManBase" });
[_cleanup select { _x isKindOf "CAManBase" }] call BCT_cleanup;
{ deleteVehicle _x; } forEach (_cleanup select { !(_x isKindOf "CAManBase") });
bcombat_allow_smoke_grenades = _savedSmoke;
bcombat_cover_radius = _savedRadius;
["bcombat_degradation_distance", _origDegrade, _origDegradePriority, "server"] call CBA_settings_fnc_set;
bcombat_player_positions_until = -1;
