// The squad's active waypoint changes while its leader walks to cover, with hops along a route and without. The opponent is known all
// along, so a stock leader walks as well and the two can be compared. In the case name:
//   new      a MOVE waypoint the other way is added and made current
//   shift    the active MOVE waypoint is dragged there
//   hold     the active MOVE becomes HOLD at his start
//   none     nothing changes; the active MOVE leads on past the cover
// Rows: how long after the edit his plan leaves the cover spot, the cover walk ends, and he is on his way.
MX_request = bcombat_fnc_route_request;
bcombat_fnc_route_request = { if ((_this select 0) getVariable ["MX_steer", true]) then { _this call MX_request } else { createHashMapFromArray [["points", []], ["why", "stock"]] } };
// "now" runs him along a route from the start; otherwise only once the engine has held him.
if ("now" in _case) then { bcombat_route_first_wait = 0; bcombat_route_wait = 0 };
bcombat_allowed_sides = [west];
bcombat_allow_smoke_grenades = false;
private _all = [];
private _recs = [];
for "_i" from 0 to 11 do {
	private _on = (_i + _rotation) mod 2 == 0;
	private _start = [900 + (_i mod 4) * 1900, 900 + floor (_i / 4) * 2300, 0];
	private _goal = _start vectorAdd [18, 0, 0];
	_all pushBack createVehicle ["Land_CncWall4_F", _goal vectorAdd [0, 1.45, 0], [], 0, "CAN_COLLIDE"];
	private _u = [west, _start] call BCT_spawnUnit;
	_u setPosATL _start;
	private _m = (group _u) createUnit ["B_Soldier_F", _start vectorAdd [-6, -6, 0], [], 0, "NONE"];
	private _s = [east, _start vectorAdd [0, 40, 0]] call BCT_spawnUnit;
	{ _s disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FIREWEAPON"];
	{ _x allowDamage false; _x setVariable ["MX_steer", _on]; _all pushBack _x } forEach [_u, _m, _s];
	(group _u) setBehaviour "AWARE";
	(group _u) setCombatMode "GREEN";
	(group _u) reveal [_s, 4];
	private _wp = (group _u) addWaypoint [_start vectorAdd [120, 0, 0], 0];
	_wp setWaypointType "MOVE";
	_u forceSpeed 0;
	_recs pushBack createHashMapFromArray [["u", _u], ["m", _m], ["s", _s], ["on", _on], ["start", _start], ["goal", _goal], ["wp", _wp],
		["case", _case], ["edit", -1], ["plan", -1], ["over", -1], ["west", -1], ["peak", 0], ["steered", 0]];
};
sleep 4;
isNil {
	{
		private _rec = _x;
		private _u = _rec get "u";
		_u forceSpeed -1;
		private _meta = createHashMapFromArray [["threatASL", (getPosASL (_rec get "s")) vectorAdd [0, 0, 1.4]]];
		[_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_rec get "goal", objNull, 2, _meta], _rec get "s", "hit"]] call bcombat_fnc_task_set;
		_rec set ["t0", time];
		[{
			params ["_rec", "_handle"];
			private _u = _rec get "u";
			if (isNull _u) exitWith { [_handle] call CBA_fnc_removePerFrameHandler };
			private _start = _rec get "start";
			private _case = _rec get "case";
			private _dx = (getPosATL _u select 0) - (_start select 0);
			_rec set ["peak", (_rec get "peak") max _dx];
			if ([_u] call bcombat_fnc_hop_active) then { _rec set ["steered", (_rec get "steered") + 1] };
			if ((_rec get "edit") < 0) exitWith {
				if (_dx < 5) exitWith {};
				_rec set ["edit", time];
				private _before = (waypoints group _u) apply { [waypointType _x, waypointPosition _x] };
				_rec set ["moving", [_u] call bcombat_fnc_cover_moving];
				private _g = group _u;
				if ("new" in _case) then { private _w = _g addWaypoint [_start vectorAdd [-120, 0, 0], 0]; _w setWaypointType "MOVE"; _g setCurrentWaypoint _w };
				if ("shift" in _case) then { (_rec get "wp") setWaypointPosition [_start vectorAdd [-120, 0, 0], 0] };
				if ("hold" in _case) then { (_rec get "wp") setWaypointPosition [_start, 0]; (_rec get "wp") setWaypointType "HOLD" };
				_rec set ["edited", _before isNotEqualTo ((waypoints _g) apply { [waypointType _x, waypointPosition _x] })];
			};
			private _t = time - (_rec get "edit");
			if ((_rec get "plan") < 0 && { ((expectedDestination _u) select 0) distance2D (_rec get "goal") > 3 }) then { _rec set ["plan", _t] };
			if ((_rec get "over") < 0 && { !([_u] call bcombat_fnc_cover_moving) }) then { _rec set ["over", _t] };
			if ((_rec get "west") < 0 && { if ("none" in _case) then { _dx > 24 } else { _dx < 3 } }) then { _rec set ["west", _t] };
		}, 0, _rec] call CBA_fnc_addPerFrameHandler;
	} forEach _recs;
};
[{ (_recs findIf { (_x get "west") < 0 }) < 0 }, _window, 0.5] call BCT_waitUntil;
{
	private _r = { (round (_this * 100)) / 100 };
	private _u = _x get "u";
	[["arm", ["stock", "steer"] select (_x get "on")], ["steered", _x get "steered"], ["edited", _x getOrDefault ["edited", false]], ["moving", _x getOrDefault ["moving", false]],
		["plan", (_x get "plan") call _r], ["over", (_x get "over") call _r], ["west", (_x get "west") call _r], ["peak", (_x get "peak") call _r],
		["cmd", currentCommand _u], ["wps", count waypoints group _u], ["cur", currentWaypoint group _u]] call MX_row;
} forEach _recs;
[_all] call BCT_cleanup;
bcombat_fnc_route_request = MX_request;
true
