// A real Move beside a harmless same-coordinate waypoint operation.
// The no-reaction control receives the same changes to its mission.
private _assign = {
	params ["_u","_team","_role","_goal","_frame"];
	[_u,"pointGiven",[_role,diag_frameNo - _frame,[_team] call CR_roster]] call CR_event;
	if (_role in ["pointNow","pointNext"]) then {
		_u doMove _goal;
	} else {
		_team doMove _goal;
	};
};
private _params = [_u,_team,_role,_goal,diag_frameNo];
if (_role in ["team","teamBefore"]) then { _params call _assign; };
private _g = group _u;
if (_role != "team") then {
	if (_role in ["index","teamIndex"]) then {
		_g setCurrentWaypoint (_g addWaypoint [_goal,0]);
	} else {
		[_g,currentWaypoint _g] setWaypointPosition [_goal,0];
	};
};
if (_role in ["teamAfter","pointNow","teamIndex"]) then { _params call _assign; };
if (_role in ["teamNext","pointNext"]) then { [_assign,_params] call CBA_fnc_execNextFrame; };
