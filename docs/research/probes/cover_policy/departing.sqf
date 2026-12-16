// One mission per scenario. Compare the original group handler's inputs
// and outputs. A MOVE callback does not identify a particular soldier.
CP_capturePeers = {
	params ["_team","_phase"];
	{
		private _peer = [_x,"routePeer",[]] call bcombat_fnc_cover_field;
		private _task = _x getVariable ["bcombat_task",[]];
		private _args = if ((_task param [1,""]) == "bcombat_fnc_task_move_to_cover") then { _task select 3 } else { [] };
		[_x,"peers",[_phase,[_x] call CP_person,_team find (_peer param [0,objNull]),_peer param [3,-3],
			[_x] call bcombat_fnc_cover_issued_move,[_x,"move"] call bcombat_fnc_owner_holds,
			(_args param [7,[]]) isNotEqualTo [],(_args param [6,[]]) param [3,-3]]] call CR_event;
	} forEach _team;
};
CP_departCommand = bcombat_fnc_owner_on_command_changed;
bcombat_fnc_owner_on_command_changed = {
	_this params ["_grp",["_cmd",""]];
	private _team = _grp getVariable ["CP_actors",[]];
	if (_cmd != "MOVE" || { _team isEqualTo [] }) exitWith { _this call CP_departCommand };
	[_team,"input"] call CP_capturePeers;
	_this call CP_departCommand;
	[_team,"output"] call CP_capturePeers;
};
CP_siblingOrder = {
	params ["_team","_timing"];
	private _u = _team select 0;
	if (_u getVariable ["CP_changed",false]) exitWith {};
	_u setVariable ["CP_changed",true];
	private _kind = _u getVariable "CP_order";
	private _goal = _u getVariable "CP_goal";
	[_team,"intervention"] call CP_capturePeers;
	[_u,"intervention",[_kind,_timing,[_team] call CR_roster]] call CR_event;
	switch (_kind) do {
		case "personal"; case "untreated"; case "offset": { _u doMove _goal; };
		case "team": { _team doMove _goal; };
		case "refresh": { [group _u,currentWaypoint group _u] setWaypointPosition [_goal,0]; };
	};
};
CP_departNative = bcombat_fnc_cover_travel;
bcombat_fnc_cover_travel = {
	private _method = _this call CP_departNative;
	private _member = _this select 0;
	private _team = (group _member) getVariable ["CP_actors",[]];
	if (_team isNotEqualTo []) then {
		private _u = _team select 0;
		if (_u != _member && { _u getVariable ["CP_atIssue",false] }) then {
			private _issued = _u getVariable ["CP_arrivals",[]];
			_issued pushBackUnique _member;
			_u setVariable ["CP_arrivals",_issued];
			if (count _issued == count _team - 1) then { [_team,"issue"] call CP_siblingOrder; };
		};
	};
	_method
};
// Cues
		(group _u) setVariable ["CP_actors",_team];
		_u setVariable ["CP_order",_role];
		_u setVariable ["CP_atIssue",_name in ["race","respond"]];
		{
			private _p = (getPosATL _x) vectorAdd [[12,-12] select (_forEachIndex mod 2),[9,0] select (_forEachIndex>0),0];
			[_p] call _wall;
		} forEach _team;
		if (_role != "untreated") then {
			if (_name == "respond") then { [_u,_v] call _pass; };
			{
				if (_forEachIndex == 0 || { _name == "spaced" && { _forEachIndex > 1 } }) then { continue };
				[_x,_v] call _pass;
			} forEach _team;
		};
		_st set ["first",[_u] call bcombat_fnc_cover_target];
// Clocks
		if (_name == "spaced" && { _role != "untreated" } && { _elapsed >= 0.32 } && { !("other" in _st) }) then {
			_st set ["other",true];
			isNil { [_team select 2,_v] call _pass; };
		};
		if (_elapsed >= 0.85 && { !(_u getVariable ["CP_changed",false]) }) then {
			isNil { [_team,"clock"] call CP_siblingOrder; };
		};
		if (_elapsed >= 1.5 && { !("followup" in _st) }) then {
			_st set ["followup",true];
			isNil {
				[_team,"followup"] call CP_capturePeers;
				if (_name != "respond" && { _role != "untreated" }) then { [_u,_v] call _pass; };
			};
		};
