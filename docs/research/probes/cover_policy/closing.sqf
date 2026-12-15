// Install a one-use intervention during the second probe. A control with
// no renewed launch receives the same command from the scenario clock.
CP_supersede = {
	params ["_u","_role",["_probe",false]];
	if (_u getVariable ["CP_intervened",false]) exitWith {};
	_u setVariable ["CP_intervened",true];
	private _team = (_u getVariable "CR_record") get "team";
	private _g = group _u;
	[_u,"replace",[_role,_probe,[_team] call CR_roster]] call CR_event;
	switch (_role) do {
		case "privateNow"; case "cross": { _u doMove (_u getVariable "CP_goal"); };
		case "teamNow": { _team doMove (_u getVariable "CP_goal"); };
		case "lock": { _u disableAI "PATH"; };
		case "stop": { doStop _u; };
		case "hold": { [_g,currentWaypoint _g] setWaypointType "HOLD"; };
		case "switch": { _u setVariable ["BIS_fnc_moduleRemoteControl_owner",_team select 1]; };
		case "clear": { _u disableAI "COVER"; };
		case "another": { [_g,currentWaypoint _g] setWaypointPosition [(_u getVariable "CP_goal"),0]; };
	};
	if (_probe && { _role in ["teamNow","privateNow","cross"] }) then { sleep 0.2; };
	[_u,"replacement",[[_team] call CR_roster]] call CR_event;
};
