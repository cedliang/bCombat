// Cover intents in the solver. "evade" keeps the solver's scoring (full height first); "fight" prefers a spot
// the soldier can fire from and otherwise keeps the evade pick. The fixture puts a tall wall and a low one square to
// an enemy 120 m north, the tall one nearer, so the two intents choose different walls. The live cases run real
// cover moves from scripted passes.

private _savedDegrade = bcombat_degradation_distance;
private _savedDangerMax = bcombat_danger_max_distance;
private _savedRadius = +bcombat_cover_radius;
private _savedSmoke = bcombat_allow_smoke_grenades;
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_smoke_grenades = false;
bcombat_cover_radius = [25, 0];

private _base = [2400, 4600, 0];
private _tall = createVehicle ["Land_Stone_8m_F", _base vectorAdd [-9, 3, 0], [], 0, "CAN_COLLIDE"];
_tall setDir 0;
private _low = createVehicle ["Land_BagFence_Long_F", _base vectorAdd [9, 3, 0], [], 0, "CAN_COLLIDE"];
_low setDir 0;
private _sub = [west, _base] call BCT_spawnUnit;
private _enemy = [east, _base vectorAdd [0, 120, 0]] call BCT_spawnUnit;
_enemy disableAI "ALL";
_enemy allowDamage false;
removeAllWeapons _enemy;
_sub allowDamage false;
_sub allowFleeing 0;
private _grp = group _sub;
_grp setBehaviour "COMBAT";
_grp setCombatMode "YELLOW";
private _cleanup = [_tall, _low, _sub, _enemy, _grp, group _enemy];
{ [_x, 8] call BCT_waitUnitInit; } forEach [_sub, _enemy];
_sub reveal [_enemy, 4];

private _placed = [{ ([_sub, _enemy] call bcombat_fnc_get_threat_anchor) select 0 }, 10, 0.1] call BCT_waitUntil;
[_placed, "fixture: the soldier should place the enemy"] call BCT_assertTrue;
private _threatASL = ([_sub, _enemy] call bcombat_fnc_get_threat_anchor) select 1;

// Which wall a cover result belongs to: "tall", "low" or "none".
private _wallOf = {
	params ["_posAGL"];
	private _dTall = _posAGL distance2D _tall;
	private _dLow = _posAGL distance2D _low;
	if ((_dTall min _dLow) > 5) exitWith { "none" };
	["low", "tall"] select (_dTall < _dLow)
};

// Solves for cover from _offset off the base, so the soldier's own drift between cases cannot change the answer.
private _solve = {
	params ["_intent", ["_offset", [0, 0, 0]]];
	_sub setPosATL (_base vectorAdd _offset);
	_sub setDir 0;
	if (_intent == "") exitWith { [_sub, _enemy, [25, 0]] call bcombat_fnc_find_cover_pos };
	[_sub, _enemy, [25, 0], [], [], _intent] call bcombat_fnc_find_cover_pos
};
private _wallOfResult = {
	params ["_ret"];
	if (isNil "_ret") exitWith { "nil" };
	[_ret select 0] call _wallOf
};
private _upOnly = [["Up"] + (bcombat_stance_heights get "Up")];

// I1. Evade keeps the solver's preference for full height: the nearer tall wall.
private _evade = ["evade"] call _solve;
[[_evade] call _wallOfResult, "tall", "I1: evade should pick the tall wall"] call BCT_assertEqual;
if (!isNil "_evade") then {
	[(_evade select 3) getOrDefault ["intent", ""], "evade", "I1: the result should name the intent"] call BCT_assertEqual;
	[(_evade select 3) getOrDefault ["engage", "?"], "", "I1: evade checks no engage stance"] call BCT_assertEqual;
};

// I2. Without an intent the solver evades, as before intents.
[[[""] call _solve] call _wallOfResult, "tall", "I2: the default intent should be evade"] call BCT_assertEqual;

// I3. Fight picks the low wall the soldier can fire over, standing, and says so.
private _fight = ["fight"] call _solve;
[[_fight] call _wallOfResult, "low", "I3: fight should pick the low wall"] call BCT_assertEqual;
if (!isNil "_fight") then {
	[(_fight select 3) getOrDefault ["engage", ""], "Up", "I3: fight should fire over the 0.88 m wall standing"] call BCT_assertEqual;
	[(_fight select 3) getOrDefault ["intent", ""], "fight", "I3: the result should name the intent"] call BCT_assertEqual;
	private _parts = (_fight select 3) get "terms";
	private _total = 0;
	{ _total = _total + _y; } forEach _parts;
	[_parts get "engage", 15, "I3: the low spot earns its engagement benefit"] call BCT_assertEqual;
	[_total, (_fight select 3) get "score", 0.001, "I3: published Fight terms must sum to the final score"] call BCT_assertNear;
	private _lowASL = (AGLToASL (_fight select 0)) vectorAdd [0, 0, 0.6];
	[[_threatASL, _lowASL, _sub, _enemy] call bcombat_fnc_is_hard_occluded, "I3: the fight spot should still be hard cover at 0.6 m"] call BCT_assertTrue;
};

// I4. Mission stance orders the soldier cannot fire over the low wall from. Prone leaves no peek stance at all;
// a crouch order leaves one whose muzzle (0.82 m) the 0.88 m wall stops. Either way fight keeps the evade pick.
// Pin the writer as well as the posture. The same MIDDLE set by bCombat
// permits a standing peek. No frame handler may relabel it during the solve.
private _stanceSolve = {
	params ["_posture","_offset",["_owned",false]];
	private _ret = [];
	isNil {
		private _pos = unitPos _sub;
		private _writer = _sub getVariable ["bcombat_stance",""];
		if (_owned) then { _sub setVariable ["bcombat_stance","Middle"]; } else { _sub setVariable ["bcombat_stance",nil]; };
		_sub setUnitPos _posture;
		_ret = ["fight",_offset] call _solve;
		_sub setUnitPos _pos;
		if (_writer == "") then { _sub setVariable ["bcombat_stance",nil]; } else { _sub setVariable ["bcombat_stance",_writer]; };
	};
	_ret
};
private _prone = ["DOWN",[0,0,0]] call _stanceSolve;
private _crouch = ["MIDDLE",[0,0,0]] call _stanceSolve;
[[["MIDDLE",[0,0,0],true] call _stanceSolve] call _wallOfResult,"low","I4: a bCombat crouch permits the standing peek"] call BCT_assertEqual;
{
	_x params ["_ret", "_label"];
	[[_ret] call _wallOfResult, "tall", format ["I4: %1, fight should keep the best protected spot", _label]] call BCT_assertEqual;
	if (!isNil "_ret") then {
		[(_ret select 3) getOrDefault ["engage", "?"], "", format ["I4: %1, no engage stance should be recorded", _label]] call BCT_assertEqual;
	};
} forEach [[_prone, "prone order"], [_crouch, "crouch order"]];

// I4b. From 3 m east the low wall is nearer than the tall one, but evade still prefers full height. With no stance
// to fire from, fight must not take the nearer low wall just because height earns no premium: it keeps the tall one.
private _east = [3, 0, 0];
private _evadeEast = ["evade", _east] call _solve;
[[_evadeEast] call _wallOfResult, "tall", "I4b fixture: from 3 m east, evade should still pick the tall wall"] call BCT_assertEqual;
if (!isNil "_evadeEast") then {
	private _eastATL = _base vectorAdd _east;
	[(_eastATL distance2D _low) < (_eastATL distance2D _tall), "I4b fixture: from 3 m east the low wall should be nearer"] call BCT_assertTrue;
};
private _crouchEast = ["MIDDLE",_east] call _stanceSolve;
[[_crouchEast] call _wallOfResult, "tall", "I4b: a blind nearer low wall should not beat the tall wall under fight"] call BCT_assertEqual;
[[["fight", _east] call _solve] call _wallOfResult, "low", "I4b: free to stand, fight should take the low wall it can fire over"] call BCT_assertEqual;

// I5. Who stands in a fight spot's line of fire. A groupmate, a friendly of another group or a civilian counts, a
// reservation whose owner is not moving to cover does not, nor someone well below the spot. A prone groupmate 10 m out on the low wall's line does
// not stop the shot itself, so the lane rule alone sends fight to the tall wall.
if (!isNil "_fight") then {
	private _spotASL = AGLToASL (_fight select 0);
	private _inLane = (_fight select 0) vectorAdd [0, 10, 0];
	private _laneBlocked = {
		params [["_reserved", []]];
		[_spotASL, _threatASL, [_sub, 100, _reserved] call bcombat_fnc_cover_lane_blockers] call bcombat_fnc_cover_lane_blocked
	};
	private _mate = _grp createUnit ["B_Soldier_F", _inLane, [], 0, "CAN_COLLIDE"];
	_mate disableAI "PATH";
	_mate allowDamage false;
	_cleanup pushBack _mate;
	[_mate, 8] call BCT_waitUnitInit;
	_mate setUnitPos "DOWN";
	_mate setPosATL _inLane;
	sleep 1;

	[[] call _laneBlocked, "I5: a groupmate 10 m out on the line should block the lane"] call BCT_assertTrue;
	[([_sub, _spotASL, _threatASL, _enemy, _upOnly, -1] call bcombat_fnc_cover_spot_engage_stance) == "Up", "I5: the prone groupmate should not stop the shot itself"] call BCT_assertTrue;
	[[["fight"] call _solve] call _wallOfResult, "tall", "I5: a groupmate in the lane should send fight to the protected tall wall"] call BCT_assertEqual;

	_mate setPosATL ((_fight select 0) vectorAdd [4, 10, 0]);
	[[] call _laneBlocked, "I5: a groupmate 4 m off the line should not block the lane"] call BCT_assertFalse;
	_mate setPosATL ((_fight select 0) vectorAdd [0, -3, 0]);
	[[] call _laneBlocked, "I5: a groupmate behind the spot should not block the lane"] call BCT_assertFalse;
	[[[[AGLToASL _inLane, time + 25, _mate]]] call _laneBlocked, "I5: a reservation whose owner is not moving to cover should not block the lane"] call BCT_assertFalse;
	// Height: someone on the line 4 m below the spot (a street under a first-floor window) is not in its line of fire;
	// someone 1.5 m below (a slope, a step) still is.
	private _onLine = AGLToASL _inLane;
	[[_spotASL, _threatASL, [_onLine]] call bcombat_fnc_cover_lane_blocked, "I5: a point on the line at the spot's height should block the lane"] call BCT_assertTrue;
	[[_spotASL vectorAdd [0, 0, 4], _threatASL, [_onLine]] call bcombat_fnc_cover_lane_blocked, "I5: someone 4 m below the spot should not block the lane"] call BCT_assertFalse;
	[[_spotASL vectorAdd [0, 0, 1.5], _threatASL, [_onLine]] call bcombat_fnc_cover_lane_blocked, "I5: someone 1.5 m below the spot should still block the lane"] call BCT_assertTrue;

	{
		_x params ["_side", "_class", "_label"];
		private _other = (createGroup [_side, true]) createUnit [_class, _inLane, [], 0, "CAN_COLLIDE"];
		_other disableAI "PATH";
		_other allowDamage false;
		_other setPosATL _inLane;
		[[] call _laneBlocked, format ["I5: %1 on the line should block the lane", _label]] call BCT_assertTrue;
		_cleanup append [_other, group _other];
		deleteVehicle _other;
	} forEach [[west, "B_Soldier_F", "a friendly of another group"], [civilian, "C_man_1", "a civilian"]];
	deleteVehicle _mate;
};

// I6. The intent of a reactive move.
_sub setPosATL _base;
private _intent = { ([_sub] + _this) call bcombat_fnc_cover_reactive_intent };
// Keep this separate from smoke. Pin both sides of each existing engagement boundary.
{
	_x params ["_level","_pass","_expected"];
	[[true,_pass,"incoming fire",_level] call _intent,_expected,format ["intent at %1 suppression, %2 m",_level,_pass]] call BCT_assertEqual;
} forEach [[25,6,"fight"],[26,6,"evade"],[25,3,"evade"],[25,3.01,"fight"]];
[[true, 6, ""] call _intent, "fight", "I6: loose fire from a placed threat should fight"] call BCT_assertEqual;
[[true, 2, ""] call _intent, "evade", "I6: a close crack should evade"] call BCT_assertEqual;
[[true, -1, ""] call _intent, "evade", "I6: a pass of unknown distance should evade"] call BCT_assertEqual;
[[true, 6, "hit"] call _intent, "evade", "I6: a hit should evade"] call BCT_assertEqual;
[[false, 6, ""] call _intent, "evade", "I6: a threat that cannot be placed should evade"] call BCT_assertEqual;
_sub setVariable ["bcombat_suppression_level", 30];
[[true, 6, ""] call _intent, "evade", "I6: a badly suppressed soldier should evade"] call BCT_assertEqual;
_sub setVariable ["bcombat_suppression_level", 0];
_grp setCombatMode "BLUE";
[[true, 6, ""] call _intent, "evade", "I6: a soldier on hold fire should evade"] call BCT_assertEqual;
_grp setCombatMode "YELLOW";
[{ [_sub] call bcombat_fnc_may_open_fire }, 3, 0.05] call BCT_waitUntil;
_sub disableAI "FIREWEAPON";
[[true, 6, ""] call _intent, "evade", "I6: a mission FIREWEAPON lock should evade"] call BCT_assertEqual;
// bCombat's own line-of-fire lock records that it took FIREWEAPON; a mission lock under it records nothing.
// Each fake snapshot is set and read atomically, so the line-of-fire code cannot restore it in between.
private _withLofState = {
	params ["_state"];
	private _result = "";
	isNil {
		_sub setVariable ["bcombat_lof_ai_state", _state];
		_result = [true, 6, ""] call _intent;
		_sub setVariable ["bcombat_lof_ai_state", nil];
	};
	_result
};
[[[["FIREWEAPON"]]] call _withLofState, "fight", "I6: bCombat's own line-of-fire lock should not stop fight"] call BCT_assertEqual;
[[[[]]] call _withLofState, "evade", "I6: a mission FIREWEAPON lock under a line-of-fire lock should evade"] call BCT_assertEqual;
_sub enableAI "FIREWEAPON";
[[true, 6, ""] call _intent, "fight", "I6: the soldier should fight again once free to fire"] call BCT_assertEqual;

// Live: a scripted pass at _prox m starts a real cover move. Returns where the soldier ended and the logged request.
private _livePass = {
	params ["_prox", "_label"];
	[_sub] call bcombat_fnc_task_clear;
	_grp setVariable ["bcombat_cover_blacklist", []];
	_sub setPosATL _base;
	_sub setDir 0;
	_sub setVariable ["bcombat_move_to_cover_checktime", -10];
	_sub setVariable ["bcombat_evasive_cover", nil];
	_sub setVariable ["bcombat_suppression_level", 0];
	_sub setVariable ["bcombat_suppression_time", -999];
	sleep 0.5;
	_sub reveal [_enemy, 4];
	private _passTime = time;
	[_sub, _enemy, getPosATL _enemy, _prox] call bcombat_fnc_bullet_incoming;
	private _started = [{ ([_sub] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_move_to_cover" }, 3, 0.05] call BCT_waitUntil;
	[_started, format ["%1: the pass should start a cover move (log=%2)", _label, [_sub] call BCT_ownerEntries]] call BCT_assertTrue;
	private _spot = (((_sub getVariable ["bcombat_task", []]) param [3, []]) param [0, []]) param [0, []];
	private _done = [{ ([_sub] call bcombat_fnc_task_get_name) != "bcombat_fnc_task_move_to_cover" }, 15, 0.1] call BCT_waitUntil;
	if (_spot isNotEqualTo []) then {
		diag_log format ["[BCOMBAT_TEST] INFO %1 stopped at %2 from the base, his spot was %3 (%4 m off)", _label, (getPosATL _sub) vectorDiff _base, _spot vectorDiff _base, (_sub distance2D _spot) toFixed 2];
	};
	[_done, format ["%1: the cover move should end (log=%2)", _label, [_sub] call BCT_ownerEntries]] call BCT_assertTrue;
	private _arrived = ([_sub, "arrived"] call BCT_ownerEntries) findIf { (_x select 0) >= _passTime } >= 0;
	[_arrived, format ["%1: the soldier should arrive (log=%2)", _label, [_sub] call BCT_ownerEntries]] call BCT_assertTrue;
	[getPosATL _sub, ([_sub, "requested"] call BCT_ownerLastEntry) param [5, ""]]
};

// I7. Loose fire: the soldier runs to the low wall, and from there it is protected at 0.6 m while a standing
// soldier's muzzle and eye have a clear line to the enemy (the test's own rays, not the solver's).
// The spot he chooses there lies half a metre from the fence's end, and a run stops up to 0.7 m past its spot. A second piece
// carries the wall on, so that this test is about which wall he takes and not about where in it he stops.
private _lowEnd = createVehicle ["Land_BagFence_Long_F", _base vectorAdd [11.9, 3, 0], [], 0, "CAN_COLLIDE"];
_lowEnd setDir 0;
_cleanup pushBack _lowEnd;
([6, "I7"] call _livePass) params ["_loosePos", "_looseReason"];
[[_loosePos] call _wallOf, "low", format ["I7: under loose fire the soldier should end at the low wall (pos=%1 reason=%2)", _loosePos, _looseReason]] call BCT_assertEqual;
[(_looseReason find "fight Up") >= 0, format ["I7: the decision log should name the fight intent and its stance (reason=%1)", _looseReason]] call BCT_assertTrue;
private _looseASL = AGLToASL _loosePos;
[[_threatASL, _looseASL vectorAdd [0, 0, 0.6], _sub, _enemy] call bcombat_fnc_is_hard_occluded, format ["I7: the soldier should end protected at 0.6 m (pos=%1)", _loosePos]] call BCT_assertTrue;
private _muzzleClear = ([_sub, "FIRE", _enemy] checkVisibility [_looseASL vectorAdd [0, 0, 1.30], aimPos _enemy]) > 0.5;
private _eyeSees = ([_sub, "VIEW", _enemy] checkVisibility [_looseASL vectorAdd [0, 0, 1.53], aimPos _enemy]) > 0.5;
[_muzzleClear && _eyeSees, format ["I7: a standing soldier there should have a clear line to the enemy (fire=%1 view=%2 pos=%3)", _muzzleClear, _eyeSees, _loosePos]] call BCT_assertTrue;

// I8. A close crack: the soldier runs to the tall wall, as before intents.
([1, "I8"] call _livePass) params ["_closePos", "_closeReason"];
[[_closePos] call _wallOf, "tall", format ["I8: under a close crack the soldier should end at the tall wall (pos=%1 reason=%2)", _closePos, _closeReason]] call BCT_assertEqual;
[(_closeReason find "evade") >= 0, format ["I8: the decision log should name the evade intent (reason=%1)", _closeReason]] call BCT_assertTrue;

[_sub] call bcombat_fnc_task_clear;
[_cleanup] call BCT_cleanup;
bcombat_degradation_distance = _savedDegrade;
bcombat_danger_max_distance = _savedDangerMax;
bcombat_cover_radius = _savedRadius;
bcombat_allow_smoke_grenades = _savedSmoke;
bcombat_player_positions_until = -1;
