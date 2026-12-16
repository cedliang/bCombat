// Group size and arrangement follow the separate timing fixture.
CP_changeGate = bcombat_fnc_cover_launch;
bcombat_fnc_cover_launch = {
	private _actor = _this select 0;
	if (count _this >= 4 && { _actor getVariable ["CP_nextEdit",false] }) then {
		_actor setVariable ["CP_nextEdit",false];
		private _g = group _actor;
		[_actor,"atGate"] call CP_mark;
		[_g,currentWaypoint _g] setWaypointPosition [_actor getVariable "CP_next",0];
		[_actor,"atChange",[waypointPosition [_g,currentWaypoint _g],[_actor] call CP_person]] call CR_event;
	};
	_this call CP_changeGate
};
// Opportunity
		{
			_x params ["_member","_dx","_dy"];
			if (_member < count _team) then { [(getPosATL (_team select _member)) vectorAdd [_dx,_dy,0]] call _wall; };
		} forEach [[0,8,9],[1,12,0],[2,-12,0],[3,12,-3],[4,-12,-3]];
		_u setVariable ["CP_nextEdit",true];
		[_u,_v] call _pass;
