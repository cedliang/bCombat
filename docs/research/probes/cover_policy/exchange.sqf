// The mission changes the group before a new comparison or in its
// scheduled probe. Mark the original two soldiers at every transition.
CP_exchange = {
	params ["_u","_role",["_probe",false]];
	if (_u getVariable ["CP_intervened",false]) exitWith {};
	_u setVariable ["CP_intervened",true];
	private _team = (_u getVariable "CR_record") get "team";
	private _p = _team select 1;
	private _g = group _u;
	private _goal = _u getVariable "CP_goal";
	private _leaver = [_u,_p] select (_role in ["partner","partnerPoint","teamBack"]);
	private _status = {
		params ["_stage"];
		[_u,_stage,[group _u == _g,group _p == _g,leader _g == _u,
			!isNil { _u getVariable "bcombat_cover_replan" },[_team] call CR_roster]] call CR_event;
	};
	[_u,"replace",[_role,_probe,[_team] call CR_roster]] call CR_event;
	isNil {
		if (_role == "appoint") then {
			_g selectLeader _p;
		} else {
			if (_role != "edit") then { [_leaver] joinSilent (createGroup [west,true]); };
		};
		["exchangeOut"] call _status;
		if (_role in ["assignAway","assignOffset","partnerPoint"]) then { _u doMove _goal; };
		if !(_role in ["appoint","edit"]) then { [_leaver] joinSilent _g; };
		if (leader _g != _u) then { _g selectLeader _u; };
		if (_role == "assignBack") then { _u doMove _goal; };
		if (_role == "teamBack") then { _team doMove _goal; };
		["exchangeBack"] call _status;
	};
};
