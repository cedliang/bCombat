// Record a real claim and the command information available around it.
// This observer does not decide to keep or withdraw the relationship.
CP_signal = {
	params ["_man","_tag",["_source",-1]];
	private _r = _man getVariable "CR_record";
	if (isNil "_r" || { !("departure" in _r) }) exitWith {};
	private _peer = [_man,"routePeer",[]] call bcombat_fnc_cover_field;
	[_man,"peerEvent",[_tag,_source,_r get "departure",diag_deltaTime,currentCommand _man,
		(expectedDestination _man) select [0,2],[_man] call bcombat_fnc_cover_issued_move,
		(_r get "team") find (_peer param [0,objNull]),[_man,"move"] call bcombat_fnc_owner_holds]] call CR_event;
};
CP_originalClaim = bcombat_fnc_cover_claim_move;
bcombat_fnc_cover_claim_move = {
	_this call CP_originalClaim;
	private _actor = _this select 0;
	private _record = _actor getVariable "CR_record";
	if (!isNil "_record") then {
		_record set ["departure",diag_frameNo];
		_record set ["departureTime",time];
		[_actor,"claim"] call CP_signal;
	};
};
CP_priorSetup = CP_setup;
CP_setup = {
	_this call CP_priorSetup;
	_this params ["_u","_team"];
	if (_u != (_team select 0)) exitWith {};
	private _g = group _u;
	_g setVariable ["CP_team",_team];
	_g addEventHandler ["CommandChanged",{
		params ["_g","_cmd"];
		if (_cmd != "MOVE") exitWith {};
		{
			private _r = _x getVariable "CR_record";
			if (isNil "_r" || { !("departure" in _r) }) then { continue };
			[_x,"move",diag_frameNo] call CP_signal;
			if (time - (_r get "departureTime") < 0.5) then {
				[CP_signal,[_x,"next",diag_frameNo]] call CBA_fnc_execNextFrame;
				[CP_signal,[_x,"later",diag_frameNo],0.15] call CBA_fnc_waitAndExecute;
			};
		} forEach (_g getVariable "CP_team");
	}];
};
