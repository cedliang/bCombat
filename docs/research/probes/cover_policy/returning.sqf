// Called once at the first actual self-follow and once at the later
// opportunity. Keep only a reference to the partner's existing claim.
CP_during = {
	params ["_u","_stage"];
	(_u getVariable "CP_observe") params ["_st","","_north"];
	private _team = (_u getVariable "CR_record") get "team";
	private _p = _team select 1;
	private _record = _p getVariable "bcombat_owner";
	private _move = if (isNil "_record") then { [] } else { (_record get "claims") getOrDefault ["move",[]] };
	private _held = [_p] call bcombat_fnc_cover_hold;
	private _previous = _held param [2,[]];
	private _same = _move isNotEqualTo [] && { _move isEqualRef (_st getOrDefault ["otherClaim",[]]) };
	if (_stage == "atReturn") then { _st set ["otherClaim",_move]; };
	private _peer = [_p,"routePeer",[]] call bcombat_fnc_cover_field;
	[_u,_stage,[
		_move isNotEqualTo [],_same,group _p == group _u,(_held param [0,objNull]) == _u,
		([_p,"routeGroup",grpNull] call bcombat_fnc_cover_field) == group _u
			&& { _previous isNotEqualTo [] } && { _previous distance2D _north < 0.1 },
		(_peer param [0,objNull]) == _u,_peer param [3,-9],[_team] call CR_roster
	]] call CR_event;
};
CP_afterReturn = {
	params ["_u"];
	(_u getVariable "CP_observe") params ["_st","_role","","_goal"];
	if ("intervened" in _st) exitWith {};
	_st set ["intervened",true];
	private _team = (_u getVariable "CR_record") get "team";
	[_u,"afterReturn",[_role,diag_frameNo - (_st getOrDefault ["frame",diag_frameNo]),
		"observed" in _st,[_team] call CR_roster]] call CR_event;
	switch (_role) do {
		case "instant"; case "next"; case "personal"; case "offset": { _u doMove _goal; };
		case "team": { _team doMove _goal; };
		case "apart": { [_team select 1] joinSilent (createGroup [west,true]); };
	};
};
CP_onReturn = {
	params ["_u","_observed"];
	(_u getVariable "CP_observe") params ["_st","_role"];
	_st set ["firstBack",time];
	_st set ["frame",diag_frameNo];
	if (_observed) then { _st set ["observed",true]; };
	[_u,"firstBack"] call CP_mark;
	[_u,"atReturn"] call CP_during;
	if (_role == "instant") then { [_u] call CP_afterReturn; };
	if (_role == "next") then { [CP_afterReturn,[_u]] call CBA_fnc_execNextFrame; };
};
CP_originalRejoin = bcombat_fnc_task_rejoin;
bcombat_fnc_task_rejoin = {
	private _u = _this select 0;
	private _watch = _u getVariable "CP_observe";
	if (canSuspend || { isNil "_watch" } || { "firstBack" in (_watch select 0) }) exitWith {
		_this call CP_originalRejoin
	};
	private _events = (_u getVariable "CR_record") get "events";
	private _before = count _events;
	_this call CP_originalRejoin;
	if ((_events select [_before]) findIf {
		(_x select 2) == "owner" && { ((_x select 3) select [0,3]) isEqualTo ["cover","released","doFollow self"] }
	} >= 0) then { [_u,true] call CP_onReturn; };
};
