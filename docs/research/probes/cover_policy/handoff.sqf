// Apply a new mission command only once, after the actual first veto.
// Keep the same observer on controls that do not support reconsideration.
CP_afterVeto = {
	params ["_u","_role","_frame"];
	private _goal = _u getVariable "CP_goal";
	private _team = (_u getVariable "CR_record") get "team";
	private _confirmed = (_u getVariable ["bcombat_cover_replan",[]]) param [5,false];
	[_u,"gapInput",[_role,diag_frameNo - _frame,_confirmed,[_team] call CR_roster]] call CR_event;
	switch (_role) do {
		case "earlyTeam": { _team doMove _goal; };
		case "earlyPersonal"; case "soloPoint"; case "personal"; case "cross": { _u doMove _goal; };
		case "stop": { doStop _u; };
		case "lock": { _u disableAI "PATH"; };
	};
	[_u,"newInput"] call CP_mark;
};
CP_originalLaunch = bcombat_fnc_cover_launch;
bcombat_fnc_cover_launch = {
	private _accepted = _this call CP_originalLaunch;
	if (!_accepted && { count _this >= 4 }) then {
		private _u = _this select 0;
		private _due = _u getVariable ["CP_when",[]];
		if (_due isNotEqualTo []) then {
			_u setVariable ["CP_when",nil];
			_due params ["_role","_late"];
			[_u,"boundary"] call CP_mark;
			if (_late) then {
				[CP_afterVeto,[_u,_role,diag_frameNo]] call CBA_fnc_execNextFrame;
			} else {
				[_u,_role,diag_frameNo] call CP_afterVeto;
			};
		};
	};
	_accepted
};
