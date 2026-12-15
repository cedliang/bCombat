// A normal edit or refresh can also produce a MOVE callback. Keep the
// actual waypoint for scoring the intervening travel before the later turn.
private _group = group _u;
private _wp = [_group,currentWaypoint _group];
switch (_role) do {
	case "refresh": { _wp setWaypointPosition [_goal,0]; };
	case "route": { _wp setWaypointPosition [_u getVariable "CP_next",0]; };
	case "advance": { _group setCurrentWaypoint [_group,2]; };
	case "replace": { deleteWaypoint _wp; };
	case "index": {
		private _next = _group addWaypoint [_goal,0];
		_group setCurrentWaypoint _next;
	};
};
[_u,"anchorGoal",[waypointPosition [_group,currentWaypoint _group],currentWaypoint _group]] call CR_event;
