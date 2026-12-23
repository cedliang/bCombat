// Suite reliability probe: after a group comes back from the headless client, does the soldier walk the order he
// is then given? The expiry fixture's hand-back lane without bCombat's cover hold: six lanes with bCombat switched
// off everywhere, then six with it on. Logs "[zz handback]", one line per lane: seconds until the soldier was
// within 49 m of the point (-1: never in 20 s), then each second's metres to the point and to his leader.
private _hcReady = [{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 20, 0.25] call BCT_waitUntil;
if (!_hcReady) exitWith { ["HC1 not connected"] call BCT_skip; };
private _hc = owner HC1;
private _was = bcombat_enable;
// As in the expiry fixture.
private _saved = [bcombat_degradation_distance, bcombat_allow_halt_cover, bcombat_allow_initiative];
bcombat_degradation_distance = -1;
bcombat_allow_halt_cover = false;
bcombat_allow_initiative = false;
{
	private _on = _x;
	missionNamespace setVariable ["bcombat_enable", _on, true];
	sleep 1;
	private _y = [4800, 6350] select _on;
	private _lanes = [];
	private _all = [];
	for "_i" from 0 to 5 do {
		private _base = [650 + _i * 1200, _y, 0];
		private _g = createGroup [west, true];
		private _ldr = _g createUnit ["B_Soldier_F", _base vectorAdd [17, -2, 0], [], 0, "CAN_COLLIDE"];
		_ldr disableAI "PATH";
		_ldr disableAI "FIREWEAPON";
		private _p = _base vectorAdd [0, -2.84, 0];
		private _u = _g createUnit ["B_Soldier_F", _p, [], 0, "CAN_COLLIDE"];
		_u setPosATL _p;
		_u setUnitPos "MIDDLE";
		_u setDir 0;
		_g setBehaviour "COMBAT";
		_g setCombatMode "BLUE";
		private _wp = _g addWaypoint [_base vectorAdd [0, 300, 0], 0];
		_wp setWaypointType "MOVE";
		_g setCurrentWaypoint _wp;
		doStop _u;
		private _e = [east, _base vectorAdd [0, 75, 0]] call BCT_spawnUnit;
		_e setDir 180;
		_e setUnitPos "UP";
		_e disableAI "PATH";
		(group _e) setCombatMode "BLUE";
		{ _x allowDamage false; _x allowFleeing 0; } forEach [_ldr, _u, _e];
		_all append [_ldr, _u, _e];
		_lanes pushBack [_u, _g, _base, _base vectorAdd [-35, -40, 0]];
	};
	[{ _lanes findIf { _x params ["_u"]; currentCommand _u != "STOP" || { stance _u != "CROUCH" } } < 0 }, 12, 0.1] call BCT_waitUntil;
	sleep 2;
	{
		_x params ["_u", "_g", "_base"];
		private _wall = createVehicle ["Land_CncWall4_F", _base, [], 0, "CAN_COLLIDE"];
		_wall setDir 0;
		_wall setPosATL _base;
		_all pushBack _wall;
		_u setUnitCombatMode "YELLOW";
	} forEach _lanes;
	sleep 0.6;
	{ (_x select 1) setGroupOwner _hc; } forEach _lanes;
	private _away = [{ _lanes findIf { local (_x select 0) } < 0 }, 10, 0.1] call BCT_waitUntil;
	sleep 1;
	{ (_x select 1) setGroupOwner 2; } forEach _lanes;
	private _back = [{ _lanes findIf { !local (_x select 0) } < 0 }, 10, 0.1] call BCT_waitUntil;
	if (_on) then { [{ _lanes findIf { !((_x select 0) getVariable ["bcombat_init_done", false]) } < 0 }, 10, 0.1] call BCT_waitUntil; };
	private _before = _lanes apply { [currentCommand (_x select 0), animationState (_x select 0)] };
	{ _x params ["_u", "", "", "_pt"]; _u doMove _pt; } forEach _lanes;
	private _trace = _lanes apply { [] };
	for "_s" from 0 to 20 do {
		{
			_x params ["_u", "", "", "_pt"];
			(_trace select _forEachIndex) pushBack [round (_u distance2D _pt), round (_u distance2D leader _u)];
		} forEach _lanes;
		sleep 1;
	};
	{
		_x params ["_u", "", "", "_pt"];
		private _d = _trace select _forEachIndex;
		diag_log text format ["[zz handback] bcombat=%1 lane=%2 away=%3 back=%4 within49=%5 before=%6 now=%7 trace=%8", _on, _forEachIndex, _away, _back,
			_d findIf { (_x select 0) < 49 }, _before select _forEachIndex, [currentCommand _u, expectedDestination _u], _d];
	} forEach _lanes;
	[_all] call BCT_cleanup;
	sleep 2;
} forEach [false, true];
missionNamespace setVariable ["bcombat_enable", _was, true];
bcombat_degradation_distance = _saved select 0;
bcombat_allow_halt_cover = _saved select 1;
bcombat_allow_initiative = _saved select 2;
