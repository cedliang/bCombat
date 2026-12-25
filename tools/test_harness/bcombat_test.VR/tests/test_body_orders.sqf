// Where a run to cover meets the rule that an order ends the pause a soldier makes to fire.
//   O1: A running soldier pauses to fire and is given a cover behind him in the same frame. The hop takes him over in his run,
//       the pause's speed limit does not refuse it, and none is left on him.
//   Held in cover by a speed cap while nobody leads his squad, he fires at an enemy he sees:
//   O2: The new leader is named and orders him elsewhere in that frame. The cap goes, no pause to fire takes its place,
//       and the order stands.
//   O3: The new leader is named and says nothing. The hold becomes the ordinary STOP. That is bCombat's own order: it is
//       not read as somebody else's.
//   O4: A mission's forceSpeed 0 during the hold ends it and stays.

call compile preprocessFileLineNumbers "tests\moving_start_helpers.sqf";
private _names = ["bcombat_degradation_distance", "bcombat_player_positions_until", "bcombat_allow_smoke_grenades", "bcombat_allow_driven_movement",
	"bcombat_allow_initiative", "bcombat_allow_halt_cover"];
private _saved = _names apply { [_x, missionNamespace getVariable _x] };
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_smoke_grenades = false;
bcombat_allow_driven_movement = true;
bcombat_allow_initiative = false;
bcombat_allow_halt_cover = false;

private _base = [9000, 3300, 0];
private _cleanup = [];
private _enemyAt = {
	private _e = (createGroup [east, true]) createUnit ["O_Soldier_F", _this, [], 0, "CAN_COLLIDE"];
	_e allowDamage false;
	_e disableAI "ALL";
	removeAllWeapons _e;
	_cleanup pushBack _e;
	_e
};
private _fire = "bcombat_fnc_task_fire";

// ============================================================================
// O2 to O4: held without a leader
// ============================================================================
private _lanes = ["O2", "O3", "O4"] apply {
	private _at = _base vectorAdd [150 * count _cleanup / 5, 0, 0];
	private _u = [west, _at] call BCT_spawnUnit;
	private _g = group _u;
	private _chief = _g createUnit ["B_Soldier_F", _at vectorAdd [0, -90, 0], [], 0, "CAN_COLLIDE"];
	private _mate = _g createUnit ["B_Soldier_F", _at vectorAdd [0, -150, 0], [], 0, "CAN_COLLIDE"];
	_cleanup append [_u, _chief, _mate, createVehicle ["Land_CncWall4_F", _at vectorAdd [0, -87, 0], [], 0, "CAN_COLLIDE"]];
	private _e = (_at vectorAdd [0, 75, 0]) call _enemyAt;
	_u setPosATL _at;
	_u setDir 0;
	{ _x allowFleeing 0; } forEach [_u, _chief, _mate];
	{ _x disableAI "PATH"; _x disableAI "FIREWEAPON"; } forEach [_chief, _mate];
	_u allowDamage false;
	_u disableAI "FSM"; // no reaction of his own
	_u disableAI "PATH"; // until he is held, or he walks to his place in the formation
	_g selectLeader _chief;
	_g setBehaviour "COMBAT";
	_g setCombatMode "YELLOW";
	_g enableAttack false;
	createHashMapFromArray [["label", _x], ["u", _u], ["g", _g], ["chief", _chief], ["mate", _mate], ["e", _e], ["at", _at], ["goal", _at vectorAdd [40, -10, 0]], ["paused", false]]
};
{ [[_x get "u"] call BCT_waitUnitInit, format ["%1: unit init", _x get "label"]] call BCT_assertTrue; } forEach _lanes;
sleep 1;
isNil {
	{
		private _u = _x get "u";
		_u enableAI "PATH";
		(_x get "chief") setDamage 1;
		// As the end of a cover move does it: held first, then the hold with its reviews.
		[_u, _x get "mate", _x get "at", []] call bcombat_fnc_cover_claim_move;
		[_u, getPosATL _u] call bcombat_fnc_cover_lock;
		[_u, time + 60, time + 60] call bcombat_fnc_cover_hold_begin;
		_u reveal [_x get "e", 4];
	} forEach _lanes;
};
// Each fire task ends by itself after a few seconds, so it is given again until he has fired.
BCT_boShots = [];
{ (_x get "u") addEventHandler ["Fired", { BCT_boShots pushBack (_this select 0); }]; } forEach _lanes;
private _until = time + 12;
while { time < _until && { _lanes findIf { !((_x get "u") in BCT_boShots) || { ([_x get "u"] call bcombat_fnc_task_get_name) != _fire } } >= 0 } } do {
	{
		private _u = _x get "u";
		if !([_u] call bcombat_fnc_has_task) then { [_u, _fire, bcombat_task_prio_return_fire, [_x get "e", 2]] call bcombat_fnc_task_set; };
	} forEach _lanes;
	sleep 0.05;
};
{
	private _u = _x get "u";
	private _what = format ["%1 (task %2, speed %3, command %4, shots %5, nobody leads %6)", _x get "label", [_u] call bcombat_fnc_task_get_name, getForcedSpeed _u, currentCommand _u,
		{ _x == _u } count BCT_boShots, [_u] call bcombat_fnc_is_leaderless];
	[_u in BCT_boShots, _what + ": he fires from the hold"] call BCT_assertTrue;
	[[_u] call bcombat_fnc_cover_locked && { [_u] call bcombat_fnc_is_leaderless }, _what + ": held, and nobody leads"] call BCT_assertTrue;
	[isNil { _u getVariable "bcombat_stop_ai_state" } && { !(_u getVariable ["bcombat_fire_stopped", false]) }, _what + ": no pause on top of the hold"] call BCT_assertTrue;
	[(_u getVariable ["bcombat_order_given", []]) isEqualTo [], _what + ": the hold reads as nobody's order"] call BCT_assertTrue;
} forEach _lanes;
isNil {
	{
		private _u = _x get "u";
		if ((_x get "label") in ["O2", "O3"]) then { (_x get "g") selectLeader (_x get "mate"); };
		if ((_x get "label") == "O2") then { _u doMove (_x get "goal"); };
		if ((_x get "label") == "O4") then { _u forceSpeed 0; };
	} forEach _lanes;
};
private _t = time;
while { time < _t + 4 } do {
	{
		private _u = _x get "u";
		if (!("free" in _x) && { !([_u] call bcombat_fnc_cover_locked) }) then { _x set ["free", time - _t]; };
		if (_u getVariable ["bcombat_fire_stopped", false]) then { _x set ["paused", true]; };
		private _given = _u getVariable ["bcombat_order_given", []];
		if (_given isNotEqualTo [] && { !("given" in _x) }) then { _x set ["given", +_given]; };
		if (currentCommand _u == "STOP") then { _x set ["stop", true]; };
		// He is asked to fire on, as an enemy in view would have him do.
		if !([_u] call bcombat_fnc_has_task) then { [_u, _fire, bcombat_task_prio_return_fire, [_x get "e", 2]] call bcombat_fnc_task_set; };
	} forEach _lanes;
	sleep 0.02;
};
{
	private _u = _x get "u";
	private _label = _x get "label";
	private _what = format ["%1 (free after %2 s, speed %3, command %4, plan %5, order noted %6, %7 m from his cover, task %8, log %9)", _label, _x getOrDefault ["free", -1], getForcedSpeed _u,
		currentCommand _u, expectedDestination _u, _x getOrDefault ["given", []], (_u distance2D (_x get "at")) toFixed 1, [_u] call bcombat_fnc_task_get_name, (([_u] call BCT_ownerEntries) select { (_x select 1) == "cover" }) apply { _x select [2, 4] }];
	diag_log text format ["[BCOMBAT_TEST] INFO test_body_orders %1", _what];
	[(_x getOrDefault ["free", 9]) < 1, _what + ": the hold is over within a second"] call BCT_assertTrue;
	switch (_label) do {
		case "O2": {
			[((expectedDestination _u) select 0) distance2D (_x get "goal") < 1, _what + ": the order stands"] call BCT_assertTrue;
			[_x get "paused", _what + ": no pause to fire holds him up"] call BCT_assertFalse;
			// When he takes the first step is Arma's: 3 to 6 s for a man who is firing (docs/research/order_delay.md).
			[getForcedSpeed _u, -1, _what + ": and his speed is free"] call BCT_assertEqual;
		};
		case "O3": {
			[_x getOrDefault ["stop", false], _what + ": the hold becomes a STOP"] call BCT_assertTrue;
			["given" in _x, _what + ": which is not somebody else's order"] call BCT_assertFalse;
		};
		case "O4": { [getForcedSpeed _u, 0, _what + ": the mission's 0 stays"] call BCT_assertEqual; };
	};
	[_u] call bcombat_fnc_task_clear;
} forEach _lanes;

// ============================================================================
// O1: taken over out of a pause
// ============================================================================
private _from = _base vectorAdd [0, 500, 0];
private _u = [_from, "run"] call BCT_msRunner;
_cleanup pushBack _u;
_u allowDamage false;
_u disableAI "FSM";
// Out of his sight until he runs. In 3 of 100 runs he saw the enemy ahead by himself, lay down and never ran.
private _e = (_from vectorAdd [0, -700, 0]) call _enemyAt;
[[_u, 8] call BCT_waitUnitInit, "O1: unit init"] call BCT_assertTrue;
(group _u) setCombatMode "BLUE";
private _rec = createHashMapFromArray [["label", "O1"], ["unit", _u], ["bearing", 135], ["dist", 6]];
[_u] call BCT_msRun;
[[{ [_u, true] call BCT_msSteady && { (toLowerANSI animationState _u) find "percmtac" < 0 } }, 20, 0.02] call BCT_waitUntil, "O1: a steady run"] call BCT_assertTrue;
_e setPosATL (_from vectorAdd [0, 130, 0]);
(group _u) setCombatMode "YELLOW";
(group _u) setSpeedMode "LIMITED"; // every pause is a full one, on the move as well
_u reveal [_e, 4];
// Asked in the frame the pause has taken his speed, before he has slowed down.
BCT_boRec = _rec;
BCT_boSaw = [];
private _eh = addMissionEventHandler ["EachFrame", {
	private _u = BCT_boRec get "unit";
	if ("asked" in BCT_boRec) then { [_u, BCT_boRec] call BCT_msSample; };
	if ("asked" in BCT_boRec || { !(_u getVariable ["bcombat_fire_stopped", false]) }) exitWith {};
	BCT_boSaw = [getForcedSpeed _u, vectorMagnitude velocity _u];
	_u setVariable ["bcombat_owner_log", []];
	private _dir = getDir _u + 135;
	private _goal = (getPosATL _u) vectorAdd [6 * sin _dir, 6 * cos _dir, 0];
	_goal set [2, 0];
	BCT_boRec set ["goal", _goal];
	BCT_boRec set ["asked", time];
	BCT_boRec set ["accepted", [_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_goal, objNull, 2, createHashMap], objNull, "incoming fire"]] call bcombat_fnc_task_set];
}];
[_u, _fire, bcombat_task_prio_return_fire, [_e, 2]] call bcombat_fnc_task_set;
[{ ((_rec getOrDefault ["hop", createHashMap]) getOrDefault ["result", ""]) != "" }, 8, 0.02] call BCT_waitUntil;
sleep 0.3;
removeMissionEventHandler ["EachFrame", _eh];
private _hop = _rec getOrDefault ["hop", createHashMap];
private _what = format ["O1 (paused at speed limit %1 and %2, hop %3, log %4)", BCT_boSaw, _rec getOrDefault ["accepted", "not asked"], _hop getOrDefault ["result", "none"], [_u] call BCT_msNotes];
diag_log text format ["[BCOMBAT_TEST] INFO test_body_orders %1", _what];
[(BCT_boSaw param [0, -1]) == bcombat_fire_pause_speed && { (BCT_boSaw param [1, 0]) >= bcombat_hop_moving_speed }, _what + ": fixture, paused while he still runs"] call BCT_assertTrue;
["takeover" in _hop && { (_hop getOrDefault ["result", ""]) == "arrived" }, _what + ": taken over and there"] call BCT_assertTrue;
[isNil { _u getVariable "bcombat_stop_ai_state" } && { !(_u getVariable ["bcombat_fire_stopped", false]) }, _what + ": nothing of the pause is left"] call BCT_assertTrue;
[_u] call bcombat_fnc_task_clear;
[{ !([_u] call bcombat_fnc_has_task) }, 4, 0.05] call BCT_waitUntil;
sleep 0.2;
// The runner's gait is a cap of the mission's (4 m/s): beneath the pause and the hop it is still that one.
[[getForcedSpeed _u, ["MOVE", "PATH", "TARGET", "AUTOTARGET"] select { !(_u checkAIFeature _x) }], [4, []], _what + ": his own speed limit is back, and nothing is off"] call BCT_assertEqual;

[_cleanup] call BCT_cleanup;
{ missionNamespace setVariable _x; } forEach _saved;
BCT_boShots = nil;
BCT_boRec = nil;
BCT_boSaw = nil;
