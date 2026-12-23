// A soldier in a direct hop is made captive and locked. The pose follows after a delay. Does it stand?
// late=-1 sends no pose: how far does he run on. Ten soldiers per delay, side by side in one mission.
bcombat_degradation_distance = -1; bcombat_player_positions_until = -1; bcombat_allow_smoke_grenades = false; bcombat_allow_direct_hop = true;
private _all = []; private _threads = [];
{
	private _late = _x;
	for "_r" from 0 to 9 do {
		private _p = [1000 + 36 * _r, 260 + 16 * _forEachIndex, 0];
		private _u = [west, _p] call BCT_spawnUnit;
		_u allowDamage false; _u setDir 90; (group _u) setBehaviour "AWARE"; (group _u) setCombatMode "BLUE"; _all pushBack _u;
		_threads pushBack ([_u, _p, _late, _r] spawn {
			params ["_u", "_p", "_late", "_r"];
			[_u] call BCT_waitUnitInit; sleep (3 + random 6);
			[_u, [_u, _p vectorAdd [10, 0, 0]] call bcombat_fnc_hop_probe] call bcombat_fnc_hop_start;
			private _ok = [{ [_u] call bcombat_fnc_hop_active && { ((_u getVariable "bcombat_hop") get "runAt") >= 0 } && { vectorMagnitude velocity _u > 2 } }, 8, 0.01] call BCT_waitUntil;
			sleep (0.1 + random 0.5);
			private _from = getPosASL _u;
			isNil { _u setCaptive true; { _u disableAI _x } forEach ["MOVE", "AUTOTARGET", "TARGET", "ANIM"]; if (_late == 0) then { _u playMoveNow "AmovPercMstpSnonWnonDnon_AmovPercMstpSsurWnonDnon"; }; };
			if (_late > 0) then { [{ _this playMoveNow "AmovPercMstpSnonWnonDnon_AmovPercMstpSsurWnonDnon"; }, _u, _late] call CBA_fnc_waitAndExecute; };
			sleep 9;
			diag_log format ["[LATE_POSE] late=%1 r=%2 ok=%3 up=%4 moved=%5 anim=%6", _late toFixed 2, _r, _ok, (toLowerANSI animationState _u) find "mstpssur" >= 0, ((getPosASL _u) distance2D _from) toFixed 1, animationState _u];
		});
	};
} forEach [0, 0.1, 0.2, 0.25, 0.3, 0.35, 0.4, 0.45, 0.5, 0.55, 0.6, -1];
waitUntil { sleep 0.5; _threads findIf { !scriptDone _x } < 0 };
[_all] call BCT_cleanup;
[true, "probe finished"] call BCT_assertTrue;
