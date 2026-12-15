// Snapshot the same two actors immediately before a possible mission
// override and again before the second opportunity, even on the control.
private _observePair = {
	params ["_lead","_mate","_north","_event"];
	private _peer = [_mate,"routePeer",[]] call bcombat_fnc_cover_field;
	private _sent = [_mate] call bcombat_fnc_cover_issued_move;
	private _holding = [_mate] call bcombat_fnc_cover_hold;
	private _anchor = _holding param [0,objNull];
	private _moving = [_mate] call bcombat_fnc_cover_moving;
	private _g = group _lead;
	[_lead,_event,[
		[_lead,_north] call BCT_routePlan, count formationMembers _lead, group _mate == _g,
		_moving && { _sent isNotEqualTo [] }, _anchor == _lead,
		(_peer param [0,objNull]) == _lead && { (_peer select 1) == _g }
			&& { (_peer select 2) distance2D _north < 0.1 } && { (_peer select 3) != -2 }
			&& { (_peer select 4) == leader _g },
		[[_lead,_mate]] call CR_roster
	]] call CR_event;
};
