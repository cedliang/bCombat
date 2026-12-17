// Shared fixture for the posture choice of a cover hold (test_hold_posture, test_hold_posture_rules,
// test_hold_posture_unseen).
// The maintenance sweep is stubbed so that every decision is one atomic call made by the case, and the threat
// counts as fresh for two minutes so that no hold ends on its own while a case looks at it. BCT_holdEnd restores.
BCT_holdKeys = ["bcombat_fnc_maintenance_tick", "bcombat_allow_initiative", "bcombat_allow_grenades",
	"bcombat_allow_halt_cover", "bcombat_degradation_distance", "bcombat_cover_threat_lost_age", "bcombat_initiative_lull"];
BCT_holdSaved = BCT_holdKeys apply { missionNamespace getVariable _x };
bcombat_fnc_maintenance_tick = {};
bcombat_allow_initiative = false;
bcombat_allow_grenades = false;
bcombat_allow_halt_cover = false;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_cover_threat_lost_age = 120;
bcombat_initiative_lull = 4;

// [subject, leader, enemy, objects]. The subject kneels in bCombat's own stance (not a mission stance) and sees the
// enemy 60 m north in the open; its leader stands blind behind a wall. Then the barrier goes up 1.3 m in front of the
// subject and it takes bCombat's cover hold where it kneels, anchored to its pinned leader. _barrier: [class, height
// offset], or [] for none. Both hold fire until a case decides; both are invulnerable and the enemy is unarmed.
BCT_holdMake = {
	params ["_base", "_barrier"];
	private _grp = createGroup [west, true];
	private _ldr = _grp createUnit ["B_Soldier_F", _base vectorAdd [-5, -3, 0], [], 0, "NONE"];
	private _sub = _grp createUnit ["B_Soldier_F", _base, [], 0, "NONE"];
	_grp selectLeader _ldr;
	{
		_x allowDamage false;
		_x allowFleeing 0;
		_x disableAI "AUTOCOMBAT";
		_x setDir 0;
	} forEach [_ldr, _sub];
	{ _ldr disableAI _x; } forEach ["PATH", "FIREWEAPON", "TARGET", "AUTOTARGET", "FSM"];
	_grp setBehaviour "COMBAT";
	_grp setCombatMode "BLUE";
	// The leader sees nothing: what the group knows comes from the subject alone.
	private _blind = createVehicle ["Land_CncWall4_F", _base vectorAdd [-5, -1.7, 0], [], 0, "CAN_COLLIDE"];
	_blind setDir 0;
	_blind setPosATL (_base vectorAdd [-5, -1.7, 0]);
	private _enemy = [east, _base vectorAdd [0, 60, 0]] call BCT_spawnUnit;
	_enemy allowDamage false;
	removeAllWeapons _enemy;
	_enemy disableAI "ALL";
	_enemy setPosATL (_base vectorAdd [0, 60, 0]);
	{ [_x, 8] call BCT_waitUnitInit; } forEach [_ldr, _sub];
	// Stay put rather than walk to a formation slot while it looks.
	doStop _sub;
	_sub setUnitPosWeak "Middle";
	_sub setVariable ["bcombat_stance", "Middle"];
	[[{ stance _sub == "CROUCH" && { vectorMagnitude (velocity _sub) < 0.1 }
		&& { ([_sub, _enemy] call bcombat_fnc_get_target_knowledge) params ["_k", "_a"]; _k && { _a >= 0 } && { _a < 1.5 } } }, 20, 0.1] call BCT_waitUntil,
		"fixture: the kneeling subject should see the enemy in the open"] call BCT_assertTrue;
	private _objs = [_blind];
	if (_barrier isNotEqualTo []) then {
		private _o = createVehicle [_barrier select 0, _base vectorAdd [0, 1.3, 0], [], 0, "CAN_COLLIDE"];
		_o setDir 0;
		_o setPosATL (_base vectorAdd [0, 1.3, _barrier select 1]);
		_objs pushBack _o;
	};
	doStop _sub;
	[{ currentCommand _sub == "STOP" }, 2, 0.05] call BCT_waitUntil;
	isNil {
		[_sub, _ldr, getPosATL _sub, []] call bcombat_fnc_cover_claim_move;
		[_sub, "move", ["STOP", getPosATL _sub]] call bcombat_fnc_owner_note_issued;
		[_sub, time, time + 120, 5, _enemy] call bcombat_fnc_cover_hold_begin;
	};
	[[_sub, "move"] call bcombat_fnc_owner_holds, "fixture: the subject should hold cover"] call BCT_assertTrue;
	[_sub, _ldr, _enemy, _objs + [_ldr, _sub, _enemy, _grp]]
};

// A quiet spell: no shot, no incoming fire, no recent task or attempt, no suppression, a steady temperament.
BCT_holdQuiet = {
	params ["_u"];
	{ _u setVariable [_x, time - 60]; } forEach ["bcombat_fire_time", "bcombat_suppression_time", "bcombat_task_end_time"];
	_u setVariable ["bcombat_initiative", nil];
	_u setVariable ["bcombat_hold_look", nil];
	_u setVariable ["bcombat_suppression_level", 0];
	_u setVariable ["bcombat_disposition", 0.5];
};

// One atomic initiative opportunity for a holder, with the layer switched on and fire permitted.
BCT_holdTry = {
	params ["_u", "_enemy", ["_leaving", false]];
	private _res = "";
	isNil {
		(group _u) setCombatMode "YELLOW";
		_u setUnitCombatMode "YELLOW";
		bcombat_allow_initiative = true;
		_res = [_u, _enemy, [_u, "move"] call bcombat_fnc_owner_holds, _leaving] call bcombat_fnc_initiative_try;
		bcombat_allow_initiative = false;
	};
	_res
};

// For failure messages: the initiative gates a holder must pass, as [name, passes] pairs that fail.
BCT_holdGates = {
	params ["_u", "_enemy"];
	private _cmd = currentCommand _u;
	private _state = _u getVariable ["bcombat_initiative", [-1e6, 0, ""]];
	private _lull = [_u] call bcombat_fnc_initiative_lull;
	private _target = [_u, _enemy] call bcombat_fnc_initiative_target;
	([_u, _target] call bcombat_fnc_get_threat_anchor) params ["_hasAnchor", "_threatASL"];
	([
		["combat", behaviour _u == "COMBAT"],
		["task", !([_u] call bcombat_fnc_has_task)],
		["stopped", !([_u] call bcombat_fnc_is_stopped)],
		["busy", !([_u, true] call bcombat_fnc_is_command_busy)],
		["command " + _cmd, _cmd in ["", "ATTACK", "STOP"]],
		["still", vectorMagnitude (velocity _u) < 0.5],
		["scout", !([_u] call bcombat_fnc_scout_active)],
		["canFire", canFire _u],
		["detail", [_u] call bcombat_fnc_is_in_detail_range],
		["mayFire", [_u] call bcombat_fnc_may_open_fire],
		["features", (["FIREWEAPON", "TARGET", "AUTOTARGET"] findIf { !(_u checkAIFeature _x) }) < 0],
		["lof", !(_u getVariable ["bcombat_lof_blocked", false])],
		["lull", time - ([_u] call bcombat_fnc_initiative_last_activity) >= _lull],
		["backoff", time - (_state select 0) >= _lull * (1 + ((_state select 1) min 2))],
		["target", !isNull _target],
		["anchor", _hasAnchor]
	] select { !(_x select 1) }) apply { _x select 0 }
};

// The soldier's perceived situation, as the choice sees it.
BCT_holdSituation = {
	params ["_u", "_enemy"];
	([_u, _enemy] call bcombat_fnc_get_threat_anchor) params ["", "_threatASL"];
	[_u, _enemy, _threatASL, false] call bcombat_fnc_hold_situation
};

// Waits until the subject's last sighting of the enemy is _age seconds old. The engine keeps the sighting fresh, and
// its perceived position on the enemy, for some seconds after the last line of sight (VR, December 2026: 6.5 to
// 12.5 s behind a concrete wall; a teleport inside that time moved the perceived position in the same frame), so a
// move is unseen only after this. True on success.
BCT_holdWaitBlind = {
	params ["_u", "_enemy", ["_age", 2]];
	[{ time - ((_u targetKnowledge _enemy) select 2) >= _age }, 25, 0.1] call BCT_waitUntil
};

// Moves the enemy, unseen, 30 m east behind a wall of its own. Returns the wall.
BCT_holdHide = {
	params ["_base", "_enemy"];
	private _hide = createVehicle ["Land_CncWall4_F", _base vectorAdd [30, 57, 0], [], 0, "CAN_COLLIDE"];
	_hide setDir 0;
	_enemy setPosATL (_base vectorAdd [30, 60, 0]);
	_hide
};

BCT_holdEnd = {
	{ missionNamespace setVariable [_x, BCT_holdSaved select _forEachIndex]; } forEach BCT_holdKeys;
	bcombat_player_positions_until = -1;
	{ missionNamespace setVariable [_x, nil]; } forEach ["BCT_holdKeys", "BCT_holdSaved", "BCT_holdMake", "BCT_holdQuiet",
		"BCT_holdTry", "BCT_holdGates", "BCT_holdSituation", "BCT_holdWaitBlind", "BCT_holdHide", "BCT_holdEnd"];
};
