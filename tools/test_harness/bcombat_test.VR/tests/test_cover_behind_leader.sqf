// The prototype of the dev feature Body that lets a follower run to cover at once although his leader goes too
// (bcombat_cover_behind_leader). Pairs on a MOVE waypoint. The leader walks to his cover, which is what changes the plan of a
// man in his formation. The follower's way is clear for a direct run.
//   off      the switch is off: he walks first
//   none     no order: he runs, arrives and holds, and is back in his formation once let go
//   the rest a mission's order 0.6 s after his start: the run ends at once, bCombat lets go and the order stands
call compile preprocessFileLineNumbers "tests\cover_waypoint_helpers.sqf";
private _saved = [bcombat_degradation_distance, bcombat_allow_halt_cover, bcombat_dev_body, bcombat_cover_behind_leader, bcombat_allow_initiative];
bcombat_degradation_distance = -1;
bcombat_allow_halt_cover = false;
bcombat_allow_initiative = false;
bcombat_dev_body = true;
private _pairs = [];
{
	private _base = [900 + 300 * _forEachIndex, 6400, 0];
	private _u = [west, _base] call BCT_spawnUnit;
	private _p = (group _u) createUnit ["B_Soldier_F", _base vectorAdd [5, -5, 0], [], 0, "NONE"];
	(group _u) setBehaviour "AWARE";
	{ _x setDir 0; _x setUnitPos "UP"; _x allowFleeing 0; } forEach [_u, _p];
	_pairs pushBack createHashMapFromArray [["case", _x], ["u", _u], ["p", _p], ["base", _base]];
} forEach ["off", "none", "move", "move to leader's spot", "move to waypoint", "stop", "follow", "squad move", "speed 0"];
{ { [[_x] call BCT_waitUnitInit, "unit ready"] call BCT_assertTrue; } forEach [_x get "u", _x get "p"]; } forEach _pairs;
{ (group (_x get "u")) addWaypoint [(_x get "base") vectorAdd [0, 300, 0], 0]; } forEach _pairs;
[[{ _pairs findIf { !([_x get "p"] call bcombat_fnc_in_formation) || { !([_x get "u", waypointPosition [group (_x get "u"), 1]] call BCT_routePlan) } } < 0 }, 8] call BCT_waitUntil, "pairs on their way"] call BCT_assertTrue;
sleep 2;
// They stop where they are, so that every follower starts from rest.
{ (_x get "u") forceSpeed 0; } forEach _pairs;
[[{ _pairs findIf { vectorMagnitude velocity (_x get "p") > 0.2 || { !([_x get "p"] call bcombat_fnc_in_formation) } } < 0 }, 15] call BCT_waitUntil, "all stand"] call BCT_assertTrue;

private _began = {
	params ["_p", "_t0"];
	(_p getVariable ["bcombat_owner_log", []]) select { (_x select 0) >= _t0 && { (_x select 1) == "cover" } }
};
{
	private _case = _x get "case";
	private _u = _x get "u";
	private _p = _x get "p";
	private _from = getPosATL _p;
	private _leaderSpot = _u getPos [12, (_p getDir _u) + 40];
	// Away from his leader, so that nobody stands in the way.
	private _spot = _p getPos [11, _u getDir _p];
	_x set ["spot", _spot];
	_x set ["leaderSpot", _leaderSpot];
	_x set ["t0", time];
	bcombat_cover_behind_leader = _case != "off";
	isNil {
		// Two metres a second rules out the run and leaves the walk.
		_u forceSpeed 2;
		{
			_x params ["_man", "_spot"];
			private _s = [_man, objNull, false, "request", -1, bcombat_task_prio_cover] call bcombat_fnc_cover_situation;
			[[_s, [_spot, objNull, 0, createHashMap]] call bcombat_fnc_cover_dispatch, "move", _case + " accepted"] call BCT_assertEqual;
		} forEach [[_u, _leaderSpot], [_p, _spot]];
	};
	private _t0 = _x get "t0";
	[[{ (([_p, _t0] call _began) findIf { (_x select 2) == "moving" }) >= 0 }, 2, 0.02] call BCT_waitUntil, _case + " follower started"] call BCT_assertTrue;
	private _first = (([_p, _t0] call _began) select { (_x select 2) == "moving" }) param [0, [0, "", "", "", "", ""]];
	[_first select 4, ["direct hop", "doMove"] select (_case == "off"), format ["%1 first leg (%2)", _case, _first select 5]] call BCT_assertEqual;
	[[{ ([_u, _t0] call _began) findIf { (_x select 2) == "moving" && { (_x select 4) == "doMove" } } >= 0 }, 2, 0.02] call BCT_waitUntil, _case + " leader walks"] call BCT_assertTrue;
	if (_case in ["off", "none"]) then { continue };
	sleep 0.6;
	[[_p] call bcombat_fnc_hop_active, _case + " still running when the order comes"] call BCT_assertTrue;
	private _away = _from vectorAdd [-80, 20, 0];
	isNil {
		switch (_case) do {
			case "move": { _p doMove _away; };
			case "move to leader's spot": { _p doMove _leaderSpot; };
			case "move to waypoint": { _p doMove (waypointPosition [group _u, 1]); };
			case "stop": { doStop _p; };
			case "follow": { _p doFollow _u; };
			case "squad move": { [_u, _p] doMove _away; };
			case "speed 0": { _p forceSpeed 0; };
		};
	};
	// The brake holds him for a moment more.
	[[{ !([_p] call bcombat_fnc_hop_active) && { !([_p, "move"] call bcombat_fnc_owner_holds) } }, 1.5, 0.02] call BCT_waitUntil, _case + " ends the run"] call BCT_assertTrue;
	if (_case != "speed 0") then {
		[(([_p, _t0] call _began) findIf { (_x select 2) == "abandoned" && { (_x select 5) == "order replaced" } }) >= 0, _case + " taken for an order"] call BCT_assertTrue;
	};
	switch (_case) do {
		case "move"; case "move to leader's spot"; case "move to waypoint": {
			private _goal = switch (_case) do { case "move": { _away }; case "move to waypoint": { waypointPosition [group _u, 1] }; default { _leaderSpot }; };
			[[{ currentCommand _p == "MOVE" && { ((expectedDestination _p) select 0) distance2D _goal < 1 } }, 1] call BCT_waitUntil, _case + " stands"] call BCT_assertTrue;
		};
		case "stop": { [currentCommand _p, "STOP", "stop stands"] call BCT_assertEqual; };
		case "speed 0": { [getForcedSpeed _p, 0, "the mission's speed stands"] call BCT_assertEqual; };
		default { [[{ [_p] call bcombat_fnc_in_formation || { ((expectedDestination _p) param [1, ""]) == "LEADER PLANNED" } }, 2] call BCT_waitUntil, _case + " back with the squad"] call BCT_assertTrue; };
	};
} forEach _pairs;

private _none = _pairs select 1;
private _p = _none get "p";
[[{ [_p, _none get "t0"] call _began findIf { (_x select 2) == "holding" } >= 0 }, 8] call BCT_waitUntil, "the run arrives and he holds"] call BCT_assertTrue;
[_p distance2D (_none get "spot") <= 2.5, "he holds at his spot"] call BCT_assertTrue;
[([_p, _none get "t0"] call _began) findIf { (_x select 2) == "abandoned" }, -1, "his leader's leaving is no order"] call BCT_assertEqual;
{ [_x] call bcombat_fnc_task_rejoin; } forEach [_none get "u", _p];
[[{ [_p] call bcombat_fnc_in_formation }, 8] call BCT_waitUntil, "back in his formation"] call BCT_assertTrue;

{ [_x get "u"] call bcombat_fnc_task_clear; [_x get "p"] call bcombat_fnc_task_clear; } forEach _pairs;
[_pairs apply { [_x get "u", _x get "p"] }] call BCT_cleanup;
bcombat_degradation_distance = _saved select 0;
bcombat_allow_halt_cover = _saved select 1;
bcombat_dev_body = _saved select 2;
bcombat_cover_behind_leader = _saved select 3;
bcombat_allow_initiative = _saved select 4;
