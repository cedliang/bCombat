// The mission clock has no access to the result of a cover decision.
// Record state at the same cadence even on the no-change control.
private _step = 1 + (_st getOrDefault ["completed",0]);
if (_step <= 15 && { _elapsed >= 2 + 2*_step }) then {
	_st set ["completed",_step];
	isNil {
		private _wp = [_g,currentWaypoint _g];
		private _oldXY = waypointPosition _wp;
		{
			[_x,"clock",[_step,_oldXY,[_x] call CP_person,[_x] call bcombat_fnc_cover_moving,
				[_x,"move"] call bcombat_fnc_owner_holds,[_x] call bcombat_fnc_cover_owns_stop,
				!isNil { _x getVariable "bcombat_cover_replan" }]] call CR_event;
		} forEach _team;
		if (_name != "unchanged") then {
			private _offset = [0,5*_step] select (_name == "drifting");
			_wp setWaypointPosition [_north vectorAdd [_offset,0,0],0];
		};
		[_u,"objective",[_step,waypointPosition _wp]] call CR_event;
	};
};
