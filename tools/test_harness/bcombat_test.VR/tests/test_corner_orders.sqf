// Where the corner routine meets the rule that an order ends the pause a soldier makes to fire (dev feature Body). The routine
// moves him under the STOP of his hold, by strides with a path to their mark. The soldiers hold cover as in test_corner.
//   Q1: From the walk to the corner to the end of the hold nothing the routine does reads as an order, in YELLOW and in RED, where
//       Arma puts an ATTACK over his STOP and the pulse takes it off.
//   Q2: He has fired from the corner and is given an order, on the step out, while he is out and on the step back. The routine
//       is over, the order is known for one, he makes no pause to fire under it, and he carries it out. His enemy is gone at that
//       moment: about one in three who has an enemy in view and has just fired stands and fires on, with the routine or without it.
//   Q3: His hold ends and bCombat sends him back to his leader. That does not count as somebody else's order.
//   Q4: A mission's forceSpeed 0 stays and he with it: on the step out and the step back it ends the routine, on the walk to the
//       corner it ends the walk, and he is not sent again while it stands.
private _names = ["bcombat_dev_body", "bcombat_degradation_distance", "bcombat_allow_initiative", "bcombat_allow_grenades", "bcombat_allow_halt_cover"];
private _saved = _names apply { [_x, missionNamespace getVariable _x] };
bcombat_dev_body = true;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_grenades = false;
bcombat_allow_halt_cover = false;

private _move = { _this doMove (_this getRelPos [25, 180]); };
private _send = { _this moveTo (_this getRelPos [25, 180]); };
private _halt = { _this forceSpeed 0; };
// [label, kind, side, mode, seconds of the hold, his leader's place in the lane, states in which it comes, what, the order he is then known to have]
private _cases = [
	["right", "corner", 1, "YELLOW", 24, []], ["left", "corner", -1, "YELLOW", 24, []], ["red", "corner", 1, "RED", 24, [-3, -12]], ["redWall", "wall", 1, "RED", 24, []],
	["moveOut", "corner", 1, "YELLOW", 40, [-3, -12], ["out"], _move, "move"], ["moveFire", "corner", -1, "YELLOW", 40, [-3, -12], ["fire"], _move, "move"],
	["moveBack", "corner", 1, "YELLOW", 40, [-3, -12], ["back", "fix"], _move, "move"], ["sentBack", "corner", -1, "YELLOW", 40, [-3, -12], ["back", "fix"], _send, "moveto"],
	["returns", "corner", 1, "YELLOW", 14, [-9, -13]],
	["speedSeat", "corner", 1, "YELLOW", 30, [], ["seat"], _halt], ["speedOut", "corner", -1, "YELLOW", 30, [], ["out"], _halt], ["speedBack", "corner", 1, "YELLOW", 30, [], ["fix"], _halt]
];
private _lanes = [_cases apply { _x select [0, 5] }, [3200, 7000, 0]] call compile preprocessFileLineNumbers "tests\corner_fixture.sqf";
private _all = [];
{
	(_cases select _forEachIndex) params ["_label", "", "", "", "", "_lead", ["_states", []], ["_act", {}], ["_order", ""]];
	private _u = _x get "u";
	_x insert [["states", _states], ["act", _act], ["order", _order], ["reads", createHashMap], ["wrong", []], ["fired", -1], ["acted", -1], ["over", -1], ["paused", false], ["far", 0], ["given", ""]];
	_all append ([_u, _x get "e"] + (_x get "things"));
	if (_lead isNotEqualTo []) then {
		private _chief = (group _u) createUnit ["B_Soldier_F", ([_x get "origin", _x get "mirror"] + _lead) call BCT_cornerAt, [], 0, "CAN_COLLIDE"];
		(group _u) selectLeader _chief;
		_chief allowDamage false;
		_chief allowFleeing 0;
		{ _chief disableAI _x; } forEach ["PATH", "TARGET", "AUTOTARGET", "FSM"];
		_all pushBack _chief;
	};
	_u addEventHandler ["Fired", { ((_this select 0) getVariable "BCT_lane") set ["fired", time]; }];
	[[_u, 8] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue;
} forEach _lanes;
private _ready = [{ _lanes findIf { currentCommand (_x get "u") != "STOP" || { ([_x get "u"] call bcombat_fnc_step_pose) != "Middle" } } < 0 }, 14] call BCT_waitUntil;
[_ready, format ["every soldier kneels under his STOP (%1)", _lanes apply { [_x get "label", currentCommand (_x get "u"), animationState (_x get "u")] }]] call BCT_assertTrue;
isNil { { [_x] call BCT_cornerHold; } forEach _lanes; };

// Every frame: what he reads as told to do, against what it was when the routine first moved him, and the order in its state.
private _eye = [{
	params ["_lanes"];
	{
		private _u = _x get "u";
		private _state = [_u] call bcombat_fnc_corner_state;
		private _over = "result" in (_x get "record");
		// Steps alone, so that each of his turns has a stride to meet.
		if (_state in ["wait", "seat", "hold"] && { (_x get "states") isNotEqualTo [] }) then { ((_x get "record") get "offer") set ["lean", false]; };
		if ((_x get "over") < 0 && { _over }) then { _x set ["over", time]; };
		if (!_over && { (_x get "acted") < 0 } && { [_u] call bcombat_fnc_corner_seated }) then {
			private _now = [_u] call bcombat_fnc_order_reading;
			private _new = [_u, _x getOrDefault ["before", _now, true], _now] call bcombat_fnc_order_new;
			private _key = format ["%1 %2 %3", _state, _now select 3, (expectedDestination _u) select 1];
			(_x get "reads") set [_key, ((_x get "reads") getOrDefault [_key, 0]) + 1];
			if (_new != "") then { (_x get "wrong") pushBackUnique [_state, _new, _now select [3, 2]]; };
		};
		if ((_x get "acted") < 0 && { _state in (_x get "states") } && { (_x get "order") == "" || { (_x get "fired") >= 0 && { time - (_x get "fired") < 6 } } }
			&& { (_x get "order") != "" || { [_u] call bcombat_fnc_step_active } }) then {
			_x set ["acted", time];
			_x set ["from", getPosASL _u];
			_u call (_x get "act");
			if ((_x get "order") != "") then { (_x get "e") setPosASL ((getPosASL (_x get "e")) vectorAdd [0, 60, 0]); };
		};
		if ((_x get "acted") >= 0) then {
			_x set ["far", (_x get "far") max (_u distance2D (_x get "from"))];
			if (_u getVariable ["bcombat_fire_stopped", false]) then { _x set ["paused", true]; };
		};
		private _given = _u getVariable ["bcombat_order_given", []];
		if (_given isNotEqualTo [] && { (_x get "given") == "" }) then { _x set ["given", _given select 0]; };
	} forEach _lanes;
}, 0, _lanes] call CBA_fnc_addPerFrameHandler;

// Once the routine is over he is asked to fire on, one with an order when he is on his way.
private _asked = _lanes select { (_x get "order") != "" || { (_x get "label") == "returns" } };
private _done = {
	private _acted = _x get "acted";
	switch (true) do {
		case (_acted >= 0): { time > _acted + ([8, 12] select ((_x get "label") == "speedSeat")) };
		case ((_x get "states") isNotEqualTo []): { "result" in (_x get "record") && { time > (_x get "over") + 1 } };
		default { (_x get "over") >= 0 && { time > (_x get "over") + 6 } };
	}
};
private _until = time + 50;
while { time < _until && { _lanes findIf { !(call _done) } >= 0 } } do {
	{
		private _u = _x get "u";
		if ((_x get "over") >= 0 && { !([_u] call bcombat_fnc_has_task) } && { [([_u] call bcombat_fnc_cover_hold) isEqualTo [], (_x get "far") > 2] select ((_x get "order") != "") }) then {
			[_u, "bcombat_fnc_task_fire", bcombat_task_prio_return_fire, [_x get "e", 2]] call bcombat_fnc_task_set;
		};
	} forEach _asked;
	sleep 0.05;
};
[_eye] call CBA_fnc_removePerFrameHandler;

{
	private _u = _x get "u";
	private _label = _x get "label";
	private _record = _x get "record";
	private _state = _record get "state";
	private _seat = _label == "speedSeat";
	private _what = format ["%1 (acted %2 s after the hold, over %3 s after that: '%4'; order known '%5', a pause %6, %7 m on, speed %8, command %9, why '%10')", _label, ((_x get "acted") - (_x get "heldAt")) toFixed 1,
		((_x get "over") - (_x get "acted")) toFixed 2, _record getOrDefault ["result", ""], _x get "given", _x get "paused", (_x get "far") toFixed 1, getForcedSpeed _u, currentCommand _u, _record get "why"];
	diag_log text format ["[BCOMBAT_TEST] INFO test_corner_orders %1, turns %2, read as %3", _what, _record get "turns", _x get "reads"];
	[(_x get "wrong") isEqualTo [], format ["Q1 %1: read as an order of somebody else: %2", _what, _x get "wrong"]] call BCT_assertTrue;
	[(_record get "seats") > 0, "fixture, he was seated: " + _what] call BCT_assertTrue;
	if ((_x get "states") isEqualTo []) then {
		[(_record get "turns") > 0, "fixture, he took a turn: " + _what] call BCT_assertTrue;
	} else {
		[(_x get "acted") >= 0, "fixture, the order came in its moment: " + _what] call BCT_assertTrue;
		if !(_seat) then { [(_x get "over") >= 0 && { (_x get "over") - (_x get "acted") < 0.4 }, "Q2, Q4 the routine is over: " + _what] call BCT_assertTrue; };
	};
	if ((_x get "order") != "") then {
		[_x get "given", _x get "order", "Q2 the order is known for one: " + _what] call BCT_assertEqual;
		[!(_x get "paused"), "Q2 no pause to fire under it: " + _what] call BCT_assertTrue;
		[(_x get "far") > 4, "Q2 he carries it out: " + _what] call BCT_assertTrue;
	} else {
		[_x get "given", "", "Q3 nothing counts as an order: " + _what] call BCT_assertEqual;
	};
	if ((_label find "speed") == 0) then {
		[getForcedSpeed _u, 0, "Q4 the mission's speed stays: " + _what] call BCT_assertEqual;
		[(_x get "far") < 1, "Q4 he stays with it: " + _what] call BCT_assertTrue;
		if (_seat) then {
			[(_record get "seats") == 1 && { !(_state in ["seat", "hold", "out", "fire", "back", "fix"]) }, format ["Q4 the walk is over and he is not sent again (state %1, %2 seats, %3): %4", _state, _record get "seats", _record get "why", _what]] call BCT_assertTrue;
		} else {
			[(_record getOrDefault ["result", ""]), "speed lock", "Q4 that is what ended it: " + _what] call BCT_assertEqual;
		};
	};
} forEach _lanes;

[_all] call BCT_cleanup;
{ _x params ["_name", "_value"]; missionNamespace setVariable [_name, _value]; } forEach _saved;
bcombat_player_positions_until = -1;
