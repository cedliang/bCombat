// An order ends the fire pause (test_order_ends_pause, test_hc_order_ends_pause). Runs where the soldiers are to live, so it asserts
// nothing itself. [cases, origin] -> [[ok, message], ...].
//
// Every case is a soldier who stands and shoots at a passive enemy 90 m to the north, in the full pause of a machine gunner's or
// rifleman's fire task, all at the same time. Then he is given something to do:
//   doMove, commandMove, stop           to him, a member of a squad whose leader stands behind him
//   player                              commandMove with the mod told that a player leads him
//   overwatch                           doMove to a machine gunner paused as his squad's overwatch
//   added, edited                       he leads a group of one: a waypoint, and a change of its place
//   squad                               a waypoint for the squad he follows
//   capped                              a mission's forceSpeed 1.5 during the pause, then a doMove
//   off                                 doMove with bcombat_order_ends_pause false: the pause holds, so the test can see it
// and these must leave the pause alone:
//   none                                nothing
//   own                                 a movement order that bCombat gives him itself
//   route                               the squad goes on to the next of its waypoints
//   standing                            a doMove from before the fight
// speed2, speed0: the mission sets a speed during the pause, which must outlast it.
params ["_cases", ["_origin", [5200, 9000, 0]]];
private _out = [];
private _say = { params ["_ok", "_text"]; _out pushBack [_ok, _text]; };
private _saved = [bcombat_degradation_distance, bcombat_allow_initiative, bcombat_allow_halt_cover, bcombat_allow_cover, bcombat_fnc_is_player_led];
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = false;
bcombat_allow_halt_cover = false;
bcombat_allow_cover = false;
BCT_opLed = bcombat_fnc_is_player_led;
bcombat_fnc_is_player_led = { params ["_unit"]; (_unit getVariable ["BCT_opPlayer", false]) || { _this call BCT_opLed } };

private _fire = "bcombat_fnc_task_fire";
private _paused = {
	params ["_u"];
	_u getVariable ["bcombat_fire_stopped", false] && { getForcedSpeed _u == bcombat_fire_pause_speed }
};
private _lanes = [];
{
	private _case = _x;
	private _at = _origin vectorAdd [130 * _forEachIndex, 0, 0];
	private _solo = _case in ["added", "edited"];
	private _g = createGroup [west, true];
	private _boss = objNull;
	if (!_solo) then {
		_boss = _g createUnit ["B_Soldier_F", _at vectorAdd [4, -6, 0], [], 0, "CAN_COLLIDE"];
		{ _boss disableAI _x } forEach ["TARGET", "AUTOTARGET", "FIREWEAPON", "PATH", "FSM"];
		_boss allowDamage false; _boss setDir 0;
		_g selectLeader _boss;
	};
	private _u = _g createUnit [["B_Soldier_F", "B_soldier_AR_F"] select (_case in ["overwatch", "none", "standing"]), _at, [], 0, "CAN_COLLIDE"];
	_u setDir 0; _u allowDamage false; _u allowFleeing 0;
	_u setVariable ["BCT_opPlayer", _case == "player"];
	_g setBehaviour "AWARE"; _g setCombatMode "BLUE"; _g enableAttack false; // no fight yet
	// A deliberate advance: here every pause is a full one, on the move as well.
	_g setSpeedMode "LIMITED";
	if (_case in ["edited", "route"]) then {
		{ (_g addWaypoint [_at vectorAdd _x, 0]) setWaypointType "HOLD"; } forEach [[4, -6, 0], [60, -6, 0]];
		_g setCurrentWaypoint [_g, 1];
	};
	private _e = (createGroup [east, true]) createUnit ["O_Soldier_F", _at vectorAdd [0, 90, 0], [], 0, "CAN_COLLIDE"];
	_e allowDamage false; _e disableAI "ALL"; removeAllWeapons _e; _e setDir 180;
	_lanes pushBack createHashMapFromArray [["case", _case], ["u", _u], ["boss", _boss], ["e", _e], ["g", _g], ["at", _at], ["goal", _at vectorAdd [40, -10, 0]]];
} forEach _cases;
{
	[[{ (_x get "u") getVariable ["bcombat_init_done", false] }, 10] call BCT_waitUntil, (_x get "case") + ": init"] call _say;
	private _lane = _x;
	[_lanes findIf { _x isNotEqualRef _lane && { (_x get "u") distance2D (_lane get "u") < 100 } } < 0, (_x get "case") + ": a lane of his own"] call _say;
} forEach _lanes;
sleep 3;
{
	if (_x get "case" == "standing") then { (_x get "u") doMove (_x get "goal"); };
	// Overwatch is for a soldier the squad draws along, so his place in it is some way off.
	if (_x get "case" == "overwatch") then { (_x get "boss") setPosATL ((_x get "at") vectorAdd [4, -30, 0]); };
} forEach _lanes;
sleep 1;
{ (_x get "g") setCombatMode "YELLOW"; } forEach _lanes;
// Arma has a member ready again between the steps to his place, and overwatch is only for one who has somewhere to go. So he goes
// first and may try again; a machine gunner's pause outlasts what follows.
{
	if (_x get "case" != "overwatch") then { continue };
	private _u = _x get "u";
	_u reveal [_x get "e", 4];
	for "_i" from 1 to 10 do {
		[{ !(unitReady _u) || { (expectedDestination _u) select 1 == "FORMATION PLANNED" } }, 2, 0.02] call BCT_waitUntil;
		[_u, _fire, bcombat_task_prio_return_fire, [_x get "e", 2]] call bcombat_fnc_task_set;
		[{ [_u] call _paused }, 2, 0.02] call BCT_waitUntil;
		if ((_u getVariable ["bcombat_fire_state", createHashMap]) getOrDefault ["overwatch", false]) then { break };
		[_u] call bcombat_fnc_task_clear;
	};
} forEach _lanes;
// The others begin together, and once more together if one of them does not: a rifleman's pause is short.
for "_i" from 1 to 5 do {
	{
		if (_x get "case" == "overwatch") then { continue };
		private _u = _x get "u";
		[_u] call bcombat_fnc_task_clear;
		_u reveal [_x get "e", 4];
		[_u, _fire, bcombat_task_prio_return_fire, [_x get "e", 2]] call bcombat_fnc_task_set;
	} forEach _lanes;
	if ([{ _lanes findIf { !([_x get "u"] call _paused) } < 0 }, 1, 0.02] call BCT_waitUntil) then { break };
};
{
	private _u = _x get "u";
	private _state = _u getVariable ["bcombat_fire_state", createHashMap];
	_x set ["state", _state];
	_x set ["handle", (_u getVariable ["bcombat_task", []]) param [0, scriptNull]];
	// His own reaction may have begun the same task a moment sooner.
	[[_u] call _paused, format ["%1: paused to fire first (task=%2 speed=%3 view=%4)", _x get "case", [_u] call bcombat_fnc_task_get_name, getForcedSpeed _u, _state getOrDefault ["visible", "-"]]] call _say;
	if (_x get "case" == "overwatch") then {
		[_state getOrDefault ["overwatch", false] && { !(_u checkAIFeature "TARGET") }, format ["overwatch: the squad's overwatch %1", [_state getOrDefault ["wasInFormation", "-"], expectedDestination _u, unitReady _u, _u distance formationLeader _u, bcombat_allow_overwatch, bcombat_overwatch_max_distance]]] call _say;
	};
} forEach _lanes;
sleep 0.5;
// The off switch is read at every look, so its lane waits for the others to end.
private _give = {
	private _u = _x get "u";
	private _goal = _x get "goal";
	switch (_x get "case") do {
		case "doMove"; case "overwatch"; case "off": { _u doMove _goal; };
		case "commandMove"; case "player": { _u commandMove _goal; };
		case "stop": { doStop _u; };
		case "added"; case "squad": { (_x get "g") addWaypoint [_goal, 0]; };
		case "edited": { [_x get "g", 1] setWaypointPosition [_goal, 0]; };
		case "route": { (_x get "g") setCurrentWaypoint [_x get "g", 2]; };
		case "capped": { _u forceSpeed 1.5; _u doMove _goal; };
		case "own": { [_u, _goal] call bcombat_fnc_owner_move_order; };
		case "speed2": { _u forceSpeed 2; };
		case "speed0": { _u forceSpeed 0; };
	};
};
private _kept = ["none", "own", "route", "standing"];
private _freed = ["doMove", "commandMove", "player", "overwatch", "added", "edited", "squad", "capped", "stop"];
isNil { { if (_x get "case" != "off") then { call _give; }; } forEach _lanes; };
private _t = time;
// How long each held him after the order. The fire task looks every 0.1 s; a radio order can take a second to reach him.
while { time < _t + 2.2 } do {
	{
		if (!("free" in _x) && { !((_x get "u") getVariable ["bcombat_fire_stopped", false]) }) then { _x set ["free", time - _t]; };
	} forEach _lanes;
	sleep 0.02;
};
{
	private _case = _x get "case";
	private _u = _x get "u";
	private _speed = getForcedSpeed _u;
	private _what = format ["%1 (free after %2 s, speed %3, command %4, plan %5, task %6)", _case, _x getOrDefault ["free", -1], _speed, currentCommand _u,
		expectedDestination _u, [_u] call bcombat_fnc_task_get_name];
	if (_case in _kept) then {
		[!("free" in _x) && { [_u] call _paused }, _what + ": the pause goes on"] call _say;
	};
	if (_case in _freed) then {
		[(_x getOrDefault ["free", 9]) < ([1, 2] select (_case in ["commandMove", "player"])), _what + ": the order ends the pause at once"] call _say;
		[_speed == ([-1, 1.5] select (_case == "capped")), _what + ": his speed is the mission's again"] call _say;
		[_u checkAIFeature "TARGET", _what + ": so is TARGET"] call _say;
		[isNil { _u getVariable "bcombat_stop_ai_state" }, _what + ": nothing owed"] call _say;
	};
	if (_case in ["doMove", "commandMove", "player", "overwatch", "capped"]) then {
		[((expectedDestination _u) select 0) distance2D (_x get "goal") < 1, _what + ": the order stands"] call _say;
	};
	if (_case in ["doMove", "commandMove", "added"]) then {
		[(_u getVariable ["bcombat_fire_state", createHashMap]) isEqualRef (_x get "state"), _what + ": the engagement goes on"] call _say;
	};
	// He may fire on from where he is made to stand, in a new engagement that holds nothing.
	if (_case == "stop") then { [currentCommand _u == "STOP" && { scriptDone (_x get "handle") }, _what + ": a stopped soldier is the mission's, and the task ends"] call _say; };
	if (_case == "speed0") then { [_speed == 0 && { scriptDone (_x get "handle") }, _what + ": the mission's 0 stays and ends the task"] call _say; };
	if (_case == "speed2") then {
		[_speed == 2, _what + ": the mission's speed stands during the pause"] call _say;
		[_u] call bcombat_fnc_task_clear;
		[getForcedSpeed _u == 2, "speed2: and after it"] call _say;
	};
} forEach _lanes;

// While the order stands, neither this fire task nor the next one pauses him. Once it is done, one may.
private _again = _lanes select { _x get "case" in ["doMove", "player", "added", "squad", "none"] };
{ [_x get "u"] call bcombat_fnc_task_clear; } forEach _again;
sleep 0.3;
{ _x set ["next", [_x get "u", _fire, bcombat_task_prio_return_fire, [_x get "e", 2]] call bcombat_fnc_task_set]; } forEach _again;
private _held = [];
_t = time;
while { time < _t + 1.5 } do {
	{ if ((_x get "u") getVariable ["bcombat_fire_stopped", false]) then { _held pushBackUnique (_x get "case"); }; } forEach _again;
	sleep 0.02;
};
{
	private _case = _x get "case";
	private _engaged = _x get "next" && { "enemyDistance" in ((_x get "u") getVariable ["bcombat_fire_state", createHashMap]) };
	// A member under the squad's waypoint has no order of his own, and the squad keeps its overwatch.
	if (_case in ["squad", "none"]) then { [_case in _held, _case + ": the next fire task pauses as ever"] call _say; } else {
		[_engaged && { !(_case in _held) }, format ["%1: no new pause while the order stands (task %2, distance to go %3)", _case, _engaged, (_x get "u") distance2D (_x get "goal")]] call _say;
	};
} forEach _again;
{
	if (_x get "case" != "added") then { continue };
	private _u = _x get "u";
	[_u] call bcombat_fnc_task_clear;
	_u setPosATL (_x get "goal"); _u setDir (_u getDir (_x get "e"));
	(_x get "u") reveal [_x get "e", 4];
} forEach _again;
sleep 2;
{
	if (_x get "case" != "added") then { continue };
	private _u = _x get "u";
	[_u, _fire, bcombat_task_prio_return_fire, [_x get "e", 2]] call bcombat_fnc_task_set;
	[[{ [_u] call _paused }, 3, 0.02] call BCT_waitUntil, format ["%1: a pause again once he is there (command %2, visible %3)", _x get "case", currentCommand _u, [_u, _x get "e"] call bcombat_fnc_is_visible]] call _say;
	[_u] call bcombat_fnc_task_clear;
} forEach _again;
{
	if (_x get "case" != "off") then { continue };
	private _u = _x get "u";
	[_u] call bcombat_fnc_task_clear;
	bcombat_order_ends_pause = false;
	[_u, _fire, bcombat_task_prio_return_fire, [_x get "e", 2]] call bcombat_fnc_task_set;
	[{ [_u] call _paused }, 3, 0.02] call BCT_waitUntil;
	call _give;
	sleep 1.2;
	[[_u] call _paused, "off: without the rule the pause outlasts the order"] call _say;
	bcombat_order_ends_pause = true;
} forEach _lanes;
{
	[_x get "u"] call bcombat_fnc_task_clear;
	{ if (!isNull _x) then { deleteVehicle _x; }; } forEach [_x get "u", _x get "boss", _x get "e"];
} forEach _lanes;
_saved params ["_detail", "_initiative", "_halt", "_cover", "_led"];
bcombat_degradation_distance = _detail;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = _initiative;
bcombat_allow_halt_cover = _halt;
bcombat_allow_cover = _cover;
bcombat_fnc_is_player_led = _led;
_out
