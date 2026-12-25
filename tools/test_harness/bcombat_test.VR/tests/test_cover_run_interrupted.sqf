// A mission's order comes during a run to cover, and something else ends the run in the same moment. The order stands.
// Pairs in formation. The follower makes his first direct run, either behind a leader who goes to cover too ("behind", with a
// doMove of his own) or past one who stays ("first").
//   grenade   the run already brakes for the order when an enemy's grenade lands beside him
//   wound     a wound to his legs comes with the order
//   cover off the mission takes his cover from him while the run brakes for the order
//   get out   control: a grenade and no order. He is let go to the engine and does not go on to his cover.
call compile preprocessFileLineNumbers "tests\cover_waypoint_helpers.sqf";
private _names = ["bcombat_degradation_distance", "bcombat_allow_halt_cover", "bcombat_allow_initiative"];
private _saved = _names apply { missionNamespace getVariable _x };
bcombat_degradation_distance = -1;
bcombat_allow_halt_cover = false;
bcombat_allow_initiative = false;

private _enemy = [east, [7600, 7600, 0]] call BCT_spawnUnit;
_enemy disableAI "ALL";
private _men = [];
private _lanes = [];
{
	private _kind = _x;
	private _row = _forEachIndex;
	{
		private _base = [1000 + 300 * _forEachIndex, 6400 + 700 * _row, 0];
		private _u = [west, _base] call BCT_spawnUnit;
		private _p = (group _u) createUnit ["B_Soldier_F", _base vectorAdd [5, -5, 0], [], 0, "NONE"];
		(group _u) setBehaviour "AWARE";
		{ _x setDir 0; _x setUnitPos "UP"; _x allowFleeing 0; } forEach [_u, _p];
		_men append [_u, _p];
		_lanes pushBack [_u, _p, _kind, _x, _base, format ["%1, %2", _kind, _x]];
	} forEach ["grenade", "wound", "cover off", "get out"];
} forEach ["behind", "first"];
{ [[_x] call BCT_waitUnitInit, "unit ready"] call BCT_assertTrue; } forEach _men;
{ _x params ["_u", "", "", "", "_base"]; (group _u) addWaypoint [_base vectorAdd [0, 300, 0], 0]; } forEach _lanes;
sleep 3;
{ (_x select 0) forceSpeed 0; } forEach _lanes;
[[{ _lanes findIf { _x params ["_u", "_p"]; vectorMagnitude velocity _p > 0.2 || { formationLeader _p != _u } || { !([_p] call bcombat_fnc_in_formation) } } < 0 }, 15] call BCT_waitUntil, "all stand in formation"] call BCT_assertTrue;

private _jobs = _lanes apply {
	[_x, _enemy] spawn {
		params ["_lane", "_enemy"];
		_lane params ["_u", "_p", "_kind", "_case", "", "_label"];
		private _spot = _p getPos [11, _u getDir _p];
		private _away = _p getPos [70, _p getDir _u];
		private _behind = _kind == "behind";
		isNil {
			if (_behind) then { _u forceSpeed 2; };
			{
				_x params ["_man", "_goal"];
				[[_man, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_goal, objNull, 0, createHashMap], objNull, "request"]] call bcombat_fnc_task_set, _label + ": accepted"] call BCT_assertTrue;
			} forEach ([[_p, _spot]] + ([[], [[_u, _u getPos [12, (_p getDir _u) + 40]]]] select _behind));
		};
		private _hop = createHashMap;
		private _running = [{
			_hop = _p getVariable ["bcombat_hop", createHashMap];
			(_hop getOrDefault ["runAt", -1]) >= 0
		}, 4, 0.01] call BCT_waitUntil;
		[_running && { ("ordered" in _hop) isEqualTo _behind }, format ["%1: on his run (own move: %2)", _label, "ordered" in _hop]] call BCT_assertTrue;
		if (!_running) exitWith {};
		sleep 0.3;
		isNil {
			if (_case != "get out") then { _p doMove _away; };
			if (_case == "wound") then { _p setHitPointDamage ["HitLegs", 0.7]; };
		};
		if (_case in ["grenade", "cover off"]) then {
			[[{ (_hop get "braking") == "order" }, 1, 0.01] call BCT_waitUntil, _label + ": the run brakes for the order"] call BCT_assertTrue;
		};
		isNil {
			if (_case == "cover off") exitWith { _p disableAI "COVER"; };
			if !(_case in ["grenade", "get out"]) exitWith {};
			private _g = createVehicle ["GrenadeHand", [7100, 7200, 0], [], 0, "CAN_COLLIDE"];
			[_p, _g, _enemy, 2] call bcombat_fnc_grenade_evade;
			deleteVehicle _g;
		};
		[[{ !([_p] call bcombat_fnc_hop_active) && { !([_p, "move"] call bcombat_fnc_owner_holds) } }, 1.5, 0.02] call BCT_waitUntil, _label + ": bCombat lets go"] call BCT_assertTrue;
		private _left = _p distance2D _away;
		if (_case == "get out") exitWith {
			sleep 1;
			[_hop get "result", "grenade", _label + ": the run ended for the grenade"] call BCT_assertEqual;
			[((expectedDestination _p) select 0) distance2D _spot > 1, _label + ": no longer on his way to the cover"] call BCT_assertTrue;
		};
		sleep 0.5;
		[[_p, _away] call BCT_routePlan, format ["%1: the order stands (%2, %3)", _label, currentCommand _p, expectedDestination _p]] call BCT_assertTrue;
		// A limp makes a metre a second.
		[[{ _p distance2D _away < _left - 3 }, 9, 0.1] call BCT_waitUntil, _label + ": and he carries it out"] call BCT_assertTrue;
		[[_p, _away] call BCT_routePlan, format ["%1: it still stands (%2, %3)", _label, currentCommand _p, expectedDestination _p]] call BCT_assertTrue;
	}
};
waitUntil { sleep 0.1; _jobs findIf { !scriptDone _x } < 0 };
{ [_x] call bcombat_fnc_task_clear; } forEach _men;
[_men + [_enemy]] call BCT_cleanup;
{ missionNamespace setVariable [_x, _saved select _forEachIndex]; } forEach _names;
