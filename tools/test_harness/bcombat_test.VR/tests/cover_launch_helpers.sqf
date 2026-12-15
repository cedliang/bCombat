// The mission intervenes once at the return of the real, scheduled probe. The
// ordinary, whole, partial and capped fallback cases run identically in A/B.
BCT_beginCoverLaunch = {
	BCT_launchProbe = bcombat_fnc_hop_probe;
	bcombat_fnc_hop_probe = {
		private _plan = _this call BCT_launchProbe;
		private _u = _this select 0;
		private _case = _u getVariable ["BCT_launchCase", []];
		// For a partial hop, wait until the short first leg itself has been checked.
		if (_case isNotEqualTo [] && { (_this param [5, false]) == ((_case select 0) == "partial") }) then {
			_u setVariable ["BCT_launchCase", nil];
			private _before = canSuspend && { !([_u] call bcombat_fnc_hop_active) } && { ([_u] call bcombat_fnc_cover_issued_move) isEqualTo [] };
			private _old = [_u] call bcombat_fnc_order_snapshot;
			// A speed cap after the probe rules out the hop but permits a walk.
			if ((_case select 0) == "fallback") then { _u forceSpeed 1.5; };
			[_u, _case select 1, _plan] call (_case select 2);
			switch (_case select 1) do {
				case "Move": { _u doMove ((getPosATL _u) vectorAdd [-50, 0, 0]); };
				case "Stop": { doStop _u; };
			};
			if ((_case select 0) == "prior") then {
				[_old select 2, "MOVE", "prior Move visible"] call BCT_assertEqual;
				[[_u, _old] call bcombat_fnc_order_intact, (_case select 1) == "control", format ["replacement distinguishable %1 vs %2", _old select 3, expectedDestination _u]] call BCT_assertEqual;
			};
			_u setVariable ["BCT_launchSeen", [_before, _plan get "why", currentCommand _u]];
		};
		_plan
	};
};

BCT_endCoverLaunch = {
	bcombat_fnc_hop_probe = BCT_launchProbe;
	BCT_launchProbe = nil;
};

BCT_submitCoverLaunch = {
	params ["_u", "_path", "_order", ["_intervene", {}], ["_dispatch", false]];
	private _east = (getPosATL _u) vectorAdd [[19, 8] select (_path in ["whole", "fallback"]), 0, 0];
	private _trigger = ["request", "incoming fire"] select (_path == "partial");
	private _ok = false;
	isNil {
		_u setVariable ["BCT_launchCase", [_path, _order, _intervene]];
		if (_dispatch) exitWith {
			private _s = [_u,objNull,_path == "partial",_trigger,-1,bcombat_task_prio_cover] call bcombat_fnc_cover_situation;
			_u setVariable ["BCT_admittedAt", time];
			_ok = ([_s, [_east,objNull,0,createHashMap]] call bcombat_fnc_cover_dispatch) == "move";
		};
		_ok = [_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_east, objNull, 0], objNull, _trigger]] call bcombat_fnc_task_set;
		if (_ok) then { [_u, _east, 25] call bcombat_fnc_cover_blacklist_add; };
	};
	_ok
};
