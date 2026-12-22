// Prototypes that try to restore movement in COMBAT without losing the group's waypoint. Mission-only, on test soldiers.
// They run in the maintenance pass right after the shipped unstuck routine, under the same permissions.
//
// A leg is a personal move along the group's live MOVE waypoint. The soldier keeps one record of the leg bCombat gave him,
// and the record is what lets us take it back. The live waypoint is read again on every pass and is the only destination.
FL_settings = createHashMapFromArray [
	// who: leader, carrier (leads his own formation), all. hold: seconds before hand-back, -1 until something changes.
	// leash: metres a soldier may get ahead of the rearmost free squadmate, -1 for none. edit: back or retarget.
	["p_lead_kick", ["leader", 3, -1, "back"]],
	["p_lead_lease", ["leader", -1, -1, "back"]],
	["p_carrier_lease", ["carrier", -1, -1, "back"]],
	["p_all_lease", ["all", -1, -1, "back"]],
	["p_all_leash40", ["all", -1, 40, "back"]],
	["p_all_leash20", ["all", -1, 20, "back"]],
	["p_all_kick", ["all", 3, -1, "back"]],
	["p_all_retarget", ["all", -1, 40, "retarget"]],
	["p_diamond_lease", ["leader", -1, -1, "back"]],
	["p_slot0_lease", ["leader", -1, -1, "back"]],
	["p_slot0_kick", ["leader", 3, -1, "back"]],
	["p_diamond_kick", ["leader", 3, -1, "back"]]
];
FL_levers = ["p_replan", "p_moveto", "p_setwp", "p_blocker"];
FL_fixed = ["p_watch", "p_slot0", "p_slot0L", "p_slot50", "p_slot100", "p_calm", "p_calm_lead", "p_calm_rest", "p_nocover", "p_nofsm", "p_up", "p_file", "p_diamond", "p_full"];
// A still soldier plans his next stretch in another behaviour while his squad stays in COMBAT. No order is given.
// who, behaviour, seconds at most, end at the first new path, metres the farthest free follower may be behind the leader
FL_pulses = createHashMapFromArray [
	["p_pulse_lead", ["leader", "AWARE", 1, true, -1]],
	["p_pulse_all", ["all", "AWARE", 1, true, -1]],
	["p_pulse_care", ["all", "CARELESS", 1, true, -1]],
	["p_diamond_pulse", ["leader", "AWARE", 1, true, -1]],
	["p_stint_lead", ["leader", "AWARE", 5, false, -1]],
	["p_stint_all", ["all", "AWARE", 5, false, -1]],
	["p_pulse_lead40", ["leader", "AWARE", 1, true, 40]],
	["p_pulse_all40", ["all", "AWARE", 1, true, 40]],
	["p_pulse_all25", ["all", "AWARE", 1, true, 25]],
	["p_pulse_all15", ["all", "AWARE", 1, true, 15]],
	// Writes the behaviour he already has.
	["p_pulse_sham", ["all", "COMBAT", 1, true, 25]],
	["p_slot0_pulse", ["leader", "AWARE", 1, true, -1]],
	["p_slot0_pulse40", ["leader", "AWARE", 1, true, 40]],
	["p_slot0_pulse25", ["leader", "AWARE", 1, true, 25]],
	["p_slot0_all40", ["all", "AWARE", 1, true, 40]],
	// Nobody is told to wait. Quick: looked at ten times a second instead of once per maintenance pass. Last value:
	// seconds the leader has to have been standing before he plans this way, 0 for at once.
	["p_rest", ["rest", "AWARE", 1, true, -1]],
	["p_rest_quick", ["rest", "AWARE", 1, true, -1, true]],
	["p_rest_late", ["all", "AWARE", 1, true, -1, false, 8]],
	["p_rest_late5", ["all", "AWARE", 1, true, -1, false, 5]],
	["p_rest_late12", ["all", "AWARE", 1, true, -1, false, 12]],
	["p_rest_late20", ["all", "AWARE", 1, true, -1, false, 20]],
	// One rule for everybody: he has been standing for so many seconds.
	["p_same3", ["same", "AWARE", 1, true, -1, true, 3]],
	["p_same5", ["same", "AWARE", 1, true, -1, true, 5]],
	["p_rest_quick_late", ["all", "AWARE", 1, true, -1, true, 8]],
	["p_all_quick", ["all", "AWARE", 1, true, -1, true]],
	["p_all_reststint", ["reststint", "AWARE", 1, true, -1]]
];

FL_live = {
	params ["_group"];
	private _n = currentWaypoint _group;
	if (_n < 0 || { _n >= count waypoints _group } || { waypointType [_group, _n] != "MOVE" }) exitWith { [] };
	[_group, _n, waypointPosition [_group, _n]]
};

FL_sameOrder = {
	params ["_a", "_b"];
	_a isNotEqualTo [] && { _b isNotEqualTo [] } && { (_a select 0) == (_b select 0) } && { (_a select 1) == (_b select 1) }
		&& { (_a select 2) distance2D (_b select 2) < 0.1 }
};

// Squadmates who are free to walk. One who holds cover, is stopped or has a private order never holds the others back.
FL_ahead = {
	params ["_unit", "_goal"];
	private _own = _unit distance2D _goal;
	private _rear = _own;
	{
		if (_x != _unit && { alive _x } && { currentCommand _x == "MOVE" } && { [_x] call bcombat_fnc_can_reposition }
			&& { ([_x] call bcombat_fnc_cover_hold) isEqualTo [] } && { !([_x] call bcombat_fnc_cover_moving) }) then {
			_rear = _rear max (_x distance2D _goal);
		};
	} forEach units _unit;
	_rear - _own
};

FL_go = {
	params ["_unit", "_live"];
	_unit setVariable ["FL_leg", [_live, time]];
	_unit doMove (_live select 2);
	[_unit, "move", _live select 2] call TF_order;
};

FL_back = {
	params ["_unit", "_why"];
	private _to = [_unit] call bcombat_fnc_cover_handback_target;
	if (isNull _to) exitWith {};
	// Following can leave the old point in his plan. Keep the record until the plan is seen elsewhere.
	private _leg = _unit getVariable "FL_leg";
	_leg set [2, true];
	_unit doFollow _to;
	[_unit, "back " + _why, _to] call TF_order;
};

FL_leg = {
	params ["_unit"];
	(FL_settings get TF_arm) params ["_who", "_hold", "_leash", "_edit"];
	if (!([_unit, bcombat_owner_prio_background, "move"] call bcombat_fnc_owner_may_act) || { ([_unit] call bcombat_fnc_cover_hold) isNotEqualTo [] }) exitWith {};
	// An engine attack or a cover trip can sit on top of a leg. Judge the leg when it is visible again.
	private _command = currentCommand _unit;
	if (_command in ["ATTACK", "ATTACKFIRE", "FIRE", "ATTACK AND FIRE", "FIRE AT POSITION"]) exitWith {};
	(expectedDestination _unit) params [["_plan", [0, 0, 0]], ["_mode", ""]];
	private _live = [group _unit] call FL_live;
	private _leg = _unit getVariable ["FL_leg", []];
	if (_leg isNotEqualTo []) then {
		_leg params ["_given", "_at", ["_returned", false]];
		// The plan can trail the order by a moment.
		if (time - _at < 1) exitWith { _live = [] };
		if (_command != "MOVE" || { _plan distance2D (_given select 2) > 3 }) exitWith {
			// Somebody else has him now, or he finished. Forget the leg and give no order.
			_unit setVariable ["FL_leg", nil];
			[_unit, "gone", _plan] call TF_order;
			_leg = [];
		};
		if !([_given, _live] call FL_sameOrder) exitWith {
			if (_edit == "retarget" && { _live isNotEqualTo [] }) then { [_unit, _live] call FL_go } else { [_unit, "edit"] call FL_back };
			_live = [];
		};
		if (_returned) exitWith { if (_mode != "LEADER PLANNED") then { _unit setVariable ["FL_leg", nil] } };
		if (_hold >= 0 && { time - _at >= _hold } && { vectorMagnitude velocity _unit > 1 }) exitWith {
			[_unit, "time"] call FL_back;
			_live = [];
		};
		if (_leash >= 0 && { [_unit, _live select 2] call FL_ahead > _leash + 15 }) exitWith {
			[_unit, "leash"] call FL_back;
			_live = [];
		};
	};
	if (_live isEqualTo [] || { _command != "MOVE" }) exitWith {};
	private _goal = _live select 2;
	private _lead = _unit == leader _unit;
	if (_who == "leader" && { !_lead } || { _who == "carrier" && { _unit != formLeader _unit } }) exitWith {};
	// Provenance. Formation travel, the squad's route or our own leg. A plan to anywhere else belongs to somebody else.
	if !(_mode == "FORMATION PLANNED" || { _mode == "LEADER PLANNED" && { _plan distance2D _goal < 3 } }) exitWith {};
	private _target = assignedTarget _unit;
	if (vectorMagnitude velocity _unit > 0.3 || { _unit distance2D _goal <= 40 } || { !([_unit] call bcombat_fnc_can_reposition) }
		|| { getForcedSpeed _unit >= 0 } || { (_unit getVariable ["bcombat_suppression_level", 0]) > 25 } || { [_unit] call bcombat_fnc_is_command_busy }
		|| { !isNull _target && { [_unit, _target] call bcombat_fnc_is_visible } }) exitWith {};
	if (_leash >= 0 && { [_unit, _goal] call FL_ahead > _leash }) exitWith {};
	[_unit, _live] call FL_go;
};

// Engine levers, one at a time. A leader counts as stalled after two still passes.
FL_lever = {
	params ["_unit"];
	private _live = [group _unit] call FL_live;
	private _still = vectorMagnitude velocity _unit < 0.3 && { currentCommand _unit == "MOVE" };
	private _passes = [0, 1 + (_unit getVariable ["FL_still", 0])] select _still;
	_unit setVariable ["FL_still", _passes];
	if (_live isEqualTo [] || { !_still } || { _unit distance2D (_live select 2) <= 40 }
		|| { !([_unit, bcombat_owner_prio_background, "move"] call bcombat_fnc_owner_may_act) }) exitWith {};
	private _lead = _unit == leader _unit;
	switch (TF_arm) do {
		case "p_replan": { if (_lead) then { _unit setDestination [_live select 2, "LEADER PLANNED", true]; [_unit, "replan", _live select 2] call TF_order } };
		case "p_moveto": { _unit moveTo (_live select 2); [_unit, "moveto", _live select 2] call TF_order };
		case "p_setwp": { if (_lead && { _passes >= 2 }) then { group _unit setCurrentWaypoint [group _unit, _live select 1]; [_unit, "setwp", _live select 2] call TF_order } };
		case "p_blocker": {
			(expectedDestination _unit) params [["_plan", [0, 0, 0]], ["_mode", ""]];
			if (!_lead && { _mode == "FORMATION PLANNED" } && { _unit distance2D _plan > 3 } && { vectorMagnitude velocity leader _unit < 0.3 }) then {
				_unit doFollow leader _unit; [_unit, "refresh", leader _unit] call TF_order;
			};
		};
	};
};

// Metres from the leader to his farthest follower who is free to walk.
FL_tail = {
	params ["_lead"];
	private _far = 0;
	{
		if (_x != _lead && { alive _x } && { currentCommand _x == "MOVE" } && { [_x] call bcombat_fnc_can_reposition }
			&& { ([_x] call bcombat_fnc_cover_hold) isEqualTo [] } && { !([_x] call bcombat_fnc_cover_moving) }) then {
			_far = _far max (_x distance2D _lead);
		};
	} forEach units _lead;
	_far
};

FL_pulse = {
	params ["_unit"];
	(FL_pulses get TF_arm) params ["_who", "_mode", "_most", "_path", "_leash", ["_quick", false], ["_late", 0]];
	private _leads = _unit == leader _unit;
	if (_unit getVariable ["FL_pending", false] || { _who == "rest" && { _leads } }) exitWith {};
	if (_who == "reststint" && { !_leads }) then { _most = 5; _path = false };
	if (vectorMagnitude velocity _unit > 0.3) then { _unit setVariable ["FL_still_since", nil] } else {
		if (isNil { _unit getVariable "FL_still_since" }) then { _unit setVariable ["FL_still_since", time] };
	};
	if ((_leads || { _who == "same" }) && { _late > 0 } && { time - (_unit getVariable ["FL_still_since", time]) < _late }) exitWith {};
	private _live = [group _unit] call FL_live;
	if (_who == "leader" && { _unit != leader _unit } || { _live isEqualTo [] } || { currentCommand _unit != "MOVE" }
		|| { vectorMagnitude velocity _unit > 0.3 } || { !(_unit checkAIFeature "AUTOCOMBAT") } || { getForcedSpeed _unit >= 0 }
		|| { !([_unit, bcombat_owner_prio_background, "move"] call bcombat_fnc_owner_may_act) }
		|| { ([_unit] call bcombat_fnc_cover_hold) isNotEqualTo [] } || { !([_unit] call bcombat_fnc_can_reposition) }
		|| { (_unit getVariable ["bcombat_suppression_level", 0]) > 25 }) exitWith {};
	private _target = assignedTarget _unit;
	if ([_unit] call bcombat_fnc_is_command_busy || { !isNull _target && { [_unit, _target] call bcombat_fnc_is_visible } }) exitWith {};
	// A follower in his place has nothing to plan.
	(expectedDestination _unit) params [["_plan", [0, 0, 0]], ["_kind", ""]];
	if (_unit != leader _unit && { _kind == "FORMATION PLANNED" } && { _unit distance2D _plan < 3 }) exitWith {};
	if (_leash >= 0 && { _unit == leader _unit } && { [_unit] call FL_tail > _leash }) exitWith {};
	_unit setVariable ["FL_path", false];
	_unit setVariable ["FL_pending", true];
	_unit setCombatBehaviour _mode;
	[_unit, "pulse", _live select 2] call TF_order;
	[
		{ params ["_unit", "_until", "", "_path"]; time > _until || { _path && { _unit getVariable ["FL_path", false] } } },
		{
			params ["_unit", "", "_mode"];
			_unit setVariable ["FL_pending", false];
			diag_log text format ["[TF] pulsed %1", [_unit getVariable "TF_id", round (100 * (time - TF_zero)), combatBehaviour _unit, _unit getVariable ["FL_path", false]]];
			if (combatBehaviour _unit == _mode) then { _unit setCombatBehaviour "COMBAT" };
		},
		[_unit, time + _most, _mode, _path]
	] call CBA_fnc_waitUntilAndExecute;
};

if (TF_arm in FL_settings || { TF_arm in FL_levers } || { TF_arm in FL_pulses } || { TF_arm in FL_fixed }) then {
	FL_guarded = bcombat_fnc_unstuck_unit;
	FL_quick = (FL_pulses getOrDefault [TF_arm, []]) param [5, false];
	FL_run = switch (true) do {
		case (TF_arm in FL_settings): { FL_leg };
		case (TF_arm in FL_pulses): { FL_pulse };
		case (TF_arm in FL_levers): { FL_lever };
		default { {} };
	};
	bcombat_fnc_unstuck_unit = {
		// The shipped function looks itself up by name to leave the scheduler. Leave it here first, or this runs twice.
		if (canSuspend) exitWith { [bcombat_fnc_unstuck_unit, _this] call CBA_fnc_directCall };
		params ["_unit"];
		_this call FL_guarded;
		if (!FL_quick) then { [_unit] call FL_run };
	};
	private _all = [];
	{ _all append (_x select 3) } forEach TF_squads;
	if (FL_quick) then { [{ { if (alive _x && { behaviour _x == "COMBAT" }) then { [_x] call FL_pulse } } forEach (_this select 0) }, 0.1, _all] call CBA_fnc_addPerFrameHandler };
	{
		_x addEventHandler ["PathCalculated", {
			params ["_unit", "_path"];
			_unit setVariable ["FL_path", true];
			private _length = 0;
			for "_i" from 1 to (count _path - 1) do { _length = _length + ((_path select _i) distance2D (_path select (_i - 1))) };
			diag_log text format ["[TF] path %1", [_unit getVariable "TF_id", round (100 * (time - TF_zero)), combatBehaviour _unit, round _length, round (_unit distance2D (_path param [count _path - 1, getPosATL _unit]))]];
		}];
	} forEach _all;
	// What the squad and its soldiers are in, so a treatment that quietly ends COMBAT shows.
	[] spawn {
		while { true } do {
			{ diag_log text format ["[TF] mode %1", [_x select 0, round (100 * (time - TF_zero)), combatBehaviour (_x select 2), (_x select 3) apply { combatBehaviour _x }]] } forEach TF_squads;
			sleep 10;
		};
	};
	private _aware = { _this spawn { while { true } do { { if (combatBehaviour _x == "COMBAT") then { _x setCombatBehaviour "AWARE" } } forEach _this; sleep 3 } } };
	if ("_slot" in TF_arm) then {
		[count getArray (configFile >> "CfgFormations" >> "West" >> "Wedge" >> "Pattern" >> "FormationPositionInfo1"), 5, "slot value present"] call BCT_assertEqual;
		diag_log text format ["[TF] slot %1", getArray (configFile >> "CfgFormations" >> "East" >> "Wedge" >> "Fixed" >> "FormationPositionInfo1")];
	};
	if ("diamond" in TF_arm) then { { (_x select 2) setFormation "DIAMOND" } forEach TF_squads };
	switch (TF_arm) do {
		case "p_file": { { (_x select 2) setFormation "FILE" } forEach TF_squads };
		case "p_full": { { (_x select 2) setSpeedMode "FULL" } forEach TF_squads };
		case "p_calm_lead": { (_all select { _x == leader _x }) call _aware };
		case "p_calm_rest": { (_all select { _x != leader _x }) call _aware };
		case "p_nocover": { { _x disableAI "COVER" } forEach _all };
		case "p_nofsm": { { _x disableAI "FSM" } forEach _all };
		case "p_up": { { _x setUnitPos "UP" } forEach _all };
		// The soldier alone relaxes. The squad's own mode is read back in the recorder.
		case "p_calm": { _all call _aware };
	};
} else {
	[false, format ["unknown prototype %1", TF_arm]] call BCT_assertTrue;
};
