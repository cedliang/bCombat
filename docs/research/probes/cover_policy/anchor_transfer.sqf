["holding"] call _status;
private _personalOrder = CP_PERSONAL;
{
	private _goal = _goals select _forEachIndex;
	if (_personalOrder) then {
		_x doMove _goal;
	} else {
		[group _x,currentWaypoint group _x] setWaypointPosition [_goal,0];
	};
} forEach [_leader,_control];
private _changed = {
	([_holder,"anchorMove",grpNull] call bcombat_fnc_cover_field) == _g
};
private _lastAnchor = false;
[[{ call _changed && { !(call _activePeer) }
	&& { [_leader,_goals select 0] call BCT_routePlan }
	&& { [_control,_goals select 1] call BCT_routePlan }
},3,0.01] call BCT_waitUntil,"changed leader assignment during an active hold"] call BCT_assertTrue;
["changed"] call _status;
