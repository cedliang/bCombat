// ----------------------------------------
// bCombat Long Strides
// ----------------------------------------
// In COMBAT Arma plans a squad's route one short trip at a time, from cover to cover, and the soldier waits at the end of
// each. A path planned while he reads AWARE runs on to the waypoint or his slot, and he keeps walking it back in COMBAT.
// So a soldier who has stopped on the squad's route reads AWARE until his next path arrives, usually about 0.25 s.
//
// He gets no order. The group's waypoint stays the only destination, so an edit, a deletion or a personal order needs
// nothing from us. Only his behaviour is borrowed, and every exit gives it back.
//
// "behaviour unit" is the stronger of two things: what somebody ordered ("combatBehaviour unit") and Arma's own alarm for
// the squad ("combatBehaviour group"), which lapses by itself after a quiet spell. Only an order can be borrowed. Giving
// COMBAT back to a soldier who was never ordered it would keep him there after the alarm.
//
// Under the alarm he reads COMBAT whatever he was ordered, because AUTOCOMBAT lifts him to it. With the experimental
// setting a stopped leader also switches AUTOCOMBAT off for the same moment, so his order shows and the path comes out
// long. AUTOCOMBAT is a lock a mission may set: it is touched only while it is on, through save_ai_state, and given back
// at the end of the moment, at the first incoming round or hit, or by whichever machine owns him next.

// Seconds to wait for a path before giving his behaviour back anyway.
bcombat_stride_window = 1;
// Under the alarm the path comes on the next frame or not at all, so AUTOCOMBAT is back after this many seconds and at
// least three frames. A mission that switches it off in between cannot be told apart from us, so keep this short.
bcombat_stride_alarm_window = 0.25;
// Under the alarm: seconds without an incoming round, a hit or a sighting of his own before a leader may plan.
bcombat_stride_alarm_quiet = 5;
// Under the alarm: metres a leader may be ahead of his followers' centre, along the route, and still plan. One stride can
// carry him about 90 m, so this bounds where it starts, not how far ahead he ends.
bcombat_stride_alarm_lead = 25;
// Under the alarm: times a leader may plan from one spot. After that he waits for Arma to move him.
bcombat_stride_alarm_tries = 3;

// How far a leader is ahead of the centre of his living followers on the way to _goal, in metres. He knows where his own
// men are. A leader with nobody left to follow him is out on his own.
bcombat_fnc_stride_lead = {
	params ["_unit", "_goal"];
	private _mates = (units _unit) select { _x != _unit && { alive _x } };
	if (_mates isEqualTo []) exitWith { 1e6 };
	private _centre = [0, 0, 0];
	{ _centre = _centre vectorAdd (getPosATL _x) } forEach _mates;
	((_centre vectorMultiply (1 / count _mates)) distance2D _goal) - (_unit distance2D _goal)
};

// Seconds since a pass first found him free on this spot. One that finds him more than a metre away starts over.
// The decision log keeps its own record (_var), so asking why he may not plan never moves the start of his pause.
bcombat_fnc_stride_stood = {
	params ["_unit", ["_var", "bcombat_stride_stood"]];
	private _stood = _unit getVariable [_var, []];
	if (_stood isEqualTo [] || { _unit distance2D (_stood select 1) > 1 }) then {
		// The last entry counts what stride_try has already tried from this spot under the alarm.
		_stood = [time, getPosATL _unit, 0];
		_unit setVariable [_var, _stood];
	};
	time - (_stood select 0)
};

// Under the alarm the soldier must have had a quiet moment by what he perceived himself: no round past him, no hit and
// no enemy in his own sight for bcombat_stride_alarm_quiet seconds, and suppression that has nearly worn off.
bcombat_fnc_stride_alarm_quiet = {
	params ["_unit"];
	private _since = time - bcombat_stride_alarm_quiet;
	(_unit getVariable ["bcombat_suppression_time", -1e6]) < _since
		&& { (_unit getVariable ["bcombat_last_hit", -1e6]) < _since }
		&& { (_unit getVariable ["bcombat_suppression_level", 0]) <= 10 }
		&& { (_unit targets [true, 800]) findIf {
			((_unit targetKnowledge _x) params ["", "_personal", "_seen"]);
			_personal && { _seen > _since }
		} < 0 }
};

// A soldier standing still on the squad's live MOVE route, free of tasks, holds, orders and an engagement.
bcombat_fnc_can_stride = {
	params [["_unit", objNull, [objNull]]];

	if (!bcombat_allow_long_strides || { isNull _unit }) exitWith { false };
	private _alarm = combatBehaviour group _unit == "COMBAT";
	private _order = combatBehaviour _unit;
	if (currentCommand _unit != "MOVE"
		|| { vectorMagnitude velocity _unit > 0.3 }
		// Without the alarm only an order of COMBAT holds him there. Under it, an order of COMBAT or AWARE does.
		|| { _order != "COMBAT" && { !_alarm || { _order != "AWARE" } } }
		|| { _alarm && { !bcombat_allow_alarm_strides } } || { !local group _unit }
		|| { !(_unit checkAIFeature "AUTOCOMBAT") } || { getForcedSpeed _unit >= 0 }
		|| { (_unit getVariable ["bcombat_suppression_level", 0]) > 25 }
		|| { !isNil { _unit getVariable "bcombat_stride" } }) exitWith { false };

	((group _unit) call bcombat_fnc_group_get_waypoint) params ["_goal", "", "_type"];
	if (_type != "MOVE") exitWith { false };
	(expectedDestination _unit) params [["_plan", []], ["_mode", ""]];
	if (count _plan < 2) exitWith { false };
	private _leads = _unit == leader _unit;
	// Under the alarm followers keep Arma's own trips from cover to cover. Only the leader's long stops are cut short.
	if (_alarm && { !_leads }) exitWith { false };
	// A follower in his slot has nothing to plan. A plan to anywhere but the live waypoint is somebody else's order.
	private _travels = if (_mode == "FORMATION PLANNED") then {
		!_leads && { _unit distance2D _plan > 3 }
	} else {
		_mode == "LEADER PLANNED" && { _plan distance2D _goal < 3 }
	};

	_travels
		// Under the alarm a leader who is well ahead lets his squad come up first.
		&& { !_alarm || { ([_unit, _goal] call bcombat_fnc_stride_lead) <= bcombat_stride_alarm_lead } }
		&& { [_unit] call bcombat_fnc_is_ai_unit } && { !([_unit] call bcombat_fnc_is_player_led) }
		&& { [_unit] call bcombat_fnc_can_reposition }
		&& { [_unit, bcombat_owner_prio_background, "move"] call bcombat_fnc_owner_may_act }
		// Under the alarm only a target he has just seen, or whose perceived position he can see, holds him.
		&& { !([_unit, _alarm] call bcombat_fnc_formation_engaged) }
		// The squad catches up during the leader's stops. Leave them to Arma and only cut the long ones short.
		&& { !_leads || { ([_unit] call bcombat_fnc_stride_stood) >= ([bcombat_stride_leader_pause, bcombat_stride_alarm_pause] select _alarm) } }
		&& { !_alarm || { ((_unit getVariable "bcombat_stride_stood") select 2) < bcombat_stride_alarm_tries
			&& { [_unit] call bcombat_fnc_stride_alarm_quiet } } }
		// An order for the whole squad can land while he plans. One squadmate has to stay in COMBAT to show it. Under
		// the alarm an order of AWARE is not borrowed, so nothing needs showing.
		&& { _order != "COMBAT" || { (units _unit) findIf {
			_x != _unit && { alive _x } && { combatBehaviour _x == "COMBAT" } && { isNil { _x getVariable "bcombat_stride" } }
		} >= 0 } }
};

// The first reason a leader under the alarm may not plan, in can_stride's order, or "other". For the decision log
// and tests only: can_stride stays the source of truth.
bcombat_fnc_stride_alarm_refusal = {
	params ["_unit"];
	((group _unit) call bcombat_fnc_group_get_waypoint) params ["_goal", "", "_type"];
	(expectedDestination _unit) params [["_plan", []], ["_mode", ""]];
	call {
		if (currentCommand _unit != "MOVE") exitWith { "command" };
		if (vectorMagnitude velocity _unit > 0.3) exitWith { "walking" };
		if !(combatBehaviour _unit in ["AWARE", "COMBAT"]) exitWith { "order" };
		if !(_unit checkAIFeature "AUTOCOMBAT") exitWith { "autocombat" };
		if (getForcedSpeed _unit >= 0) exitWith { "speed" };
		if ((_unit getVariable ["bcombat_suppression_level", 0]) > 25) exitWith { "suppression" };
		if (_type != "MOVE") exitWith { "waypoint " + _type };
		if (count _plan < 2 || { _mode != "LEADER PLANNED" } || { _plan distance2D _goal >= 3 }) exitWith { "plan " + _mode };
		if (([_unit, _goal] call bcombat_fnc_stride_lead) > bcombat_stride_alarm_lead) exitWith { "lead" };
		if !([_unit] call bcombat_fnc_can_reposition) exitWith { "reposition" };
		if !([_unit, bcombat_owner_prio_background, "move"] call bcombat_fnc_owner_may_act) exitWith { "task" };
		if ([_unit, true] call bcombat_fnc_formation_engaged) exitWith {
			call {
				if (time - (_unit getVariable ["bcombat_fire_time", -1e6]) <= 3) exitWith { "engaged fired" };
				if !([_unit, bcombat_owner_prio_background, "fire"] call bcombat_fnc_owner_may_act) exitWith { "engaged firing" };
				if (!isNull assignedTarget _unit && { [_unit, assignedTarget _unit, true] call bcombat_fnc_target_holds }) exitWith { "engaged assigned" };
				"engaged attack"
			}
		};
		if (([_unit] call bcombat_fnc_stride_stood) < bcombat_stride_alarm_pause) exitWith { "pause" };
		if (((_unit getVariable "bcombat_stride_stood") select 2) >= bcombat_stride_alarm_tries) exitWith { "tries" };
		if !([_unit] call bcombat_fnc_stride_alarm_quiet) exitWith {
			private _since = time - bcombat_stride_alarm_quiet;
			call {
				if ((_unit getVariable ["bcombat_suppression_time", -1e6]) >= _since) exitWith { "quiet round" };
				if ((_unit getVariable ["bcombat_last_hit", -1e6]) >= _since) exitWith { "quiet hit" };
				if ((_unit getVariable ["bcombat_suppression_level", 0]) > 10) exitWith { "quiet suppression" };
				"quiet sighting"
			}
		};
		"other"
	}
};

// Once per long stand of a leader under the alarm, the decision log says why he may not plan. The stand is timed on
// a record of its own, so asking never moves the start of his pause.
bcombat_fnc_stride_note_refusal = {
	params ["_unit"];
	if (!bcombat_allow_long_strides || { !bcombat_allow_alarm_strides } || { combatBehaviour group _unit != "COMBAT" }
		|| { _unit != leader _unit } || { !local group _unit } || { currentCommand _unit != "MOVE" }
		|| { vectorMagnitude velocity _unit > 0.3 } || { !isNil { _unit getVariable "bcombat_stride" } }
		|| { !([_unit] call bcombat_fnc_is_ai_unit) } || { [_unit] call bcombat_fnc_is_player_led }
		|| { ([_unit, "bcombat_stride_still"] call bcombat_fnc_stride_stood) < bcombat_stride_alarm_pause }) exitWith {};
	private _stand = (_unit getVariable "bcombat_stride_still") select 0;
	if ((_unit getVariable ["bcombat_stride_refused", -1]) == _stand) exitWith {};
	_unit setVariable ["bcombat_stride_refused", _stand];
	[_unit, "stride", "refused", "", [_unit] call bcombat_fnc_stride_alarm_refusal, "alarm"] call bcombat_fnc_owner_log;
};

bcombat_fnc_stride_try = {
	if (canSuspend) exitWith { [bcombat_fnc_stride_try, _this] call CBA_fnc_directCall };
	params ["_unit"];
	if !([_unit] call bcombat_fnc_can_stride) exitWith { [_unit] call bcombat_fnc_stride_note_refusal; false };

	private _alarm = combatBehaviour group _unit == "COMBAT";
	private _borrow = combatBehaviour _unit == "COMBAT";
	private _handler = _unit addEventHandler ["PathCalculated", {
		private _stride = (_this select 0) getVariable "bcombat_stride";
		if (!isNil "_stride") then { _stride set [2, true] };
	}];
	// [deadline, handler, path seen, AUTOCOMBAT switched off, AWARE borrowed, first frame it may run out]
	private _window = [bcombat_stride_window, bcombat_stride_alarm_window] select _alarm;
	private _stride = [time + _window, _handler, false, _alarm, _borrow, diag_frameNo + 3];
	_unit setVariable ["bcombat_stride", _stride];
	if (_alarm) then {
		// Whatever comes of it, another try from this spot waits for a whole new pause.
		_unit setVariable ["bcombat_stride_stood", [time, getPosATL _unit, ((_unit getVariable "bcombat_stride_stood") select 2) + 1]];
		[_unit, "bcombat_stride_ai_state", ["AUTOCOMBAT"]] call bcombat_fnc_save_ai_state;
		// The reason also says which target Arma still kept for him: these no longer hold a leader under the alarm.
		private _held = [["", " assigned"] select !isNull assignedTarget _unit, " attack"] select !isNull getAttackTarget _unit;
		[_unit, "stride", "planning", "", (["follower", "leader"] select (_unit == leader _unit)) + _held, "alarm"] call bcombat_fnc_owner_log;
	};
	if (_borrow) then { _unit setCombatBehaviour "AWARE" };
	[
		{ params ["", "_stride"]; (_stride select 2) || { time > (_stride select 0) && { diag_frameNo >= (_stride select 5) } } },
		{
			params ["_unit", "_stride"];
			// Locality loss ends it early.
			if ((_unit getVariable ["bcombat_stride", []]) isEqualRef _stride) then { [_unit, ["timeout", "path"] select (_stride select 2)] call bcombat_fnc_stride_end };
		},
		[_unit, _stride]
	] call CBA_fnc_waitUntilAndExecute;
	true
};

bcombat_fnc_stride_end = {
	params ["_unit", ["_why", ""]];
	private _stride = _unit getVariable "bcombat_stride";
	if (isNil "_stride") exitWith {};
	_unit removeEventHandler ["PathCalculated", _stride select 1];
	_unit setVariable ["bcombat_stride", nil];
	if (_stride select 3) then {
		[_unit, "bcombat_stride_ai_state"] call bcombat_fnc_restore_ai_state;
		[_unit, "stride", "walking", "", _why, "alarm"] call bcombat_fnc_owner_log;
	};
	if (_stride select 4) then {
		_unit setVariable ["bcombat_stride_ended", time];
		[_unit] call bcombat_fnc_stride_restore;
	};
};

// A round past him or a hit ends the planning moment under the alarm at once, so Arma's own reaction is not held back.
bcombat_fnc_stride_interrupt = {
	params ["_unit"];
	private _stride = _unit getVariable "bcombat_stride";
	if (!isNil "_stride" && { _stride select 3 }) then { [_unit, "fire"] call bcombat_fnc_stride_end };
};

// Any order but AWARE is newer than ours. AWARE is ours only while the squad around him is still ordered to COMBAT.
bcombat_fnc_stride_restore = {
	params [["_unit", objNull, [objNull]]];
	if (!local _unit || { !alive _unit } || { isPlayer _unit } || { combatBehaviour _unit != "AWARE" }) exitWith { false };
	private _others = (units _unit) select { _x != _unit && { alive _x } && { isNil { _x getVariable "bcombat_stride" } } };
	if (_others isNotEqualTo [] && { _others findIf { combatBehaviour _x == "COMBAT" } < 0 }) exitWith { false };
	_unit setCombatBehaviour "COMBAT";
	true
};

// The new owner can receive AWARE even when it was already given back here, and this machine is the only one that knows
// it was borrowed. So it says so, and whoever ends up with the soldier puts it right. A switched-off AUTOCOMBAT stays in
// bcombat_stride_ai_state on this machine, which gives it back if the soldier returns (on_unit_local).
bcombat_fnc_stride_lost = {
	params ["_unit"];
	private _stride = _unit getVariable "bcombat_stride";
	private _recent = time - (_unit getVariable ["bcombat_stride_ended", -1e6]) < 3;
	{ _unit setVariable [_x, nil] } forEach ["bcombat_stride", "bcombat_stride_ended", "bcombat_stride_stood", "bcombat_stride_still", "bcombat_stride_refused"];
	if (!isNil "_stride") then {
		_unit removeEventHandler ["PathCalculated", _stride select 1];
		_recent = _recent || { _stride select 4 };
	};
	if (_recent) then { ["bcombat_strideLeft", [_unit]] call CBA_fnc_globalEvent };
};

// The behaviour can still be on its way when the soldier becomes local, so look a moment later.
bcombat_fnc_stride_adopt = {
	params [["_unit", objNull, [objNull]]];
	[
		{ params ["_unit", "_until"]; local _unit || { time > _until } },
		{ [{ _this call bcombat_fnc_stride_restore }, [_this select 0], 1] call CBA_fnc_waitAndExecute },
		[_unit, time + 10]
	] call CBA_fnc_waitUntilAndExecute;
};
