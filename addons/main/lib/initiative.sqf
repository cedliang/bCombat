// ----------------------------------------
// bCombat Library: initiative.sqf
// ----------------------------------------
// Initiative in lulls: a soldier who knows where the enemy is, but has had nothing to react to for a few
// seconds, takes ONE short action and hands back to the reactive loop. Actions are ordinary tasks at
// bcombat_task_prio_initiative (below every reactive trigger), issue one or two engine commands and last
// seconds. Their consequences (drawing fire, spotting the enemy) feed the existing reactions, so the
// layer needs no interrupt logic of its own.
//
// Actions:
//   fire      first choice. The enemy shows from the current stance or one step up (or its perceived
//             position does and a burst is allowed): a fire task. The firing peek takes the step, then the engine
//             engages or bcombat_fnc_suppress lays a burst
//   suppress  the perceived position is hidden but the muzzle line is open up to the enemy's own cover:
//             a fire task in suppressive mode. Scores higher when a squadmate is firing (emergent
//             covering fire) and for cautious soldiers
//   shift     a spot a few metres along the soldier's cover sees the perceived position: a short walk
//             there. Scores higher for bold soldiers. suppress and shift compete on score
//   handback  last resort, after an attempt that drew no contact: a RED group leader whose engine attack
//             stalled gets its target back (doTarget), so the engine's own ATTACK planning resumes
//
// A soldier whose engine ATTACK command has stalled (standing, not firing, for a whole lull) may still fire
// or lay a burst, but never shift or hand back: the engine keeps deciding where it goes.
//
// Timing comes from a per-soldier disposition seeded once, never from per-tick dice.

// Knowledge older than this is a memory, not a target.
bcombat_initiative_memory_seconds = 30;

// Boldness in [0, 1] from the mission's courage and general skills plus a stable random part.
// Published once so the soldier keeps its temperament across a locality change.
bcombat_fnc_initiative_disposition = {
	params [["_unit", objNull, [objNull]]];

	private _bold = _unit getVariable "bcombat_disposition";
	if (!isNil "_bold") exitWith { _bold };

	_bold = (((0.45 * (_unit skill "courage")) + (0.25 * (_unit skill "general")) + (0.30 * random 1)) max 0) min 1;
	_unit setVariable ["bcombat_disposition", _bold, true];
	_bold
};

// Seconds of quiet before the soldier acts: bcombat_initiative_lull for a steady soldier,
// half of it for the boldest, one and a half times it for the most cautious.
bcombat_fnc_initiative_lull = {
	params [["_unit", objNull, [objNull]]];
	bcombat_initiative_lull * (1.5 - ([_unit] call bcombat_fnc_initiative_disposition))
};

// Last moment the soldier had something to react to: its own shot, incoming fire, the end of a task.
bcombat_fnc_initiative_last_activity = {
	params [["_unit", objNull, [objNull]]];
	(_unit getVariable ["bcombat_fire_time", -1e6])
		max (_unit getVariable ["bcombat_suppression_time", -1e6])
		max (_unit getVariable ["bcombat_task_end_time", -1e6])
};

// True when a burst at the perceived position would leave the soldier's own side of the cover: the first
// hard surface on the line is near the enemy (its cover), not near the soldier. The engine's suppressFor
// fires nothing into a wall right in front of the shooter anyway, so this only saves a wasted task.
bcombat_fnc_initiative_burst_line_open = {
	params ["_unit", "_threatASL", "_enemy"];

	(bcombat_stance_heights get ([_unit] call bcombat_fnc_stance_get)) params ["_muzzleZ"];
	private _muzzleASL = (getPosASL _unit) vectorAdd [0, 0, _muzzleZ];
	([_threatASL, _muzzleASL, _unit, _enemy] call bcombat_fnc_hard_occlusion_hit) params ["_blocked", "_hitASL"];
	if (!_blocked) exitWith { true };
	private _dist = _muzzleASL distance _threatASL;
	(_hitASL distance _threatASL) <= 6 || { (_muzzleASL distance _hitASL) >= 0.7 * _dist }
};

// Shared guard for every initiative action. Returns the chosen target or objNull.
bcombat_fnc_initiative_target = {
	params ["_unit", "_enemy"];

	// The engine's own attack target is the soldier's current focus. Fall back to the nearest known enemy.
	private _target = getAttackTarget _unit;
	if (isNull _target || { !alive _target } || { !([_unit, _target] call bcombat_fnc_is_enemy) }) then { _target = _enemy; };
	if (isNull _target || { !alive _target } || { [_unit, _target] call bcombat_fnc_is_target_ignored }) exitWith { objNull };

	([_unit, _target] call bcombat_fnc_get_target_knowledge) params ["_known", "_age"];
	if (!_known || { _age < 0 } || { _age >= bcombat_initiative_memory_seconds }) exitWith { objNull };
	_target
};

// True when a burst at _target can fire at all: bcombat_fnc_suppress refuses any target but the assigned one
// while the soldier has an assignment.
bcombat_fnc_initiative_burst_allowed_at = {
	params ["_unit", "_target"];
	private _assigned = assignedTarget _unit;
	isNull _assigned || { _assigned == _target }
};

// True when the soldier may walk to a peek spot on its own initiative. Never while the engine's ATTACK steers
// it, bCombat already holds its movement (a cover hold or a scout), a mission order pins it, the mission or the
// user has switched cover off, or a formation slot leashes it (orders > formation > initiative).
bcombat_fnc_initiative_can_shift = {
	params [["_unit", objNull, [objNull]], ["_engineAttack", false, [false]]];

	!_engineAttack
		&& { [_unit, bcombat_task_prio_initiative, "move"] call bcombat_fnc_owner_may_act }
		&& { [_unit] call bcombat_fnc_initiative_shift_free }
};

// Also checked at launch, when the task itself occupies the movement slot.
bcombat_fnc_initiative_shift_free = {
	params ["_unit"];

	bcombat_allow_cover
		&& { _unit checkAIFeature "COVER" }
		&& { [_unit] call bcombat_fnc_can_reposition }
		&& { unitReady _unit }
		&& { !((((group _unit) call bcombat_fnc_group_get_waypoint) select 2) in ["HOLD", "GUARD", "SENTRY"]) }
		// Formation members follow their leader; the leader's own initiative moves the formation.
		&& { _unit == leader _unit || { _unit == formLeader _unit } || { !([_unit] call bcombat_fnc_in_formation) } }
};

// True when a stalled soldier may hand its target back to the engine: a group leader the mission lets attack
// (RED, attack enabled), whose movement bCombat does not hold (the engine's attack moves it), and not already in
// an engine ATTACK.
bcombat_fnc_initiative_can_handback = {
	params [["_unit", objNull, [objNull]], ["_engineAttack", false, [false]]];

	private _grp = group _unit;
	!_engineAttack
		&& { [_unit, bcombat_owner_prio_background, "move"] call bcombat_fnc_owner_may_act }
		&& { bcombat_allow_targeting }
		&& { _unit == leader _unit }
		&& { combatMode _grp == "RED" }
		&& { attackEnabled _grp }
		&& { _unit checkAIFeature "TARGET" }
		&& { _unit checkAIFeature "AUTOTARGET" }
		&& { [_unit] call bcombat_fnc_can_reposition }
		&& { !(((_grp call bcombat_fnc_group_get_waypoint) select 2) in ["HOLD", "GUARD", "SENTRY"]) }
};

bcombat_fnc_initiative_try = {
	params [["_unit", objNull, [objNull]], ["_enemy", objNull, [objNull]], ["_holdingCover", false, [false]]];

	if (!bcombat_allow_initiative || { !([_unit] call bcombat_fnc_is_ai_unit) }) exitWith { "" };

	// Busy or ordered: nothing to add. A bCombat cover hold is the one STOP the layer may act from, because
	// bCombat owns it. An engine ATTACK that left the soldier standing silent through a lull is a stall, not
	// an order: in team fights it is the commonest idle state (bench_lull).
	private _cmd = currentCommand _unit;
	private _engineAttack = [_unit] call bcombat_fnc_in_engine_attack;
	if (
		behaviour _unit != "COMBAT"
		|| { [_unit] call bcombat_fnc_has_task }
		|| { [_unit] call bcombat_fnc_is_stopped }
		|| { [_unit, true] call bcombat_fnc_is_command_busy }
		|| { !(_cmd == "" || { _engineAttack } || { _cmd == "STOP" && { _holdingCover } }) }
		|| { vectorMagnitude (velocity _unit) >= 0.5 }
		|| { [_unit] call bcombat_fnc_scout_active }
		|| { !canFire _unit }
		|| { !([_unit] call bcombat_fnc_is_in_detail_range) }
		// Every action aims to engage, so hold-fire, a FIREWEAPON lock or a line-of-fire inhibit means do nothing. So do
		// mission TARGET/AUTOTARGET locks: no bCombat task or stop (which own those flags) is running here.
		|| { !([_unit] call bcombat_fnc_may_open_fire) }
		|| { !(_unit checkAIFeature "FIREWEAPON") }
		|| { !(_unit checkAIFeature "TARGET") }
		|| { !(_unit checkAIFeature "AUTOTARGET") }
		|| { _unit getVariable ["bcombat_lof_blocked", false] }
		|| { (_unit ammo (currentWeapon _unit)) <= 0 }
	) exitWith { "" };

	private _bold = [_unit] call bcombat_fnc_initiative_disposition;
	private _level = _unit getVariable ["bcombat_suppression_level", 0];
	if (_level > 30 + 30 * _bold) exitWith { "" };

	// [last attempt time, attempts without contact, last action]. Each attempt that drew no contact
	// doubles, then triples, the wait before the next one (hysteresis).
	private _state = _unit getVariable ["bcombat_initiative", [-1e6, 0, ""]];
	_state params ["_lastTry", "_fails"];
	private _lastActivity = [_unit] call bcombat_fnc_initiative_last_activity;
	if (_fails > 0 && { (_unit getVariable ["bcombat_fire_time", -1e6]) max (_unit getVariable ["bcombat_suppression_time", -1e6]) > _lastTry }) then {
		_fails = 0;
	};
	private _lull = [_unit] call bcombat_fnc_initiative_lull;

	// Soldiers holding cover compare continuing, recovering and rising on one perceived situation
	// rather than waiting on the longer open-ground lull clock.
	if (_holdingCover) exitWith {
		private _sit = [_unit, _enemy] call bcombat_fnc_cover_hold_situation;
		([_unit, _sit] call bcombat_fnc_cover_hold_choice) params ["_winner", "_bestScore", "_options", "_terms"];
		if (bcombat_debug_enable) then {
			_unit setVariable ["bcombat_hold_decision", [time, _winner, _bestScore, _options, _terms]];
		};
		private _focus = _sit getOrDefault ["focus", objNull];
		private _focusASL = _sit getOrDefault ["focusASL", []];
		if (isNull _focus || { _focusASL isEqualTo [] }) exitWith { "" };

		if (_winner == "rise") exitWith {
			private _distH = _sit getOrDefault ["dist", 0];
			private _grpH = group _unit;
			private _allowBurst = bcombat_allow_suppressive_fire
				&& { currentWeapon _unit == primaryWeapon _unit }
				&& { _unit ammo (currentWeapon _unit) > 10 }
				&& { ({ _x == currentMagazine _unit } count (magazines _unit)) > 0 }
				&& { _distH > (bcombat_suppressive_fire_distance select 0) }
				&& { _distH < (bcombat_suppressive_fire_distance select 1) }
				&& { (_sit getOrDefault ["focusAge", 999]) < bcombat_target_memory_seconds }
				&& { [_unit, _focus] call bcombat_fnc_initiative_burst_allowed_at }
				&& { time - (_grpH getVariable ["bcombat_initiative_burst_time", -1e6]) > 4 };
			if ([_unit, "bcombat_fnc_task_fire", bcombat_task_prio_initiative, [_focus, 1, true, _allowBurst]] call bcombat_fnc_task_set) exitWith {
				_unit setVariable ["bcombat_initiative", [time, _fails + 1, "fire"]];
				"fire"
			};
			""
		};
		if (_winner == "continue") exitWith {
			if (
				time - (_unit getVariable ["bcombat_fire_time", -1e6]) >= 2.5
				&& { time - _lastTry >= 2.5 }
				&& { ([_unit, _focus, _focusASL] call bcombat_fnc_reacquired_target) select 0 }
				&& { [_unit, "bcombat_fnc_task_fire", bcombat_task_prio_initiative, [_focus, 1, false, false]] call bcombat_fnc_task_set }
			) exitWith {
				_unit setVariable ["bcombat_initiative", [time, _fails + 1, "fire"]];
				"fire"
			};
			""
		};
		// Recover won. Allow an ordinary suppressive burst only when recovered, past the lull,
		// not already inspected, and with an open burst line from the current posture.
		if (
			_level <= 25
			&& { (_sit getOrDefault ["sinceIncoming", 0]) >= 2.5 }
			&& { !(_sit getOrDefault ["alreadyInspected", false]) }
			&& { time - _lastActivity >= _lull }
			&& { time - _lastTry >= _lull * (1 + (_fails min 2)) }
		) then {
			private _distH = _sit getOrDefault ["dist", 0];
			private _grpH = group _unit;
			private _canBurstH = bcombat_allow_suppressive_fire
				&& { currentWeapon _unit == primaryWeapon _unit }
				&& { _unit ammo (currentWeapon _unit) > 10 }
				&& { ({ _x == currentMagazine _unit } count (magazines _unit)) > 0 }
				&& { _distH > (bcombat_suppressive_fire_distance select 0) }
				&& { _distH < (bcombat_suppressive_fire_distance select 1) }
				&& { (_sit getOrDefault ["focusAge", 999]) < bcombat_target_memory_seconds }
				&& { [_unit, _focus] call bcombat_fnc_initiative_burst_allowed_at }
				&& { time - (_grpH getVariable ["bcombat_initiative_burst_time", -1e6]) > 4 }
				&& { [_unit, _focusASL, _focus] call bcombat_fnc_initiative_burst_line_open };
			if (_canBurstH && { [_unit, "bcombat_fnc_task_fire", bcombat_task_prio_initiative, [_focus, 1, false, false]] call bcombat_fnc_task_set }) then {
				_grpH setVariable ["bcombat_initiative_burst_time", time];
				_unit setVariable ["bcombat_initiative", [time, _fails + 1, "suppress"]];
			};
		};
		if ([_unit] call bcombat_fnc_has_task) exitWith { "suppress" };
		""
	};

	if (time - _lastActivity < _lull || { time - _lastTry < _lull * (1 + (_fails min 2)) }) exitWith { "" };

	private _target = [_unit, _enemy] call bcombat_fnc_initiative_target;
	if (isNull _target) exitWith { "" };
	([_unit, _target] call bcombat_fnc_get_threat_anchor) params ["_hasAnchor", "_threatASL"];
	if (!_hasAnchor) exitWith { "" };
	private _dist = (getPosASL _unit) distance2D _threatASL;
	if (_dist < 8 || { _dist > ([_unit] call bcombat_fnc_weapon_max_range) }) exitWith { "" };

	_state = [time, _fails + 1, ""];
	_unit setVariable ["bcombat_initiative", _state];

	private _grp = group _unit;
	private _canBurst = bcombat_allow_suppressive_fire
		&& { currentWeapon _unit == primaryWeapon _unit }
		&& { _unit ammo (currentWeapon _unit) > 10 }
		// Keep the last magazine for direct fire.
		&& { ({ _x == currentMagazine _unit } count (magazines _unit)) > 0 }
		&& { _dist > (bcombat_suppressive_fire_distance select 0) }
		&& { _dist < (bcombat_suppressive_fire_distance select 1) }
		&& { (([_unit, _target] call bcombat_fnc_get_target_knowledge) select 1) < bcombat_target_memory_seconds }
		&& { [_unit, _target] call bcombat_fnc_initiative_burst_allowed_at }
		// One volunteered burst per group every few seconds, so a squad does not fire as one.
		&& { time - (_grp getVariable ["bcombat_initiative_burst_time", -1e6]) > 4 }
		&& { [_unit, _threatASL, _target] call bcombat_fnc_initiative_burst_line_open };

	// 1. Fire from here, at the current stance or a permitted higher posture. Hypothetical higher postures
	// test strictly against the perceived anchor _threatASL rather than the enemy's true aimPos.
	call {
		private _stance = [_unit] call bcombat_fnc_stance_get;
		private _stances = [_unit] call bcombat_fnc_permitted_fire_stances;
		private _baseASL = getPosASL _unit;
		private _idx = _stances findIf {
			(bcombat_stance_heights get _x) params ["_muzzleZ", "_eyeZ"];
			private _eyeASL = _baseASL vectorAdd [0, 0, _eyeZ];
			[_unit, _threatASL, _muzzleZ, _target, 2.5] call bcombat_fnc_muzzle_probe_clear
				&& {
					if (_x == _stance) then {
						(([_unit, _target, _threatASL] call bcombat_fnc_reacquired_target) select 0)
							|| { _canBurst && { ([_unit, "VIEW", _target] checkVisibility [_eyeASL, _threatASL]) > bcombat_visibility_threshold } }
					} else {
						([_unit, "VIEW", _target] checkVisibility [_eyeASL, _threatASL]) > bcombat_visibility_threshold
					}
				}
		};
		if (_idx >= 0) then {
			private _chosen = _stances select _idx;
			private _holdObs = _chosen != _stance;
			if ([_unit, "bcombat_fnc_task_fire", bcombat_task_prio_initiative, [_target, 1, _holdObs, _canBurst]] call bcombat_fnc_task_set) then {
				_state set [2, "fire"];
			};
		};
	};
	if ([_unit] call bcombat_fnc_has_task) exitWith { "fire" };

	// 2. Suppressive burst or 3. peek shift, whichever suits this soldier better (a utility score could absorb these).
	private _canMove = [_unit, _engineAttack] call bcombat_fnc_initiative_can_shift;

	private _buddyFiring = ((units _grp) findIf {
		_x != _unit && { alive _x } && { time - (_x getVariable ["bcombat_fire_time", -1e6]) < 5 }
	}) >= 0;
	private _burstScore = [-1, 1.5 + ([0, 1] select _buddyFiring) + 0.5 * (1 - _bold)] select _canBurst;
	private _shiftScore = [-1, 1.5 + _bold] select _canMove;

	if (_shiftScore > _burstScore) then {
		private _spot = [_unit, _threatASL, _target, 6] call bcombat_fnc_cover_find_peek_pos;
		if (
			_spot isNotEqualTo []
			&& { [_unit, "bcombat_fnc_task_peek", bcombat_task_prio_initiative, [_spot select 0, _target, _spot select 1, _threatASL]] call bcombat_fnc_task_set }
		) then {
			// Reserve the spot now, not when the task's script first runs, so a squadmate deciding in the same
			// maintenance sweep cannot pick it too. The task's cleanup releases it.
			[_unit, _spot select 0, 12] call bcombat_fnc_cover_blacklist_add;
			_state set [2, "shift"];
		};
	};
	if ([_unit] call bcombat_fnc_has_task) exitWith { "shift" };

	if (_burstScore > 0 && { [_unit, "bcombat_fnc_task_fire", bcombat_task_prio_initiative, [_target, 1]] call bcombat_fnc_task_set }) exitWith {
		_grp setVariable ["bcombat_initiative_burst_time", time];
		_state set [2, "suppress"];
		"suppress"
	};

	// 4. Hand the target back to the engine. Disabling TARGET for a cover sprint ends the engine's attack
	// plan and nothing revives it, so a leader in an engage-at-will group stays hidden for good. Only
	// after an attempt that drew no contact, and only where the mission lets the group attack. This bare
	// doTarget is issued outside a task, after asking the owner (addons/main/AGENTS.md invariant 4,
	// docs/command_ownership.md): it starts no bCombat movement and leaves nothing to restore.
	if (_fails >= 1 && { [_unit, _engineAttack] call bcombat_fnc_initiative_can_handback }
		&& { !([_unit, _target] call bcombat_fnc_is_target_ignored) }) exitWith {
		_unit doTarget _target;
		_state set [2, "handback"];
		[{ format ["initiative handback unit=%1 target=%2", _unit, _target] }, 6] call bcombat_fnc_debug;
		"handback"
	};

	""
};
