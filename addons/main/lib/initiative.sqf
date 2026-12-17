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
	params ["_unit", "_enemy", ["_raw", []]];

	// The engine's own attack target is the soldier's current focus. Fall back to the nearest known enemy.
	private _target = getAttackTarget _unit;
	if (isNull _target || { !alive _target } || { !([_unit, _target] call bcombat_fnc_is_enemy) }) then { _target = _enemy; };
	if (isNull _target || { !alive _target }) exitWith { objNull };

	_raw append (_unit targetKnowledge _target);
	if (_raw param [7, false]) exitWith { objNull };
	([_raw, time] call bcombat_fnc_knowledge_from_raw) params ["_known", "_age"];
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

// An obstructed view isn't an attempt. Back off only after the owner
// actually admitted a task. Never repeat a look on the same old sight.
bcombat_fnc_initiative_opening = {
	params ["_unit", "_target", "_raw", "_point", "_level", "_bold", "_fails"];
	if !([_unit, _target] call bcombat_fnc_may_raise_in_cover) exitWith { "" };
	if !([_unit, bcombat_task_prio_initiative, "fire"] call bcombat_fnc_owner_may_act) exitWith { "" };
	private _stance = [_unit] call bcombat_fnc_stance_get;
	private _last = _unit getVariable ["bcombat_initiative", []];
	if (_stance == "Up" || { (_last param [3, objNull]) == _target && { (_raw select 2) <= (_last select 0) } }) exitWith { "" };
	([_unit, _target, _raw, _point, _stance] call bcombat_fnc_cover_rises) params ["_view", "_age", "_rises", "_probes"];
	([_view, _level, _bold, _age, _rises] call bcombat_fnc_opening_choice) params ["_winner", "_options", "_price"];
	[{ format ["opening unit=%1 cmd=%2 focus=%3 assigned=%4 threat=%5 age=%6 view=%7 probes=%8 level=%9 scores=%10 choice=%11",
		_unit, currentCommand _unit, _target, assignedTarget _unit, ([_unit] call bcombat_fnc_cover_hold) param [6, objNull],
		_age, _view, _probes + 1, _level, _options, _winner] }, 7] call bcombat_fnc_debug;
	if !(_winner in ["Middle", "Up"]) exitWith { "" };
	private _plan = [_winner, _stance, _point, [_unit] call bcombat_fnc_order_snapshot, group _unit call bcombat_fnc_group_get_waypoint, _price];
	if !([_unit, "bcombat_fnc_task_fire", bcombat_task_prio_initiative, [_target, 1, _plan]] call bcombat_fnc_task_set) exitWith { "" };
	_unit setVariable ["bcombat_initiative", [time, _fails + 1, "fire", _target]];
	"fire"
};

bcombat_fnc_initiative_try = {
	if (canSuspend && { _this param [2, false] }) exitWith { [bcombat_fnc_initiative_try, _this] call CBA_fnc_directCall };
	params [["_unit", objNull, [objNull]], ["_enemy", objNull, [objNull]], ["_holdingCover", false, [false]]];

	if (!bcombat_allow_initiative || { !([_unit] call bcombat_fnc_is_ai_unit) }) exitWith { "" };

	// Busy or ordered: nothing to add. A bCombat cover hold is the one STOP the layer may act from, because
	// bCombat owns it. An engine ATTACK that left the soldier standing silent through a lull is a stall, not
	// an order: in team fights it is the commonest idle state (bench_lull).
	private _cmd = currentCommand _unit;
	private _engineAttack = _cmd == "ATTACK";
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

	// [last attempt time, attempts without contact, last action, optional look target]. Each attempt that drew no contact
	// doubles, then triples, the wait before the next one (hysteresis).
	private _state = _unit getVariable ["bcombat_initiative", [-1e6, 0, ""]];
	_state params ["_lastTry", "_fails"];
	private _lastActivity = [_unit] call bcombat_fnc_initiative_last_activity;
	if (_fails > 0 && { (_unit getVariable ["bcombat_fire_time", -1e6]) max (_unit getVariable ["bcombat_suppression_time", -1e6]) > _lastTry }) then {
		_fails = 0;
	};
	private _lull = [_unit] call bcombat_fnc_initiative_lull;
	if (time - _lastActivity < _lull || { time - _lastTry < _lull * (1 + (_fails min 2)) }) exitWith { "" };

	private _raw = [];
	private _target = [_unit, _enemy, _raw] call bcombat_fnc_initiative_target;
	if (isNull _target) exitWith { "" };
	private _knowledge = [_raw, time] call bcombat_fnc_knowledge_from_raw;
	([_unit, _knowledge] call bcombat_fnc_anchor_from_knowledge) params ["_hasAnchor", "_threatASL"];
	if (!_hasAnchor) exitWith { "" };
	private _dist = (getPosASL _unit) distance2D _threatASL;
	if (_dist < 8 || { _dist > ([_unit] call bcombat_fnc_weapon_max_range) }) exitWith { "" };

	// At a locally blocked muzzle the existing burst cannot clear
	// cover. A hold also precludes a shift and movement hand-back.
	if (_holdingCover && {
		private _height = (bcombat_stance_heights get ([_unit] call bcombat_fnc_stance_get)) select 0;
		!([_unit, _threatASL, _height, _target, bcombat_cover_opening_range] call bcombat_fnc_muzzle_probe_clear)
	}) exitWith {
		[_unit, _target, _raw, _threatASL, _level, _bold, _fails] call bcombat_fnc_initiative_opening
	};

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
		&& { (_knowledge select 1) < bcombat_target_memory_seconds }
		&& { [_unit, _target] call bcombat_fnc_initiative_burst_allowed_at }
		// One volunteered burst per group every few seconds, so a squad does not fire as one.
		&& { time - (_grp getVariable ["bcombat_initiative_burst_time", -1e6]) > 4 }
		&& { [_unit, _threatASL, _target] call bcombat_fnc_initiative_burst_line_open };

	// 1. Fire from here, at the current stance or one a firing peek would rise to. Worth a task only if the
	// enemy itself shows from that height, or the perceived position does and a burst may follow.
	call {
		private _stance = [_unit] call bcombat_fnc_stance_get;
		private _stances = [["Down", "Middle", "Up"], ["Middle", "Up"], ["Up"]] select (["Down", "Middle", "Up"] find _stance);
		// A mission stance order pins the soldier where it is.
		private _missionStance = toUpper (unitPos _unit);
		if (_holdingCover || { _missionStance != "AUTO" && { _missionStance != toUpper (_unit getVariable ["bcombat_stance", ""]) } }) then {
			_stances = [_stance];
		};
		private _baseASL = getPosASL _unit;
		private _idx = _stances findIf {
			(bcombat_stance_heights get _x) params ["_muzzleZ", "_eyeZ"];
			private _eyeASL = _baseASL vectorAdd [0, 0, _eyeZ];
			[_unit, _threatASL, _muzzleZ, _target, 2.5] call bcombat_fnc_muzzle_probe_clear
				&& {
					private _visible = if (_holdingCover) then {
						[_unit, _target] call bcombat_fnc_is_visible
					} else {
						([_unit, "VIEW", _target] checkVisibility [_eyeASL, aimPos _target]) > bcombat_visibility_threshold
					};
					_visible || { _canBurst && { ([_unit, "VIEW", _target] checkVisibility [_eyeASL, _threatASL]) > bcombat_visibility_threshold } }
				}
		};
		if (_idx >= 0 && { [_unit, "bcombat_fnc_task_fire", bcombat_task_prio_initiative, [_target, 1]] call bcombat_fnc_task_set }) then {
			_state set [2, "fire"];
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
