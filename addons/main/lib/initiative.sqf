// ----------------------------------------
// bCombat Library: initiative.sqf
// ----------------------------------------
// Voluntary actions share one comparison in voluntary.sqf.
// Here we test what the existing fire and peek tasks can deliver.
// Immediate responses can still preempt every volunteered task.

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

// Only consider movement where it could win. The walk costs at least
// as much as even a fully exposed rise. No current eye line, no useful
// ordinary rise and a live, unspent hold are necessary for this search.
bcombat_fnc_initiative_edge = {
	params ["_unit", "_target", "_point", "_hold"];
	if ([_unit, "edge", false] call bcombat_fnc_cover_field
		|| { !([_unit, _target, _hold] call bcombat_fnc_edge_permitted) }
		|| { [_unit] call bcombat_fnc_cover_stop_pending }
		|| { time + 4 >= (_hold select 4) }
		|| { (expectedDestination _unit) select 1 != "DoNotPlan" }
		|| { animationState _unit != "amovpknlmstpsraswrfldnon" }
		|| { _unit distance2D _point < bcombat_halt_min_distance }) exitWith { [] };
	private _spot = [_unit, _point, _target, 1.8 min (bcombat_cover_radius select 0), true] call bcombat_fnc_cover_find_peek_pos;
	if (_spot isEqualTo [] || { _unit distance2D (_spot select 0) > (bcombat_cover_radius select 0) }) exitWith { [] };
	private _area = [_unit, "hold"] call bcombat_fnc_leash_area;
	if (_area isEqualTo [] || { !(_unit inArea _area) } || { !((_spot select 0) inArea _area) }) exitWith { [] };
	_spot
};

// An obstructed view isn't an attempt. Back off only after the owner
// actually admitted a task. Never repeat a look on the same old sight.
bcombat_fnc_initiative_opening = {
	params ["_unit", "_target", "_raw", "_point", "_level", "_bold", "_fails", ["_trigger", "initiative"], ["_decision", createHashMap]];
	private _pressed = _trigger == "pressed";
	if !([_unit, _target] call bcombat_fnc_may_raise_in_cover) exitWith { "" };
	if !([_unit, bcombat_task_prio_initiative, "fire"] call bcombat_fnc_owner_may_act) exitWith { "" };
	// A lean still being restored keeps the body (lib/lean.sqf).
	if ((_unit getVariable ["bcombat_lean", []]) isNotEqualTo []) exitWith { "" };
	private _stance = [_unit] call bcombat_fnc_stance_get;
	private _looks = [_unit, "looks", []] call bcombat_fnc_cover_field;
	private _spent = _stance == "Up" || { _looks findIf { _x select 0 == _target && { (_raw select 2) <= (_x select 1) } } >= 0 };
	if (_spent) exitWith { "" };
	([_unit, _target, _raw, _point, _stance] call bcombat_fnc_cover_rises) params ["_view", "_age", "_rises", "_probes"];
	private _hold = [_unit] call bcombat_fnc_cover_hold;
	private _spot = [];
	if (!_view && { _rises isEqualTo [] } && { _stance == "Middle" } && { _age >= 0 }
		&& { !_pressed } && { ([_view, _level, _bold, _age, [], true] call bcombat_fnc_opening_choice) select 0 == "edge" }) then {
		_spot = [_unit, _target, _point, _hold] call bcombat_fnc_initiative_edge;
	};
	([_view, _level, _bold, _age, _rises, _spot isNotEqualTo [], [_unit,_target] call bcombat_fnc_position_check, _pressed] call bcombat_fnc_opening_choice) params ["_winner", "_options"];
	if ("options" in _decision) exitWith {
		(_decision get "options") append (_options select [2]);
		_decision set ["edge",_spot];
		""
	};
	[_unit,_target,_point,_stance,_fails,_trigger,_winner,_spot] call bcombat_fnc_opening_commit
};

bcombat_fnc_opening_commit = {
	params ["_unit","_target","_point","_stance","_fails","_trigger","_winner","_spot"];
	if (_winner == "edge") exitWith {
		private _pos = _spot select 0;
		private _edge = createHashMapFromArray [
			["incoming", _unit getVariable ["bcombat_suppression_time", -1e6]],
			["start", getPosATL _unit], ["waypoint", group _unit call bcombat_fnc_group_get_waypoint]
		];
		if !([_unit, "bcombat_fnc_task_peek", bcombat_task_prio_initiative, [_pos, _target, "Middle", _point, [], false, _edge]] call bcombat_fnc_task_set) exitWith { "" };
		// Keep the original reservation. The task owns only the extra footprint.
		[_unit, _pos, 6, true] call bcombat_fnc_cover_blacklist_add;
		[_unit, "edge", "requested", "none", "blocked view", _trigger] call bcombat_fnc_owner_log;
		_unit setVariable ["bcombat_initiative", [time, _fails + 1, "shift"]];
		"shift"
	};
	if !(_winner in ["Middle", "Up"] || { [_winner] call bcombat_fnc_lean_is_pose }) exitWith { "" };
	private _plan = [_winner, _stance, _point, _trigger];
	if !([_unit, "bcombat_fnc_task_fire", bcombat_task_prio_initiative, [_target, 1, _plan]] call bcombat_fnc_task_set) exitWith { "" };
	_unit setVariable ["bcombat_initiative", [time, _fails + 1, "fire"]];
	"fire"
};

// Experimental: Fight From Cover. Steady fire never gives the quiet that a rise otherwise waits for, so a soldier who
// holds cover blind lies there while the fight is lost. With the setting on, the rise is also compared while rounds are
// still coming in, with the pressure as its cost (bcombat_fnc_recover_value). Heavy fire and a recent hit keep him
// down, and he stays down for a few seconds every time he has come down.
bcombat_hold_fight_level = 60;
bcombat_hold_fight_hit = 5;
bcombat_hold_fight_rest = [1, 4];

// True when _unit, holding cover under fire, may weigh a rise now although there has been no lull.
bcombat_fnc_hold_fight_due = {
	params ["_unit"];
	if (!bcombat_allow_hold_fight || { currentCommand _unit != "STOP" }) exitWith { false };
	private _bold = [_unit] call bcombat_fnc_initiative_disposition;
	time - (_unit getVariable ["bcombat_suppression_time", -1e6]) < ([_unit] call bcombat_fnc_initiative_lull)
		&& { (_unit getVariable ["bcombat_suppression_level", 0]) <= bcombat_hold_fight_level }
		&& { time - (_unit getVariable ["bcombat_last_hit", -1e6]) >= bcombat_hold_fight_hit }
		&& { time - (_unit getVariable ["bcombat_hold_fight_down", -1e6]) >= linearConversion ([1, 0, _bold] + bcombat_hold_fight_rest) }
};

// Once a second while he is suppressed: the maintenance pass comes round too seldom for a gap between two bursts.
bcombat_fnc_hold_fight_step = {
	params ["_unit"];
	if (!bcombat_allow_hold_fight || { [_unit] call bcombat_fnc_has_task } || { !([_unit, "move"] call bcombat_fnc_owner_holds) }
		|| { !([_unit] call bcombat_fnc_hold_fight_due) }) exitWith { "" };
	[_unit, _unit findNearestEnemy _unit, true] call bcombat_fnc_initiative_try
};

// A soldier who fires from one knee over cover that would hide him prone is up for this burst, like one who rose to it:
// the next near round does not put him flat before he is done. True when the caller should note him as raised.
bcombat_fnc_hold_fight_keeps = {
	params ["_unit", "_enemy", "_stance", "_point"];
	bcombat_allow_hold_fight && { _stance == "Middle" }
		&& { [_unit, _enemy, false] call bcombat_fnc_may_raise_in_cover }
		&& { !([_unit, _point, (bcombat_stance_heights get "Down") select 0, _enemy, 2.5] call bcombat_fnc_muzzle_probe_clear) }
		&& { ([_unit, "VIEW", _enemy] checkVisibility [(getPosASL _unit) vectorAdd [0, 0, (bcombat_stance_heights get "Middle") select 1], _point]) > bcombat_visibility_threshold }
};

// The same comparison decides whether he comes down: a kneeling holder with a shot over his cover stays up while the shot
// is worth more than the screen lying down would add, for bcombat_hold_fight_up seconds at a stretch, then rests.
// stance_set asks only where it would lay him flat. True when he stays on one knee.
bcombat_hold_fight_up = 8;
bcombat_fnc_hold_fight_stays = {
	params ["_unit"];
	if (!bcombat_allow_hold_fight || { stance _unit != "CROUCH" } || { !([_unit, "move"] call bcombat_fnc_owner_holds) }
		|| { !([_unit] call bcombat_fnc_hold_fight_due) }) exitWith { false };
	private _assigned = assignedTarget _unit;
	private _raw = [];
	private _enemy = [_unit, [_assigned, _unit findNearestEnemy _unit] select (isNull _assigned), _raw] call bcombat_fnc_initiative_target;
	if (isNull _enemy) exitWith { false };
	private _age = [_unit, _raw] call bcombat_fnc_opening_age;
	([_unit, [_raw, time] call bcombat_fnc_knowledge_from_raw] call bcombat_fnc_anchor_from_knowledge) params ["_known", "_point"];
	if (_age < 0 || { !_known } || { !([_unit, _enemy, "Middle", _point] call bcombat_fnc_hold_fight_keeps) }) exitWith { false };
	private _screen = {
		private _hits = [_unit, _enemy, _point, _this] call bcombat_fnc_torso_screen_hits;
		if (count _hits < 3) exitWith { -1 };
		{ _x > 0 && { _x <= bcombat_cover_opening_range } } count _hits
	};
	private _drop = ((bcombat_stance_heights get "Down") select 1) - ((bcombat_stance_heights get "Middle") select 1);
	private _rises = [["Middle", _drop call _screen, 0 call _screen]];
	if ((([false, _unit getVariable ["bcombat_suppression_level", 0], [_unit] call bcombat_fnc_initiative_disposition, _age, _rises,
		false, false, true] call bcombat_fnc_opening_choice) select 0) != "Middle") exitWith { false };
	(_unit getVariable ["bcombat_hold_fight_stay", [-1e6, -1e6]]) params ["_since", "_last"];
	if (time - _last > 3) then { _since = time; };
	_unit setVariable ["bcombat_hold_fight_stay", [_since, time]];
	if (time - _since < bcombat_hold_fight_up) exitWith { true };
	_unit setVariable ["bcombat_hold_fight_down", time];
	false
};

// _struck: the holder's own round has just stopped in his cover (bcombat_fnc_lean_struck). That is something to
// react to, so no lull is awaited, but only the look over or round his cover is considered.
bcombat_fnc_initiative_offer = {
	params ["_s","_struck","_sweep"];
	private _unit = _s get "unit";
	private _holdingCover = _s get "held";
	private _target = _s get "target";
	private _raw = _s get "raw";
	private _threatASL = _s get "point";
	private _dist = _s get "distance";
	private _options = _s get "options";
	private _stance = [_unit] call bcombat_fnc_stance_get;
	_s set ["stance",_stance];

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

	private _bold = _s get "bold";
	private _level = _s get "level";
	private _pressed = _holdingCover && { !_struck } && { [_unit] call bcombat_fnc_hold_fight_due };
	if (_level > 30 + 30 * _bold && { !_pressed }) exitWith { "" };

	// [last attempt time, attempts without contact, last action]. Each attempt that drew no contact
	// doubles, then triples, the wait before the next one (hysteresis).
	private _state = _unit getVariable ["bcombat_initiative", [-1e6, 0, ""]];
	_state params ["_lastTry", "_fails"];
	private _lastActivity = [_unit] call bcombat_fnc_initiative_last_activity;
	if (_fails > 0 && { (_unit getVariable ["bcombat_fire_time", -1e6]) max (_unit getVariable ["bcombat_suppression_time", -1e6]) > _lastTry }) then {
		_fails = 0;
	};
	private _lull = [_unit] call bcombat_fnc_initiative_lull;
	private _ordinary = !_pressed && { _struck || { time - _lastActivity >= _lull && { time - _lastTry >= _lull * (1 + (_fails min 2)) } } };
	// A fresh landing can go blind before the ordinary lull expires.
	// Stagger these checks and give actual shots and danger precedence.
	private _episode = if (_holdingCover && { !_struck && { _cmd == "STOP" } }) then {
		[_unit, "episode", createHashMap] call bcombat_fnc_cover_field
	} else { createHashMap };
	private _review = time >= (_episode getOrDefault ["next", 1e10])
		&& { time - (_unit getVariable ["bcombat_fire_time", -1e6]) >= 2 }
		&& { time - (_unit getVariable ["bcombat_suppression_time", -1e6]) >= 2 };
	_s set ["fails",_fails];
	private _working = _s get "working";
	private _seen = _s get "seen";
	if (_sweep && { !_holdingCover } && { !_working }) then { [_s] call bcombat_fnc_voluntary_free; };
	if (_pressed) then {
		_s set ["trigger", "pressed"];
		(_options select 1) set [1, [_level, _bold, true] call bcombat_fnc_recover_value];
	};
	if (!_ordinary && { !_review } && { !_pressed }) exitWith {};
	if (_review && { _dist >= bcombat_halt_min_distance && { _seen >= 0 } }
		&& { [_unit,_target,_episode] call bcombat_fnc_position_permitted }) then {
		if (_working) then {
			if (bcombat_position_memory) then { _episode set ["view",[_target,getPosATL _unit,_stance,time,_threatASL]]; };
		} else {
			_s set ["episode",_episode];
		};
	};
	// An obstructed holder can compare a rise with moving. Don't
	// convert the projected opening into a direct fire task.
	private _height = (bcombat_stance_heights get _stance) select 0;
	private _blocked = _holdingCover && { !([_unit,_threatASL,_height,_target,bcombat_cover_opening_range] call bcombat_fnc_muzzle_probe_clear) };
	if (_blocked) then {
		[_unit,_target,_raw,_threatASL,_level,_bold,_fails,_s get "trigger",_s] call bcombat_fnc_initiative_opening;
	};
	if (_struck || { _blocked } || { !_ordinary }) exitWith {};
	if !([_unit,bcombat_task_prio_initiative,"fire"] call bcombat_fnc_owner_may_act) exitWith {};
	private _grp = group _unit;
	private _canBurst = [_unit, _target, _threatASL, _s get "age"] call bcombat_fnc_voluntary_burst_allowed;

	// Test the perceived point only. The fire executor must perform
	// its normal visibility, safety and permission checks afterwards.
	private _stances = [_stance];
	if (!_holdingCover) then {
		{
			if ((["Down","Middle","Up"] find (_x select 0)) > (["Down","Middle","Up"] find _stance)) then {
				_stances pushBack (_x select 0);
			};
		} forEach ([_unit] call bcombat_fnc_cover_peek_stances);
	};
	private _base = _s get "from";
	private _idx = _stances findIf {
		(bcombat_stance_heights get _x) params ["_muzzleZ","_eyeZ"];
		[_unit,_threatASL,_muzzleZ,_target,2.5] call bcombat_fnc_muzzle_probe_clear
			&& { ([_unit,"VIEW",_target] checkVisibility [_base vectorAdd [0,0,_eyeZ],_threatASL]) > bcombat_visibility_threshold }
	};
	if (_idx >= 0 && { _working || { !_canBurst && { !_holdingCover && { _seen >= 0 } } } }) then {
		_options pushBack ["fire", [16 - 2 * _idx,26] select _working];
	} else {
		if (_canBurst) then {
			private _buddy = (units _grp) findIf { _x != _unit && { alive _x } && { time - (_x getVariable ["bcombat_fire_time",-1e6]) < 5 } } >= 0;
			_options pushBack ["suppress", 7 + ([0,4] select _buddy) + 2 * (1 - _bold)];
		};
		if ([_unit,_engineAttack] call bcombat_fnc_initiative_can_shift && { bcombat_cover_radius select 0 > 0 }) then {
			private _spot = [_unit,_threatASL,_target,6 min (bcombat_cover_radius select 0)] call bcombat_fnc_cover_find_peek_pos;
			if (_spot isNotEqualTo []) then {
				// An exposed step costs the same per metre as a longer
				// crossing, plus the body screen given up at its end.
				private _to = AGLToASL (_spot select 0);
				private _exposed = ([_base,_to,_threatASL,_unit,_target,true] call bcombat_fnc_cover_path_term) select 1;
				private _screen = ([_to,0.6,_threatASL,_unit,_target] call bcombat_fnc_close_cover_probe) select 0;
				private _cost = 0.45 * (_base distance2D _to) + (1.1 + 0.015 * _level) * _exposed + ([4,0] select _screen);
				_options pushBack ["shift",9 + 3 * _bold - _cost,_spot];
			};
		};
		if (_fails >= 1 && { [_unit,_engineAttack] call bcombat_fnc_initiative_can_handback }
			&& { !([_unit,_target] call bcombat_fnc_is_target_ignored) }) then {
			_options pushBack ["handback",4];
		};
		_s set ["fruitless",!_holdingCover];
	};
};
