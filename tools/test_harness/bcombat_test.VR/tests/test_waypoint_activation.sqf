// Append a route at the index left by a finished leg. The waypoint can be
// active before currentCommand or expectedDestination reports the order.
call compile preprocessFileLineNumbers "tests\evidence_helpers.sqf";
private _cases = [];
private _all = [];
{
	private _base = [1350 + 1800 * _forEachIndex, 3710, 0];
	private _pair = [_base, 58] call BCT_screened;
	_all append _pair;
	_pair params ["_u", "_source"];
	private _g = group _u;
	private _first = _g addWaypoint [_base, 0];
	_first setWaypointType "MOVE";
	_first setWaypointCompletionRadius 8;
	_g setCurrentWaypoint _first;
	_cases pushBack [_x, _u, _source, _base vectorAdd [86, 0, 0], _base vectorAdd [0, 58, 0]];
} forEach ["hearing", "chase", "during scatter"];

{
	_x params ["_kind", "_u", "_source", "_east", "_sound"];
	private _g = group _u;
	if (_kind == "chase") then {
		_u reveal [_source, 4];
		_u doTarget _source;
	};
	private _ready = [{
		currentWaypoint _g == count waypoints _g && { [_u] call bcombat_fnc_can_search }
			&& { _kind != "chase" || { assignedTarget _u == _source && { _u findNearestEnemy _u == _source } } }
	}, 8] call BCT_waitUntil;
	[_ready, format ["%1 free after completed leg", _kind]] call BCT_assertTrue;

	private _activate = {
		private _index = currentWaypoint _g;
		private _wp = _g addWaypoint [_east, 0];
		_wp setWaypointType "MOVE";
		_wp setWaypointCompletionRadius 0;
		_g setCurrentWaypoint _wp;
		[currentWaypoint _g, _index, "same index now identifies an active waypoint"] call BCT_assertEqual;
		[currentCommand _u, "", "pending group travel before the individual command"] call BCT_assertEqual;
		[[_u, _sound] call bcombat_fnc_unit_can_inspect_pos, "sound inside the spatial leash"] call BCT_assertTrue;
		[[_u] call bcombat_fnc_search_order_free, "new waypoint reserves the leader"] call BCT_assertFalse;
	};
	isNil {
		switch (_kind) do {
			case "hearing": {
				call _activate;
				[_source, objNull, _sound, 140, 1, "gunshot"] call bcombat_fnc_soundalert;
				[(_u getVariable ["bcombat_alert", []]) isNotEqualTo [], "leader still hears the event"] call BCT_assertTrue;
			};
			case "chase": {
				// Supply the observation as in test_chase_orders. Only the route changes.
				_u setVariable ["bcombat_last_sight", [_source, _g, time, eyePos _source, 1, false]];
				[[_u, _source] call bcombat_fnc_chase_allowed, "eligible before waypoint activation"] call BCT_assertTrue;
				call _activate;
				[_u, _source] call bcombat_fnc_try_chase_target;
				[(_u getVariable "bcombat_last_sight") select 5, "veto did not spend the sight"] call BCT_assertFalse;
			};
			default {
				private _saved = bcombat_fnc_random_pos;
				bcombat_fnc_random_pos = { call _activate; _this select 0 };
				[_u, _sound, 20, _source] call bcombat_fnc_investigate;
				bcombat_fnc_random_pos = _saved;
			};
		};
		[(_g call bcombat_fnc_group_get_waypoint) select 2, "MOVE", "route activated"] call BCT_assertEqual;
		[isNil { _u getVariable "bcombat_debug_last_move" }, format ["%1 leaves route intact", _kind]] call BCT_assertTrue;
		[isNil { _u getVariable "bcombat_investigate_time" }, "no scout cooldown on refusal"] call BCT_assertTrue;
		[[_u] call bcombat_fnc_scout_active, "no scout reservation"] call BCT_assertFalse;
	};
	[[{ currentCommand _u == "MOVE" && { ((expectedDestination _u) select 0) distance2D _east < 2 } }, 4] call BCT_waitUntil,
		format ["%1 leader plans the mission destination", _kind]] call BCT_assertTrue;
} forEach _cases;
[_all] call BCT_cleanup;
call BCT_endEvidence;
