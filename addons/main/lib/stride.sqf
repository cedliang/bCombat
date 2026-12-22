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
// the squad ("combatBehaviour group"), which lapses by itself after a quiet spell. Only an order can be borrowed. Under the
// alarm he reads COMBAT whatever we do, and giving COMBAT back to a soldier who was never ordered it would keep him there.

// Seconds to wait for a path before giving his behaviour back anyway.
bcombat_stride_window = 1;

// Seconds since a pass first found him free on this spot. One that finds him more than a metre away starts over.
bcombat_fnc_stride_stood = {
	params ["_unit"];
	private _stood = _unit getVariable ["bcombat_stride_stood", []];
	if (_stood isEqualTo [] || { _unit distance2D (_stood select 1) > 1 }) then {
		_stood = [time, getPosATL _unit];
		_unit setVariable ["bcombat_stride_stood", _stood];
	};
	time - (_stood select 0)
};

// A soldier standing still on the squad's live MOVE route, free of tasks, holds, orders and an engagement.
bcombat_fnc_can_stride = {
	params [["_unit", objNull, [objNull]]];

	if (!bcombat_allow_long_strides || { isNull _unit } || { currentCommand _unit != "MOVE" }
		|| { vectorMagnitude velocity _unit > 0.3 } || { combatBehaviour _unit != "COMBAT" }
		|| { combatBehaviour group _unit == "COMBAT" } || { !local group _unit }
		|| { !(_unit checkAIFeature "AUTOCOMBAT") } || { getForcedSpeed _unit >= 0 }
		|| { (_unit getVariable ["bcombat_suppression_level", 0]) > 25 }
		|| { !isNil { _unit getVariable "bcombat_stride" } }) exitWith { false };

	((group _unit) call bcombat_fnc_group_get_waypoint) params ["_goal", "", "_type"];
	if (_type != "MOVE") exitWith { false };
	(expectedDestination _unit) params [["_plan", []], ["_mode", ""]];
	if (count _plan < 2) exitWith { false };
	private _leads = _unit == leader _unit;
	// A follower in his slot has nothing to plan. A plan to anywhere but the live waypoint is somebody else's order.
	private _travels = if (_mode == "FORMATION PLANNED") then {
		!_leads && { _unit distance2D _plan > 3 }
	} else {
		_mode == "LEADER PLANNED" && { _plan distance2D _goal < 3 }
	};

	_travels
		&& { [_unit] call bcombat_fnc_is_ai_unit } && { !([_unit] call bcombat_fnc_is_player_led) }
		&& { [_unit] call bcombat_fnc_can_reposition }
		&& { [_unit, bcombat_owner_prio_background, "move"] call bcombat_fnc_owner_may_act }
		&& { !([_unit] call bcombat_fnc_formation_engaged) }
		// The squad catches up during the leader's stops. Leave them to Arma and only cut the long ones short.
		&& { !_leads || { ([_unit] call bcombat_fnc_stride_stood) >= bcombat_stride_leader_pause } }
		// An order for the whole squad can land while he plans. One squadmate has to stay in COMBAT to show it.
		&& { (units _unit) findIf {
			_x != _unit && { alive _x } && { combatBehaviour _x == "COMBAT" } && { isNil { _x getVariable "bcombat_stride" } }
		} >= 0 }
};

bcombat_fnc_stride_try = {
	if (canSuspend) exitWith { [bcombat_fnc_stride_try, _this] call CBA_fnc_directCall };
	params ["_unit"];
	if !([_unit] call bcombat_fnc_can_stride) exitWith { false };

	private _handler = _unit addEventHandler ["PathCalculated", {
		private _stride = (_this select 0) getVariable "bcombat_stride";
		if (!isNil "_stride") then { _stride set [2, true] };
	}];
	private _stride = [time + bcombat_stride_window, _handler, false];
	_unit setVariable ["bcombat_stride", _stride];
	_unit setCombatBehaviour "AWARE";
	[
		{ params ["", "_stride"]; (_stride select 2) || { time > (_stride select 0) } },
		{
			params ["_unit", "_stride"];
			// Locality loss ends it early.
			if ((_unit getVariable ["bcombat_stride", []]) isEqualRef _stride) then { [_unit] call bcombat_fnc_stride_end };
		},
		[_unit, _stride]
	] call CBA_fnc_waitUntilAndExecute;
	true
};

bcombat_fnc_stride_end = {
	params ["_unit"];
	private _stride = _unit getVariable "bcombat_stride";
	if (isNil "_stride") exitWith {};
	_unit removeEventHandler ["PathCalculated", _stride select 1];
	_unit setVariable ["bcombat_stride", nil];
	_unit setVariable ["bcombat_stride_ended", time];
	[_unit] call bcombat_fnc_stride_restore;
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
// it was borrowed. So it says so, and whoever ends up with the soldier puts it right.
bcombat_fnc_stride_lost = {
	params ["_unit"];
	private _stride = _unit getVariable "bcombat_stride";
	private _recent = time - (_unit getVariable ["bcombat_stride_ended", -1e6]) < 3;
	{ _unit setVariable [_x, nil] } forEach ["bcombat_stride", "bcombat_stride_ended", "bcombat_stride_stood"];
	if (!isNil "_stride") then {
		_unit removeEventHandler ["PathCalculated", _stride select 1];
		_recent = true;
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
