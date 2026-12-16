// The actual claim is already decided inside the first issue. A
// read-only comparison here cannot supply information to that decision.
private _natural = [_actor,expectedDestination _actor] call bcombat_fnc_cover_waypoint_alignment;
private _mark = [_actor,"recentRoute",[]] call bcombat_fnc_cover_field;
private _evidence = [];
if (_mark isNotEqualTo []) then {
	_mark params ["_origin","_mate","_xy","_index","_until"];
	_evidence = [group _actor == _origin,_team find _mate,_xy,currentWaypoint _origin == _index,_until-time];
};
[_actor,"basis",[
	[_actor,"trigger",""] call bcombat_fnc_cover_field,currentCommand _actor,_natural,_evidence,
	[_actor] call bcombat_fnc_cover_owns_stop,[_actor,"move"] call bcombat_fnc_owner_holds
]] call CR_event;
