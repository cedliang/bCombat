// The ATTACK lease (bcombat_attack_release, lib/predicates.sqf bcombat_fnc_attack_release): while bCombat moves a soldier
// to cover or holds him there, his engine ATTACK ends and the command it had buried runs.
//   L1: a RED subordinate in ATTACK, sent to a spot 16 m off, has the ATTACK released at travel and walks there on
//       bCombat's doMove (no moveTo); his unit combat mode is RED again next frame and he still knows the enemy.
//   L2: an ATTACK that returns over the hold of L1 is released again (the group command event, or the maintenance
//       tick behind it), and the soldier stays at his cover. Skipped with a note when no ATTACK returns in 40 s.
//   L3: a release under ATTACK brings back a buried STOP in the same frame.
//   L4: a Move the ATTACK had buried (a mission's doMove) is an order: the cover travel releases the ATTACK, sees the
//       Move and issues nothing; the soldier goes where the Move sends him and the cover move ends.
//   L5: a buried STOP that is not bCombat's is an order too: the cover move issues nothing and ends.
//   L6: nothing is released in a player's squad (the ATTACK may be the player's Engage order), with the setting off,
//       or in a unit combat mode other than YELLOW and RED.
//   L7: a unit combat mode the mission set before the release, or between the release and its restore, stands.

private _savedDetail = bcombat_degradation_distance;
private _savedDanger = bcombat_danger_max_distance;
private _savedSides = +bcombat_allowed_sides;
private _savedHop = bcombat_allow_direct_hop;
private _savedSmoke = bcombat_allow_smoke_grenades;
private _savedHalt = bcombat_allow_halt_cover;
private _savedInitiative = bcombat_allow_initiative;
private _savedMode = bcombat_cover_mode;
private _savedLease = bcombat_attack_release;
private _savedPositions = bcombat_player_positions_until;
bcombat_attack_release = true;
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allowed_sides = [west];
bcombat_allow_smoke_grenades = false;
bcombat_allow_direct_hop = false;
bcombat_allow_initiative = false;
bcombat_allow_halt_cover = false;
bcombat_cover_mode = 1;

private _cleanup = [];
private _restoreAll = {
	bcombat_degradation_distance = _savedDetail; bcombat_danger_max_distance = _savedDanger; bcombat_allowed_sides = _savedSides;
	bcombat_allow_direct_hop = _savedHop; bcombat_allow_smoke_grenades = _savedSmoke; bcombat_allow_halt_cover = _savedHalt;
	bcombat_allow_initiative = _savedInitiative; bcombat_cover_mode = _savedMode; bcombat_attack_release = _savedLease;
	bcombat_player_positions_until = _savedPositions;
	[_cleanup] call BCT_cleanup;
};
private _logHas = {
	params ["_u", "_phase", ["_outcome", ""], ["_reasonPart", ""], ["_activity", ""]];
	(([_u] call BCT_ownerEntries) findIf {
		(_x select 2) == _phase && { _activity == "" || { (_x select 1) == _activity } }
			&& { _outcome == "" || { (_x select 4) == _outcome } } && { _reasonPart == "" || { _reasonPart in (_x select 5) } }
	}) >= 0
};
// A RED squad of four (leader pinned, so the squad stands, in its own engine ATTACK) and a harmless, invulnerable enemy 90 m north.
private _mkFight = {
	params ["_base", ["_enemyDist", 90]];
	private _grp = createGroup [west, true];
	for "_i" from 0 to 3 do {
		private _u = _grp createUnit ["B_Soldier_F", _base vectorAdd [_i * 4, 0, 0], [], 0, "NONE"];
		_u allowDamage false;
		_u allowFleeing 0;
		_u setDir 0;
		_cleanup pushBack _u;
	};
	(leader _grp) disableAI "PATH";
	_grp setBehaviour "COMBAT";
	_grp setCombatMode "RED";
	private _e = [east, _base vectorAdd [4, _enemyDist, 0]] call BCT_spawnUnit;
	_e allowDamage false;
	_e disableAI "FIREWEAPON";
	_e disableAI "MOVE";
	_e setUnitPos "UP";
	_cleanup append [_e, group _e];
	_cleanup pushBack _grp;
	[_grp, _e]
};
private _waitAttackers = {
	params ["_grp", "_n", "_secs", ["_skip", []]];
	private _found = [];
	[{
		_found = (units _grp) select { _x != leader _grp && { !(_x in _skip) } && { [_x] call bcombat_fnc_in_engine_attack } };
		count _found >= _n
	}, _secs, 0.1] call BCT_waitUntil;
	_found
};
private _nextFrames = {
	params [["_n", 2]];
	private _until = diag_frameNo + _n;
	[{ diag_frameNo >= _until }, 2, 0] call BCT_waitUntil;
};

private _lBase = [6400, 6400, 0];
private _pBase = [6800, 6400, 0];
([_lBase] call _mkFight) params ["_lGrp", "_lEnemy"];
([_pBase] call _mkFight) params ["_pGrp", "_pEnemy"];
{ [_x, 8] call BCT_waitUnitInit; } forEach (units _lGrp + units _pGrp);
{ _x reveal [_lEnemy, 4]; } forEach units _lGrp;
{ _x reveal [_pEnemy, 4]; } forEach units _pGrp;

private _attackers = [_lGrp, 3, 25] call _waitAttackers;
if (count _attackers < 3) exitWith {
	[format ["L: three RED subordinates should take an engine ATTACK (%1)", count _attackers]] call BCT_fail;
	call _restoreAll;
};
_attackers params ["_l1", "_l4", "_l5"];

// ============================================================================
// L1: the cover move releases the ATTACK and runs as bCombat's doMove
// ============================================================================
private _l1Know = _l1 knowsAbout _lEnemy;
private _l1Dest = (getPosATL _l1) vectorAdd [-16, -2, 0];
_l1Dest set [2, 0];
_l1 setVariable ["bcombat_owner_log", []];
[[_l1, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_l1Dest, objNull, 2, createHashMap], _lEnemy, "request"]] call bcombat_fnc_task_set, "L1 the cover task should start"] call BCT_assertTrue;
private _l1Moving = [{ [_l1, "moving"] call _logHas }, 3, 0.05] call BCT_waitUntil;
[_l1Moving && { [_l1, "released", "", "cover travel", "attack"] call _logHas } && { [_l1, "moving", "doMove"] call _logHas },
	format ["L1 the move should release the ATTACK and run as a doMove (cmd=%1 log=%2)", currentCommand _l1, [_l1] call BCT_ownerEntries]] call BCT_assertTrue;
[2] call _nextFrames;
[unitCombatMode _l1, "RED", "L1 the soldier's unit combat mode should be RED again after the release"] call BCT_assertEqual;
[(_l1 knowsAbout _lEnemy) >= (_l1Know min 1.5), format ["L1 the release must keep the soldier's knowledge (%1 -> %2)", _l1Know, _l1 knowsAbout _lEnemy]] call BCT_assertTrue;
private _l1Arrived = [{ [_l1, "holding"] call _logHas || { [_l1, "arrived"] call _logHas } }, 30, 0.25] call BCT_waitUntil;
[_l1Arrived, format ["L1 the soldier should arrive at his cover (%1 m, cmd=%2 log=%3)", (_l1 distance2D _l1Dest) toFixed 1, currentCommand _l1, [_l1] call BCT_ownerEntries]] call BCT_assertTrue;
[!([_l1, "abandoned"] call _logHas), format ["L1 the move must not be given up (log=%1)", [_l1] call BCT_ownerEntries]] call BCT_assertTrue;

// ============================================================================
// L2: an ATTACK over the hold is released and the soldier stays at his cover
// ============================================================================
if !(_l1Arrived && { ([_l1] call bcombat_fnc_cover_hold) isNotEqualTo [] }) then {
	diag_log format ["[BCOMBAT_TEST] INFO L2 no hold to watch (log=%1)", [_l1] call BCT_ownerEntries];
} else {
	[_l1, time + 60, time + 60] call bcombat_fnc_cover_hold_begin;
	private _holdAt = getPosATL _l1;
	private _since = -1;
	private _longest = 0;
	private _farthest = 0;
	private _onsets = 0;
	private _lastEnd = 0;
	// Watch until the hold ends, or 3 s after the first ATTACK over it has ended.
	[{
		if ([_l1] call bcombat_fnc_in_engine_attack) then {
			if (_since < 0) then { _since = time; _onsets = _onsets + 1; };
			_longest = _longest max (time - _since);
		} else {
			if (_since >= 0) then { _lastEnd = time; };
			_since = -1;
		};
		_farthest = _farthest max (_l1 distance2D _holdAt);
		([_l1] call bcombat_fnc_cover_hold) isEqualTo [] || { _onsets > 0 && { _since < 0 } && { time > _lastEnd + 3 } }
	}, 40, 0.05] call BCT_waitUntil;
	diag_log format ["[BCOMBAT_TEST] INFO L2 %1 ATTACK onsets over the hold, longest %2 s, farthest %3 m, releases %4", _onsets, _longest toFixed 2, _farthest toFixed 1,
		{ (_x select 1) == "attack" && { (_x select 2) == "released" } && { "hold" in (_x select 5) } } count ([_l1] call BCT_ownerEntries)];
	if (_onsets == 0) then {
		diag_log "[BCOMBAT_TEST] INFO L2 no ATTACK returned over the hold in 40 s; the hold release went untested";
	} else {
		[[_l1, "released", "", "hold", "attack"] call _logHas, format ["L2 an ATTACK over the hold should be released (log=%1)", [_l1] call BCT_ownerEntries]] call BCT_assertTrue;
		[_longest < 2.5, format ["L2 an ATTACK over the hold should not last (%1 s over %2 onsets)", _longest toFixed 2, _onsets]] call BCT_assertTrue;
	};
	[_farthest < 3, format ["L2 the soldier should stay at his cover (%1 m away at most)", _farthest toFixed 1]] call BCT_assertTrue;
	[_l1, time - 1, time - 1] call bcombat_fnc_cover_hold_begin;
	[_l1] call bcombat_fnc_task_rejoin;
	[{ !([_l1] call bcombat_fnc_cover_owns_stop) }, 5, 0.1] call BCT_waitUntil;
	[currentCommand _l1 != "STOP", format ["L2 no STOP may be left after the hand-back (cmd=%1)", currentCommand _l1]] call BCT_assertTrue;
};

// ============================================================================
// L3: a release under ATTACK brings back a buried STOP in the same frame
// ============================================================================
if !([_l4] call bcombat_fnc_in_engine_attack) then { [{ [_l4] call bcombat_fnc_in_engine_attack }, 15, 0.1] call BCT_waitUntil; };
if ([_l4] call bcombat_fnc_in_engine_attack) then {
	private _l3 = [];
	isNil {
		doStop _l4;
		private _buried = currentCommand _l4;
		private _released = [_l4, "probe"] call bcombat_fnc_attack_release;
		_l3 = [_buried, _released, currentCommand _l4, unitCombatMode _l4];
	};
	_l3 params ["_buried", "_released", "_after", "_modeAfter"];
	[_buried in bcombat_engine_attack_commands, format ["L3 a doStop under ATTACK should stay buried (cmd=%1)", _buried]] call BCT_assertTrue;
	[_released && { _after == "STOP" } && { _modeAfter == "BLUE" }, format ["L3 the release should bring back the STOP at once (released=%1 cmd=%2 mode=%3)", _released, _after, _modeAfter]] call BCT_assertTrue;
	[2] call _nextFrames;
	[unitCombatMode _l4, "RED", "L3 the unit combat mode should be RED again next frame"] call BCT_assertEqual;
	_l4 doFollow leader _l4;
} else {
	diag_log "[BCOMBAT_TEST] INFO L3 the soldier left his ATTACK before the probe";
};

// ============================================================================
// L4: a Move the ATTACK had buried is an order and runs instead of the cover move
// ============================================================================
// A doMove in the first moments of an ATTACK can replace it; one under an established ATTACK stays buried (VR probes).
private _l4Since = -1;
private _l4Ready = [{
	if ([_l4] call bcombat_fnc_in_engine_attack) then { if (_l4Since < 0) then { _l4Since = time; }; } else { _l4Since = -1; };
	_l4Since >= 0 && { time - _l4Since >= 2 }
}, 40, 0.1] call BCT_waitUntil;
if (_l4Ready) then {
	private _away = (getPosATL _l4) vectorAdd [30, -25, 0];
	_away set [2, 0];
	_l4 doMove _away;
	[2] call _nextFrames;
	private _l4Buried = [_l4] call bcombat_fnc_in_engine_attack;
	private _l4Dest = (getPosATL _l4) vectorAdd [-14, -2, 0];
	_l4Dest set [2, 0];
	_l4 setVariable ["bcombat_owner_log", []];
	[[_l4, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_l4Dest, objNull, 2, createHashMap], _lEnemy, "request"]] call bcombat_fnc_task_set, "L4 the cover task should start"] call BCT_assertTrue;
	private _l4Ended = [{ !([_l4] call bcombat_fnc_has_task) }, 12, 0.1] call BCT_waitUntil;
	if (_l4Buried) then {
		[[_l4, "surfaced", "MOVE", "cover travel", "attack"] call _logHas, format ["L4 the travel should find the buried Move (log=%1)", [_l4] call BCT_ownerEntries]] call BCT_assertTrue;
		[_l4Ended && { [_l4, "moving", "yielded"] call _logHas } && { [_l4, "abandoned"] call _logHas }, format ["L4 the cover move should issue nothing and end (log=%1)", [_l4] call BCT_ownerEntries]] call BCT_assertTrue;
		private _l4Goes = [{ ((expectedDestination _l4) param [0, [0,0,0]]) distance2D _away <= 3 || { _l4 distance2D _away <= 3 } }, 5, 0.1] call BCT_waitUntil;
		[_l4Goes, format ["L4 the soldier should head for the mission's Move (plan=%1 cmd=%2)", expectedDestination _l4, currentCommand _l4]] call BCT_assertTrue;
	} else {
		diag_log format ["[BCOMBAT_TEST] INFO L4 the doMove replaced the ATTACK (cmd=%1); the buried Move went untested", currentCommand _l4];
	};
	_l4 doFollow leader _l4;
} else {
	["L4 a subordinate should take an engine ATTACK again"] call BCT_fail;
};

// ============================================================================
// L5: a STOP the ATTACK had buried, not bCombat's, is an order too
// ============================================================================
private _l5Ready = [{ [_l5] call bcombat_fnc_in_engine_attack }, 30, 0.1] call BCT_waitUntil;
if (_l5Ready) then {
	doStop _l5;
	private _l5Dest = (getPosATL _l5) vectorAdd [14, -2, 0];
	_l5Dest set [2, 0];
	_l5 setVariable ["bcombat_owner_log", []];
	private _l5Start = getPosATL _l5;
	[[_l5, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_l5Dest, objNull, 2, createHashMap], _lEnemy, "request"]] call bcombat_fnc_task_set, "L5 the cover task should start"] call BCT_assertTrue;
	private _l5Ended = [{ !([_l5] call bcombat_fnc_has_task) }, 12, 0.1] call BCT_waitUntil;
	if ([_l5, "released", "", "cover travel", "attack"] call _logHas) then {
		[[_l5, "surfaced", "STOP", "cover travel", "attack"] call _logHas && { [_l5, "moving", "yielded"] call _logHas }
			&& { [_l5, "abandoned", "", "stopped by another order"] call _logHas }, format ["L5 the travel should find the mission's STOP, issue nothing and end (log=%1)", [_l5] call BCT_ownerEntries]] call BCT_assertTrue;
		[_l5Ended && { (_l5 distance2D _l5Start) < 4 } && { currentCommand _l5 in (["STOP"] + bcombat_engine_attack_commands) }, format ["L5 the soldier should keep the mission's STOP (moved %1 m, cmd=%2, log=%3)", (_l5 distance2D _l5Start) toFixed 1, currentCommand _l5, [_l5] call BCT_ownerEntries]] call BCT_assertTrue;
	} else {
		diag_log format ["[BCOMBAT_TEST] INFO L5 the cover move did not reach the travel (log=%1)", [_l5] call BCT_ownerEntries];
	};
	_l5 doFollow leader _l5;
} else {
	["L5 a subordinate should take an engine ATTACK again"] call BCT_fail;
};

// ============================================================================
// L6: no release in a player's squad, with the setting off, or in other combat modes
// ============================================================================
private _origPlayerLed = bcombat_fnc_is_player_led;
BCT_leasePlayerGrp = _pGrp;
bcombat_fnc_is_player_led = { params [["_u", objNull]]; !isNull _u && { group _u == BCT_leasePlayerGrp } };
private _pAttackers = [_pGrp, 1, 20] call _waitAttackers;
if (count _pAttackers >= 1) then {
	private _p = _pAttackers select 0;
	private _pReleased = true;
	isNil { _pReleased = [_p, "probe"] call bcombat_fnc_attack_release; };
	[!_pReleased && { [_p] call bcombat_fnc_in_engine_attack } && { unitCombatMode _p == "RED" }, format ["L6 a player's squad keeps its ATTACK (cmd=%1 mode=%2)", currentCommand _p, unitCombatMode _p]] call BCT_assertTrue;
} else {
	["L6 a subordinate of the player's squad should take an engine ATTACK"] call BCT_fail;
};
bcombat_fnc_is_player_led = _origPlayerLed;
BCT_leasePlayerGrp = nil;

private _offAttackers = [_lGrp, 1, 30] call _waitAttackers;
if (count _offAttackers >= 1) then {
	private _o = _offAttackers select 0;
	private _offReleased = true;
	bcombat_attack_release = false;
	isNil { _offReleased = [_o, "probe"] call bcombat_fnc_attack_release; };
	bcombat_attack_release = true;
	[!_offReleased && { [_o] call bcombat_fnc_in_engine_attack }, format ["L6 with the setting off nothing is released (cmd=%1)", currentCommand _o]] call BCT_assertTrue;
	private _whiteReleased = true;
	isNil {
		_o setUnitCombatMode "WHITE";
		_whiteReleased = [_o, "probe"] call bcombat_fnc_attack_release;
		_o setUnitCombatMode "RED";
	};
	[!_whiteReleased, "L6 nothing is released in a combat mode other than YELLOW or RED"] call BCT_assertTrue;

	// ============================================================================
	// L7: a unit combat mode the mission set stands after a release
	// ============================================================================
	// As in the cover travel, the soldier gets bCombat's doMove in the frame of the release, so he keeps a command (one
	// left with none takes the group's mode from the engine within two frames, whatever was restored).
	private _l7Wait = {
		params ["_u"];
		private _since = -1;
		[{
			if ([_u] call bcombat_fnc_in_engine_attack) then { if (_since < 0) then { _since = time; }; } else { _since = -1; };
			_since >= 0 && { time - _since >= 1 }
		}, 40, 0.1] call BCT_waitUntil
	};
	private _l7Modes = {
		params ["_u"];
		private _t = [];
		for "_f" from 1 to 3 do { [1] call _nextFrames; _t pushBack unitCombatMode _u; };
		sleep 2;
		_t pushBack unitCombatMode _u;
		_t
	};
	{
		_x params ["_case", "_before", "_after", "_want"];
		if ([_o] call _l7Wait) then {
			private _r = false;
			private _cmd = "";
			private _spot = (getPosATL _o) vectorAdd [[-8, 8] select (_forEachIndex mod 2), -3, 0];
			_spot set [2, 0];
			isNil {
				if (_before != "") then { _o setUnitCombatMode _before; };
				_cmd = currentCommand _o;
				_r = [_o, "probe"] call bcombat_fnc_attack_release;
				_o doMove _spot;
				if (_after != "") then { _o setUnitCombatMode _after; };
			};
			private _modes = [_o] call _l7Modes;
			[_r && { _modes isEqualTo [_want, _want, _want, _want] }, format ["L7 %1 (released=%2 from %3, modes=%4 cmd=%5)", _case, _r, _cmd, _modes, currentCommand _o]] call BCT_assertTrue;
			_o setUnitCombatMode "RED";
			_o doFollow leader _o;
		} else {
			diag_log format ["[BCOMBAT_TEST] INFO L7 no ATTACK for: %1", _case];
		};
	} forEach [
		["the mission's YELLOW should come back and stand", "YELLOW", "", "YELLOW"],
		["a mode the mission sets before the restore should stand", "", "GREEN", "GREEN"]
	];
} else {
	["L6 a subordinate should take an engine ATTACK again"] call BCT_fail;
};

{ [_x] call bcombat_fnc_task_clear; } forEach (units _lGrp + units _pGrp);
call _restoreAll;
