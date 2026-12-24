// A soldier who has just reached a second position compares it with others 0.48 to 0.88 s after landing. One long frame
// in that wait must not leave the comparison to the next maintenance sweep. The sweep is switched off here, so that only
// the landing's own wake-up can bring it.
//   review   behind a wall, with an enemy he saw a moment ago
//   gone     the same, but his hold ends while he waits
// A shot of his own puts the look off by design, and Arma goes on firing at a wall for seconds. So everybody stays on
// hold fire and out of the danger FSM, and only during the wait is the question whether he may open fire answered yes.
private _savedDetail = bcombat_degradation_distance;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
BCT_lfTick = bcombat_fnc_maintenance_tick;
bcombat_fnc_maintenance_tick = {};
BCT_lfMen = [];
BCT_lfMayFire = bcombat_fnc_may_open_fire;
bcombat_fnc_may_open_fire = { (_this select 0) in BCT_lfMen || { _this call BCT_lfMayFire } };
private _base = [7300, 2600, 0];
private _made = [];
private _lanes = [];
{
	private _at = _base vectorAdd [120 * _forEachIndex, 0, 0];
	private _u = [west, _at] call BCT_spawnUnit;
	private _e = [east, _at vectorAdd [0, 75, 0]] call BCT_spawnUnit;
	{
		_x allowDamage false;
		_x allowFleeing 0;
		_x disableAI "PATH";
		_x disableAI "FSM";
		(group _x) setBehaviour "COMBAT";
		(group _x) setCombatMode "BLUE";
		[[_x, 8] call BCT_waitUnitInit, "actor initialised"] call BCT_assertTrue;
	} forEach [_u, _e];
	_u setPosATL _at;
	_u setDir 0;
	_e setUnitPos "UP";
	_made append [_u, _e];
	_lanes pushBack [_x, _u, _e, _at];
} forEach ["review", "gone"];
// His own sighting, sampled as the sweep would, is what makes a comparison worth his while.
private _ready = [{
	{
		_x params ["", "_u", "_e"];
		if (isNil { _u getVariable "bcombat_position_sight" }) then { [_u, _e, _u targetKnowledge _e] call bcombat_fnc_position_observe; };
	} forEach _lanes;
	_lanes findIf { isNil { (_x select 1) getVariable "bcombat_position_sight" } } < 0
}, 15, 0.1] call BCT_waitUntil;
[_ready, "both saw their enemy"] call BCT_assertTrue;

isNil {
	{
		_x params ["_case", "_u", "_e", "_at"];
		private _wall = createVehicle ["Land_CncWall4_F", _at vectorAdd [0, 1.5, 0], [], 0, "CAN_COLLIDE"];
		_wall setPosATL (_at vectorAdd [0, 1.5, 0]);
		_made pushBack _wall;
		private _grp = group _u;
		private _wp = _grp addWaypoint [_at vectorAdd [0, -110, 0], 0];
		_wp setWaypointType "MOVE";
		_grp setCurrentWaypoint _wp;
		_u enableAI "PATH";
		BCT_lfMen pushBack _u;
		[_u, _at, "incoming fire"] call bcombat_fnc_cover_begin;
		[_u, objNull, _at, (_grp call bcombat_fnc_group_get_waypoint) select 0, true] call bcombat_fnc_cover_claim_move;
		[_u, _at, "STOP"] call bcombat_fnc_owner_move_order;
		private _episode = [_u, "episode", createHashMap] call bcombat_fnc_cover_field;
		[count _episode > 0, _case + " hold has an episode"] call BCT_assertTrue;
		// As after a second position, which alone gets the early look.
		_episode set ["legs", 1];
		_u setVariable ["bcombat_disposition", 0.5];
		[_u, time + 20, time + 30, 20, _e] call bcombat_fnc_cover_hold_begin;
		[_u] call bcombat_fnc_cover_end_move;
		_x append [_episode, _episode getOrDefault ["next", -1], time];
	} forEach _lanes;
};
sleep 0.2;
private _lag = [0.5] call BCT_longFrame;
[_lag > 0.3, format ["the long frame put mission time behind (%1 s)", _lag]] call BCT_assertTrue;
[(_lanes select 1) select 1, "move"] call bcombat_fnc_owner_release;
sleep 1.2;

{
	_x params ["_case", "_u", "_e", "", "_episode", ["_next", -1], ["_landed", 0]];
	private _last = _episode getOrDefault ["last", []];
	if (_case == "review") then {
		[_next - _landed > 0.4 && { _next - _landed < 0.9 }, format ["the early look is due 0.48 to 0.88 s after landing (%1)", _next - _landed]] call BCT_assertTrue;
		private _shot = _u getVariable ["bcombat_fire_time", -1e6];
		[_shot > _next || { _next - _shot >= 2 }, format ["no shot of his own put the look off (%1 before it)", _next - _shot]] call BCT_assertTrue;
		[_last isNotEqualTo [], format ["compared his position without waiting for the sweep (command %1, permitted %2, sight %3, now %4)",
			currentCommand _u, [_u, _e, _episode] call bcombat_fnc_position_permitted, (_u getVariable ["bcombat_position_sight", []]) select [2], time]] call BCT_assertTrue;
		if (_last isNotEqualTo []) then {
			private _late = (_last select 0) - _next;
			[_late >= 0 && { _late < 0.2 }, format ["at his time (%1 s after it)", _late]] call BCT_assertTrue;
		};
	} else {
		[_last, [], "no look for a hold that has ended"] call BCT_assertEqual;
	};
} forEach _lanes;

bcombat_fnc_maintenance_tick = BCT_lfTick;
bcombat_fnc_may_open_fire = BCT_lfMayFire;
{ missionNamespace setVariable [_x, nil]; } forEach ["BCT_lfTick", "BCT_lfMayFire", "BCT_lfMen"];
{ [_x select 1] call bcombat_fnc_task_clear; } forEach _lanes;
[_made] call BCT_cleanup;
bcombat_degradation_distance = _savedDetail;
bcombat_player_positions_until = -1;
