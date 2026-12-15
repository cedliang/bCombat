// Give the original leader a real Move once. The whole group's
// CommandChanged callback cannot tell which member the mission chose.
CP_replacePending = {
	params ["_actor","_role",["_probe",false]];
	private _team = (_actor getVariable "CR_record") get "team";
	private _u = _team select 0;
	isNil {
		if (_u getVariable ["CP_intervened",false]) exitWith {};
		_u setVariable ["CP_intervened",true];
		private _states = _team apply {
			private _task = _x getVariable ["bcombat_task",[]];
			private _peer = [_x,"routePeer",[]] call bcombat_fnc_cover_field;
			[(_task param [1,""]) == "bcombat_fnc_task_move_to_cover"
				&& { ((_task select 3) param [7,[]]) isNotEqualTo [] },
				[_x,"move"] call bcombat_fnc_owner_holds, _team find (_peer param [0,objNull]),
				_peer param [3,-3]]
		};
		[_u,"replace",[_role,_probe,[_team] call CR_roster]] call CR_event;
		[_u,"pendingOrder",[_team find _actor,_states]] call CR_event;
		private _goal = _u getVariable "CP_goal";
		switch (_role) do {
			case "team": { _team doMove _goal; };
			case "personal"; case "offset": { _u doMove _goal; };
		};
		[_u,"afterOrder",[_team] call CR_roster] call CR_event;
	};
};
CP_orderProbe = {
	params ["_actor","_role"];
	private _timing = _actor getVariable "CP_timing";
	if (_timing in ["pending","partnerOnly"]) then { sleep 0.03; };
	[_actor,_role,true] call CP_replacePending;
	if (_timing != "immediate") then { sleep 0.1; };
};
