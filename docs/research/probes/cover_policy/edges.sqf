// Observe the existing launch and release. No actor or issuer is supplied
// by a group callback. Keep all member reads from inside the callback.
CP_originalSetup = CP_setup;
CP_setup = {
	_this call CP_originalSetup;
	_this params ["_u","_team"];
	if (_u != (_team select 0)) exitWith {};
	private _g = group _u;
	_g setVariable ["CP_team",_team];
	_g addEventHandler ["CommandChanged",{
		params ["_g","_cmd"];
		private _team = _g getVariable "CP_team";
		private _actor = _team select 0;
		if (isNil { _actor getVariable "CR_record" }) exitWith {};
		private _claims = _team apply {
			private _c = [_x] call bcombat_fnc_cover_hold;
			[_team find (_c param [0,objNull]),_c param [2,[]],_g == ([_x,"routeGroup",grpNull] call bcombat_fnc_cover_field),
				[_x] call bcombat_fnc_cover_issued_move,[_x] call bcombat_fnc_cover_moving,[_x] call bcombat_fnc_cover_owns_stop]
		};
		[_actor,"command",[_cmd,[_team] call CR_roster,_claims]] call CR_event;
	}];
};
