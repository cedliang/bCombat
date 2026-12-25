// A soldier takes cover while his squad has no leader: Arma takes no order from him until it has named the next one.
//
// Held in cover under the dead leader for LLC_HOLD seconds, then:
// A  an AI leads: the ordinary STOP, his speed free again
// B  a mission switches PATH off during the hold: it stays off
// C  PATH was off before the request: he is not moved and PATH stays off
// D  a mission had him walk (forceSpeed) before the leader fell on the way: he has that pace again
// E  a mission caps his speed during the hold: he is released and the cap stays
// F  a mission poses him (ANIM off) during the hold: he is released and his speed is free
// G  he throws a smoke during the hold: no cap is left
// H  a player leads and orders a Move in the same frame
// I  a player leads and orders Stop in the same frame
// J  a player leads and orders a return to formation in the same frame
// K  a second, better cover: he hops there and is held again
// L  he dies in the hold
// M  the part is switched off in the hold (bcombat_leaderless_cover)
// O  he had a MOVE on the squad's waypoint when the leader fell
// N  the leader lives: the ordinary STOP from the start
private _base = [2600, 1500, 0];
LLC_HOLD = 9;
private _names = ["bcombat_allow_smoke_grenades", "bcombat_degradation_distance", "bcombat_allow_driven_movement", "bcombat_allow_player_group_cover", "bcombat_leaderless_cover"];
private _saved = _names apply { [_x, missionNamespace getVariable _x] };
bcombat_degradation_distance = -1;
bcombat_allow_driven_movement = true;
bcombat_allow_player_group_cover = true;
call BCT_beginThrowControl;
private _eligible = bcombat_fnc_hop_eligibility;
LLC_eligible = _eligible;
bcombat_fnc_hop_eligibility = {
	if ((_this select 0) getVariable ["LLC_nohop", false]) exitWith { ["disabled"] };
	_this call LLC_eligible
};
private _playerLed = bcombat_fnc_is_player_led;
LLC_players = [];
bcombat_fnc_is_player_led = {
	params [["_u", objNull, [objNull]]];
	!isNull _u && { (leader _u) in LLC_players }
};

LLC_cleanup = [];
private _lanes = [];
{
	private _start = _base vectorAdd [300 * (_forEachIndex mod 7), 450 * floor (_forEachIndex / 7), 0];
	private _u = [west, _start] call BCT_spawnUnit;
	_u setPosATL _start;
	private _g = group _u;
	private _l = _g createUnit ["B_Soldier_F", _start vectorAdd [0, [90, 15] select (_x == "N"), 0], [], 0, "CAN_COLLIDE"];
	private _m = _g createUnit ["B_Soldier_F", _start vectorAdd [54, 0, 0], [], 0, "CAN_COLLIDE"];
	private _s = [east, _start vectorAdd [0, 300, 0]] call BCT_spawnUnit;
	// Nobody sees the leader fall, which would name the next one within seconds.
	LLC_cleanup append [_u, _l, _m, _s, createVehicle ["Land_CncWall4_F", _start vectorAdd [0, 87, 0], [], 0, "CAN_COLLIDE"]];
	_l setRank "LIEUTENANT";
	_m setRank "SERGEANT";
	_g selectLeader _l;
	_s setDir 180;
	// A grenade of his would send a soldier out of his hold.
	{ if ("grenade" in toLowerANSI _x || { "smoke" in toLowerANSI _x }) then { _s removeMagazines _x; }; } forEach magazines _s;
	{ _s disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FIREWEAPON"];
	{ _x allowFleeing 0; } forEach [_u, _l, _m, _s];
	{ _x allowDamage false; } forEach [_u, _s];
	_g setBehaviour "COMBAT";
	_g setCombatMode "BLUE";
	{ _x disableAI "PATH" } forEach [_u, _l, _m];
	if (_x == "O") then { (_g addWaypoint [_start vectorAdd [0, 700, 0], 0]) setWaypointType "MOVE"; };
	_u setVariable ["LLC_nohop", _x == "D"];
	// In COMBAT Arma led 3 in 100 of them away to the north on their 7 m, and more lay down on the way.
	if (_x == "D") then { { _x disableAI "AUTOCOMBAT"; } forEach units _g; _g setBehaviour "AWARE"; };
	_lanes pushBack createHashMapFromArray [["label", _x], ["u", _u], ["l", _l], ["m", _m], ["s", _s], ["g", _g], ["far", 0], ["to", 0]];
} forEach ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M", "N", "O"];
{ [[_x get "u"] call BCT_waitUnitInit, format ["%1: unit init", _x get "label"]] call BCT_assertTrue; } forEach _lanes;
sleep 4;

// CBA stores this code at registration. Stamp the actual hop, including K's second move.
LLC_tick = bcombat_fnc_hop_tick;
bcombat_fnc_hop_tick = {
	(_this select 0) set ["LLC_frame", diag_frameNo];
	_this call LLC_tick
};
BCT_frameLanes = _lanes apply { [_x get "label", _x get "u"] };
LLC_ask = {
	params ["_lane", "_goal"];
	private _u = _lane get "u";
	private _s = _lane get "s";
	LLC_cleanup pushBack createVehicle ["Land_CncWall4_F", _goal vectorAdd [0, 1.45, 0], [], 0, "CAN_COLLIDE"];
	_s setPosATL (_goal vectorAdd [0, 18, 0]);
	(_lane get "g") reveal [_s, 4];
	private _meta = createHashMapFromArray [["threatASL", (getPosASL _s) vectorAdd [0, 0, 1.4]]];
	_lane set ["goal", _goal];
	_lane set ["ok", [_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_goal, objNull, 2, _meta], _s, "incoming fire"]] call bcombat_fnc_task_set];
};
// The leaders fall. In D he falls once the soldier is under way.
isNil { { if !((_x get "label") in ["D", "N"]) then { (_x get "l") setDamage 1; }; } forEach _lanes; };
sleep 1;
isNil {
	{
		private _u = _x get "u";
		private _label = _x get "label";
		if (_label != "C") then { _u enableAI "PATH"; };
		// Fast enough for the ten seconds he has, of which Arma can let six pass before his first step.
		if (_label == "D") then { _u forceSpeed 3; };
		_x set ["from", getPosATL _u];
		[_x, (getPosATL _u) vectorAdd [[9, 7] select (_label == "D"), 0, 0]] call LLC_ask;
	} forEach _lanes;
};
private _story = { params ["_u"]; ([_u] call BCT_ownerEntries) apply { [(_x select 0) toFixed 1] + (_x select [2, 4]) } };
private _lane = { params ["_label"]; _lanes select (_lanes findIf { (_x get "label") == _label }) };
private _walkers = _lanes select { (_x get "label") != "C" };
[{
	{
		private _u = _x get "u";
		// An order that Arma has not begun is lost with the leader, and half the time a soldier takes more than a second to begin.
		if ((_x get "label") == "D" && { alive (_x get "l") } && { _u distance2D (_x get "goal") < ((_x get "from") distance2D (_x get "goal")) - 1 }) then {
			(_x get "l") setDamage 1;
			_x set ["fell", _u distance2D (_x get "goal")];
		};
		if (isNil { _x get "at" } && { _u distance2D (_x get "goal") < 2 } && { !([_u] call bcombat_fnc_cover_moving) }) then {
			_x set ["at", getPosATL _u];
			_x set ["there", time];
		};
		// The first command shows a frame or two after it.
		if (time - (_x getOrDefault ["there", time]) > 0.2 && { isNil { _x get "seen" } }) then { _x set ["seen", [getForcedSpeed _u, currentCommand _u]]; };
	} forEach _walkers;
	_walkers findIf { isNil { _x get "seen" } } < 0
}, 12, 0.05] call BCT_waitUntil;
{
	[!isNil { _x get "at" }, format ["%1: he should reach the cover (%2 m off, %3)", _x get "label", ((_x get "u") distance2D (_x get "goal")) toFixed 1, [_x get "u"] call _story]] call BCT_assertTrue;
	if (isNil { _x get "at" }) then { _x set ["at", getPosATL (_x get "u")]; };
} forEach _walkers;
diag_log format ["[BCOMBAT_TEST] INFO test_leaderless_cover: cap and command in the hold %1", _walkers apply { [_x get "label", _x getOrDefault ["seen", []]] }];
[(("D" call _lane) getOrDefault ["fell", 0]) > 2.5, format ["D: fixture, the leader falls while he is on his way (%1 m left)", ("D" call _lane) getOrDefault ["fell", 0]]] call BCT_assertTrue;
[("N" call _lane) getOrDefault ["seen", []], [-1, "STOP"], "N: under a living leader the hold is a STOP without a cap"] call BCT_assertEqual;

private _watch = {
	params ["_which", "_seconds"];
	private _until = time + _seconds;
	while { time < _until } do {
		{
			if ((_x get "label") in _which) then {
				_x set ["far", (_x get "far") max ((_x get "u") distance2D (_x get "at"))];
			};
		} forEach _walkers;
		sleep 0.05;
	};
};
[(("O" call _lane) getOrDefault ["seen", []]) param [1, ""], "MOVE", "O: fixture, the command he had"] call BCT_assertEqual;
private _still = ["A", "B", "D", "G", "H", "I", "J", "M", "O"];
private _stood = {
	{
		private _in = _x;
		private _e = _in call _lane;
		[(_e get "far") < 1.5, format ["%1: he should stay at the cover while nobody leads (%2 m away, %3)", _in, (_e get "far") toFixed 1, [_e get "u"] call _story]] call BCT_assertTrue;
		[!alive leader (_e get "g"), format ["%1: fixture, nobody leads yet", _in]] call BCT_assertTrue;
	} forEach _this;
};
[_still + ["K"], 2] call _watch;

// In the hold.
private _unit = { (_this call _lane) get "u" };
isNil {
	("B" call _unit) disableAI "PATH";
	("E" call _unit) forceSpeed 2;
	("F" call _unit) disableAI "ANIM";
	("L" call _unit) allowDamage true;
	("L" call _unit) setDamage 1;
	private _g = "G" call _unit;
	_g addMagazine "SmokeShell";
	private _threw = [_g, "bcombat_fnc_task_throw", bcombat_task_prio_throw, [_g, ("G" call _lane) get "s", "smoke"] call BCT_throwArgs] call bcombat_fnc_task_set;
	[_threw, "G: the throw should start"] call BCT_assertTrue;
	private _k = "K" call _lane;
	_k set ["second", (getPosATL (_k get "u")) vectorAdd [0, -8, 0]];
	[_k, _k get "second"] call LLC_ask;
};
[_still, LLC_HOLD - 2] call _watch;
_still call _stood;
[("B" call _unit) checkAIFeature "PATH", "B: the mission's PATH lock should stay"] call BCT_assertFalse;
[getForcedSpeed ("E" call _unit), 2, 0.01, "E: the mission's new cap should stay"] call BCT_assertNear;
[getForcedSpeed ("F" call _unit), -1, "F: a posed soldier should have no cap"] call BCT_assertEqual;
private _second = ("K" call _unit) distance2D (("K" call _lane) get "second");
[_second < 2, format ["K: he should be held at the second cover (%1 m off)", _second toFixed 1]] call BCT_assertTrue;

// C never moved.
private _c = "C" call _lane;
[(_c get "u") distance2D (_c get "from") < 1, "C: he should not be moved"] call BCT_assertTrue;
[(_c get "u") checkAIFeature "PATH", "C: the mission's PATH lock should stay"] call BCT_assertFalse;

// The next leaders, a player in H, I and J with an order in the same frame.
isNil {
	{
		_x params ["_label"];
		private _e = _label call _lane;
		if (_label in ["H", "I", "J"]) then { LLC_players pushBack (_e get "m"); };
		(_e get "g") selectLeader (_e get "m");
		_e set ["named", time];
	} forEach ["A", "B", "D", "G", "H", "I", "J", "O"];
	("H" call _lane) set ["order", (getPosATL ("H" call _unit)) vectorAdd [0, -40, 0]];
	("H" call _unit) doMove (("H" call _lane) get "order");
	doStop ("I" call _unit);
	("J" call _unit) doFollow (("J" call _lane) get "m");
};
[{
	{
		// If the threat is lost by then, the hold ends in the same frame as any other would, and only the log shows the STOP.
		private _stop = ([_x get "u", "retained"] call BCT_ownerEntries) select { (_x select [4, 2]) isEqualTo ["doStop", "leader named"] };
		if (isNil { _x get "stop" } && { _stop isNotEqualTo [] }) then { _x set ["stop", time - (_x get "named")]; };
	} forEach [("A" call _lane)];
	!isNil { ("A" call _lane) get "stop" }
}, 1, 0] call BCT_waitUntil;
[!isNil { ("A" call _lane) get "stop" }, format ["A: under a new leader the hold should be a STOP within a second (named %1, %2)", ("A" call _lane) get "named", ["A" call _unit] call _story]] call BCT_assertTrue;
[getForcedSpeed ("M" call _unit) > 0, "M: fixture, still held"] call BCT_assertTrue;
bcombat_leaderless_cover = 0;
sleep 1;
{
	[getForcedSpeed (_x call _unit), -1, format ["%1: his speed should be his own again", _x]] call BCT_assertEqual;
} forEach ["A", "B", "G", "H", "I", "J", "K", "M", "O"];
[getForcedSpeed ("D" call _unit), 3, 0.01, "D: he should have the mission's pace again"] call BCT_assertNear;
[("B" call _unit) checkAIFeature "PATH", "B: the mission's PATH lock should stay after the hold"] call BCT_assertFalse;
diag_log format ["[BCOMBAT_TEST] INFO test_leaderless_cover: STOP after %1 s, commands %2", ("A" call _lane) getOrDefault ["stop", -1],
	["A", "B", "D", "G", "H", "I", "J", "K", "M", "O"] apply { [_x, currentCommand (_x call _unit), [_x call _unit, "move"] call bcombat_fnc_owner_holds] }];
[currentCommand ("H" call _unit), "MOVE", "H: the player's Move should stand"] call BCT_assertEqual;
[currentCommand ("I" call _unit), "STOP", "I: the player's Stop should stand"] call BCT_assertEqual;
[currentCommand ("J" call _unit) != "STOP", "J: a return to formation should not end in a STOP"] call BCT_assertTrue;
{
	[[_x call _unit, "move"] call bcombat_fnc_owner_holds, format ["%1: the hold should be over", _x]] call BCT_assertFalse;
} forEach ["E", "F", "H", "I", "J", "M"];
[isNil { ("L" call _unit) getVariable "bcombat_cover_pause" }, "L: nothing is owed to a dead man"] call BCT_assertTrue;
sleep 5;
private _h = "H" call _lane;
private _left = (_h get "u") distance2D (_h get "order");
[_left < 34, format ["H: he should be on his way (%1 of 40 m left)", _left toFixed 1]] call BCT_assertTrue;
[currentCommand ("I" call _unit), "STOP", "I: the player's Stop should still stand"] call BCT_assertEqual;
private _j = ("J" call _unit) distance2D (("J" call _lane) get "at");
[_j > 2, format ["J: he should be back in formation (%1 m from the cover)", _j toFixed 1]] call BCT_assertTrue;

isNil { BCT_frameLanes = []; bcombat_fnc_hop_tick = LLC_tick; };
bcombat_fnc_hop_eligibility = _eligible;
bcombat_fnc_is_player_led = _playerLed;
call BCT_endThrowControl;
{ missionNamespace setVariable _x; } forEach _saved;
[LLC_cleanup] call BCT_cleanup;
LLC_cleanup = nil;
LLC_players = nil;
