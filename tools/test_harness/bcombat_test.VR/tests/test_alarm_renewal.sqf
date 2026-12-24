// While Arma's own alarm is up for an AI-led squad, long strides cannot act and a follower's formation order may be renewed
// instead (bcombat_alarm_renewal, off by default). Only one of the two may ever act on a soldier.
//   S1-S3  the setting: off, every follower behind, only one who stands still
//   A1-A3  the alarm: down, up, a stride under way, and never both owners for any man of the squad
//   P1-P9  permissions: the leader, a player's squad, forced speed, AI locks, a task, a cover claim, suppression, a recent
//          shot, a HOLD waypoint and an edited one
//   M1-M4  the maintenance pass gives the orders by itself: to followers only, the route stays the leader's, a soldier the
//          mission stopped stays stopped, one it sent elsewhere goes there, and nothing is renewed for a player's squad
//   L1-L2  the log watches and lets go, and gives no order
// There is no enemy. The alarm is Arma's own reading ("combatBehaviour group"), set on the group every frame, because the
// engine takes it back when it next looks. So no side remembers an enemy on this ground afterwards.
private _saved = [bcombat_allow_long_strides, bcombat_alarm_renewal, +bcombat_debug_levels, bcombat_debug_enable];
private _playerLed = bcombat_fnc_is_player_led;
bcombat_allow_long_strides = true;
bcombat_alarm_renewal = 0;

private _base = [7850, 1800, 0];
private _g = createGroup [west, true];
private _team = [];
for "_i" from 0 to 5 do {
	private _pos = _base vectorAdd [[0, 5, -5, 10, -10, 15] select _i, -5 * _i, 0];
	private _u = _g createUnit ["B_Soldier_F", _pos, [], 0, "NONE"];
	_u setPosATL _pos;
	_u setDir 0;
	_team pushBack _u;
};
{ [[_x] call BCT_waitUnitInit, "soldier initialized"] call BCT_assertTrue } forEach _team;
_g setBehaviour "COMBAT";
_g setCombatMode "YELLOW";
private _goal = _base vectorAdd [0, 600, 0];
private _wp = _g addWaypoint [_goal, 0];
_wp setWaypointType "MOVE";
BCT_alarmed = _g;
private _alarm = addMissionEventHandler ["EachFrame", {
	if (combatBehaviour BCT_alarmed != "COMBAT") then { BCT_alarmed setCombatBehaviour "COMBAT" };
}];

// Runs _code unscheduled on the first follower _pick takes whose order may be renewed, so that no maintenance pass gets in
// between. The setting is on only inside.
private _with = {
	params ["_label", "_code", ["_pick", { true }]];
	private _done = [{
		private _ok = false;
		isNil {
			bcombat_alarm_renewal = 1;
			private _i = _team findIf { ([_x] call bcombat_fnc_can_refresh_formation) && { _x call _pick } };
			if (_i >= 0 && { [_team select _i] call bcombat_fnc_squad_alarmed }) then { (_team select _i) call _code; _ok = true };
			bcombat_alarm_renewal = 0;
		};
		_ok
	}, 40, 0.02] call BCT_waitUntil;
	[_done, format ["%1 (refused: %2)", _label, _team apply { [_x] call bcombat_fnc_refresh_refusal }]] call BCT_assertTrue;
	_done
};
private _renews = { [_this] call bcombat_fnc_try_refresh_formation };

["a follower behind his place under the alarm", {
	private _u = _this;
	private _lead = leader _u;
	private _no = { [_u call _renews, _this] call BCT_assertFalse };
	bcombat_alarm_renewal = 0;
	"S1 setting off" call _no;
	bcombat_alarm_renewal = 1;

	_g setCombatBehaviour "AWARE";
	"A1 no alarm, so strides have him" call _no;
	[_team findIf { _x call _renews }, -1, "A1 nobody is renewed without the alarm"] call BCT_assertEqual;
	_g setCombatBehaviour "COMBAT";
	[_team findIf { [_x] call bcombat_fnc_can_stride }, -1, "A2 nobody strides under it"] call BCT_assertEqual;
	_u setVariable ["bcombat_stride", [time + 1, -1, false]];
	"A3 a stride under way" call _no;
	_u setVariable ["bcombat_stride", nil];

	[_lead call _renews, "P1 no order to a leader"] call BCT_assertFalse;
	bcombat_fnc_is_player_led = { true };
	"P2 a player's squad" call _no;
	bcombat_fnc_is_player_led = _playerLed;
	{
		private _who = _x;
		{
			_who forceSpeed _x;
			format ["P3 mission speed %1", _x] call _no;
			_who forceSpeed -1;
		} forEach [0, 2];
		{
			_who disableAI _x;
			format ["P4 mission lock on %1", _x] call _no;
			_who enableAI _x;
		} forEach ["PATH", "MOVE", "ANIM", "AUTOCOMBAT"];
		private _handle = [] spawn { sleep 30 };
		_who setVariable ["bcombat_task", [_handle, "BCT_task", bcombat_task_prio_initiative, []]];
		"P5 a task of any priority" call _no;
		_who setVariable ["bcombat_task", nil];
		terminate _handle;
		[_who, _lead, _goal, []] call bcombat_fnc_cover_claim_move;
		"P6 cover owns his movement" call _no;
		[_who, "move"] call bcombat_fnc_owner_release;
		_who setVariable ["BIS_fnc_moduleRemoteControl_owner", _lead];
		"P2 Zeus controls one of them" call _no;
		_who setVariable ["BIS_fnc_moduleRemoteControl_owner", nil];
	} forEach [_u, _lead];
	_u setVariable ["bcombat_suppression_level", 26];
	"P7 suppressed" call _no;
	_u setVariable ["bcombat_suppression_level", 0];
	_u setVariable ["bcombat_fire_time", time];
	"P8 just fired" call _no;
	_u setVariable ["bcombat_fire_time", nil];
	_wp setWaypointType "HOLD";
	"P9 hold waypoint" call _no;
	_wp setWaypointType "MOVE";
	_wp setWaypointPosition [_goal vectorAdd [200, 0, 0], 0];
	"P9 a waypoint edited since the plan" call _no;
	_wp setWaypointPosition [_goal, 0];
	[_u call _renews, "S2 renewed once everything is back"] call BCT_assertTrue;
	[formLeader _u, _lead, "S2 the same leader"] call BCT_assertEqual;
	[((expectedDestination _lead) select 0) distance2D _goal < 3, "S2 the leader keeps the squad's route"] call BCT_assertTrue;
}] call _with;

["S3 a follower who is walking", {
	bcombat_alarm_renewal = 2;
	[_this call _renews, "S3 left alone by the last choice"] call BCT_assertFalse;
	bcombat_alarm_renewal = 1;
	[_this call _renews, "S3 renewed by the other"] call BCT_assertTrue;
}, { vectorMagnitude velocity _x > 0.3 }] call _with;
["S3 a follower who stands still", {
	bcombat_alarm_renewal = 2;
	[_this call _renews, "S3 renewed by the last choice"] call BCT_assertTrue;
}, { vectorMagnitude velocity _x <= 0.3 }] call _with;

// The log. A man is watched for 15 s, and with the setting off nobody gets an order for it.
["a follower to watch", {
	bcombat_alarm_renewal = 0;
	bcombat_debug_enable = true;
	bcombat_debug_levels = [bcombat_renewal_log_level];
	[_this call _renews, "L1 the log gives no order"] call BCT_assertFalse;
	[count bcombat_renewal_watched, 1, "L1 one man watched"] call BCT_assertEqual;
	[(bcombat_renewal_watched select 0) get "order", "off", "L1 for want of the setting"] call BCT_assertEqual;
	bcombat_debug_levels = +(_saved select 2);
	bcombat_debug_enable = _saved select 3;
}] call _with;

// Maintenance on its own, with the setting left on. Every order counts.
BCT_renewed = [];
private _try = bcombat_fnc_try_refresh_formation;
BCT_try = _try;
bcombat_fnc_try_refresh_formation = {
	if (canSuspend) exitWith { [bcombat_fnc_try_refresh_formation, _this] call CBA_fnc_directCall };
	params ["_unit"];
	private _issued = _this call BCT_try;
	if (_issued) then {
		BCT_renewed pushBack [_unit, _unit == leader _unit, combatBehaviour group _unit];
	};
	_issued
};
bcombat_alarm_renewal = 1;
[[{ count BCT_renewed >= 3 }, 30, 0.1] call BCT_waitUntil, format ["M1 maintenance renews by itself, got %1", count BCT_renewed]] call BCT_assertTrue;
[BCT_renewed findIf { _x select 1 }, -1, "M1 never a leader"] call BCT_assertEqual;
[BCT_renewed findIf { (_x select 2) != "COMBAT" }, -1, "M1 never without the alarm"] call BCT_assertEqual;
[((expectedDestination leader _g) select 0) distance2D _goal < 3, "M1 the route is still the waypoint's"] call BCT_assertTrue;

private _stopped = objNull;
private _sent = objNull;
private _place = [];
["M2 two followers for orders of the mission's own", {
	_stopped = _this;
	_sent = (_team select { _x != leader _g && { _x != _stopped } }) select 0;
	doStop _stopped;
	_place = (getPosATL _sent) vectorAdd [-90, 0, 0];
	_sent doMove _place;
	BCT_renewed = [];
}] call _with;
bcombat_alarm_renewal = 1;
sleep 7;
[BCT_renewed findIf { (_x select 0) in [_stopped, _sent] }, -1, "M2 neither is renewed"] call BCT_assertEqual;
[currentCommand _stopped, "STOP", "M2 a soldier the mission stopped stays stopped"] call BCT_assertEqual;
[((expectedDestination _sent) select 0) distance2D _place < 3, "M3 one it sent elsewhere goes there"] call BCT_assertTrue;

isNil {
	bcombat_fnc_is_player_led = { true };
	BCT_renewed = [];
};
sleep 7;
[BCT_renewed, [], "M4 nothing for a player's squad"] call BCT_assertEqual;
bcombat_fnc_is_player_led = _playerLed;

bcombat_alarm_renewal = 0;
[[{ bcombat_renewal_pfh == -1 }, 10, 0.1] call BCT_waitUntil, "L2 the watch lets go"] call BCT_assertTrue;
bcombat_fnc_try_refresh_formation = _try;
removeMissionEventHandler ["EachFrame", _alarm];
[_team] call BCT_cleanup;
bcombat_allow_long_strides = _saved select 0;
bcombat_alarm_renewal = _saved select 1;
{ missionNamespace setVariable [_x, nil] } forEach ["BCT_alarmed", "BCT_renewed", "BCT_try"];
