// Let the engine finish real short steps. Hold back the scheduled walk's
// early stop so that the final plan and command transitions are observable.
call compile preprocessFileLineNumbers "tests\evidence_helpers.sqf";
private _controls = ["same","east","stop","lock","preempt","cancel"];
private _lanes = ["coast","visible","late","sibling"] + _controls;
for "_i" from 1 to 8 do { _lanes pushBack format ["step%1",_i]; };
private _all = [];
BCT_arrivals = [];
{
	private _base = [600 + 300 * _forEachIndex,5300,0];
	private _pair = [_base] call BCT_screened;
	_pair params ["_u","_target"];
	_all append _pair;
	(group _u) enableAttack false;
	_u disableAI "AUTOTARGET";
	if (_x == "sibling") then {
		private _mate = (group _u) createUnit ["B_Soldier_F",_base vectorAdd [-8,-6,0],[],0,"NONE"];
		{ _mate disableAI _x; } forEach ["FSM","AUTOTARGET","FIREWEAPON"];
		(group _u) selectLeader _u;
		_u setVariable ["BCT_mate",_mate];
		_all pushBack _mate;
	};
	private _spot = _base vectorAdd [3,0,0];
	_u setVariable ["BCT_lane",_x];
	_u setVariable ["BCT_spot",_spot];
	_u setVariable ["BCT_enemy",_target];
	BCT_arrivals pushBack _u;
} forEach _lanes;
[[{ BCT_arrivals findIf { !unitReady _x || { currentCommand _x != "" } } < 0 },4] call BCT_waitUntil,"ready to step"] call BCT_assertTrue;

BCT_intact = bcombat_fnc_owner_peek_intact;
BCT_set = bcombat_fnc_task_set;
bcombat_fnc_task_set = {
	private _ok = _this call BCT_set;
	if (_ok && { (_this select 1) == "bcombat_fnc_task_fire" }) then { (_this select 0) setVariable ["BCT_fire",true]; };
	_ok
};
bcombat_fnc_owner_peek_intact = {
	params ["_u"];
	private _planned = _this call BCT_intact;
	private _lane = _u getVariable ["BCT_lane",""];
	if (_lane == "") exitWith { _planned };
	if (_planned) exitWith { _u setVariable ["BCT_plan",true]; false };
	// At the first scheduled poll after a natural clear, put the soldier
	// just outside arrival range. Finish the last stride on the next frame.
	if (count _this == 1 && { currentCommand _u == "" } && { isNil { _u getVariable "BCT_coast" } }) then {
		_u setVariable ["BCT_coast",time];
		_u setPosATL ((_u getVariable "BCT_spot") vectorAdd [-0.95,0,0]);
	};
	false
};
private _observer = addMissionEventHandler ["EachFrame",{
	{
		private _u = _x;
		private _spot = _u getVariable "BCT_spot";
		private _lane = _u getVariable "BCT_lane";
		if (_u getVariable ["bcombat_peek_watch",false]) then {
			if (_lane == "sibling" && { isNil { _u getVariable "BCT_look" } }) then {
				(_u getVariable "BCT_mate") doMove (_spot vectorAdd [-90,0,0]);
				(_u getVariable "BCT_enemy") setPosATL (_spot vectorAdd [6,7,0]);
			};
			_u setVariable ["BCT_look",true];
		};
		if (_u getVariable ["BCT_plan",false] && { currentCommand _u == "MOVE" }
			&& { (expectedDestination _u) select 1 == "DoNotPlan" }
			&& { isNil { _u getVariable "BCT_coast" } } && { _lane find "step" == 0 }) then {
			[[_u] call BCT_intact,"terminal MOVE cannot be stopped"] call BCT_assertFalse;
			_u setVariable ["BCT_terminal",true];
		};
		if (!isNil { _u getVariable "BCT_coast" } && { isNil { _u getVariable "BCT_tested" } }) then {
			_u setVariable ["BCT_tested",true];
			[!(_u getVariable ["BCT_look",false]) && { !(_u getVariable ["BCT_fire",false]) },_lane + " no response outside range"] call BCT_assertTrue;
			// Set him down standing. In his stride he would coast on for up to 1.5 m: past the end of the container,
			// where he sees the enemy, or out of the 0.8 m round the step in which the look goes on.
			_u setPosATL (_spot vectorAdd [-0.5,0,0]);
			_u setVelocity [0,0,0];
			_u switchMove "AmovPknlMstpSrasWrflDnon";
			switch (_lane) do {
				case "visible": { (_u getVariable "BCT_enemy") setPosATL (_spot vectorAdd [6,7,0]); };
				case "same": { _u doMove _spot; };
				case "east": { _u doMove (_spot vectorAdd [80,0,0]); };
				case "stop": { doStop _u; };
				case "lock": { _u disableAI "COVER"; };
				case "preempt": { [_u] call bcombat_fnc_task_yield_initiative; };
				case "cancel": { _u doMove _spot; _u doFollow _u; };
			};
		};
	} forEach BCT_arrivals;
}];
{
	private _t = _x getVariable "BCT_enemy";
	[[_x,"bcombat_fnc_task_peek",bcombat_task_prio_initiative,[_x getVariable "BCT_spot",_t,"Middle",eyePos _t]]
		call bcombat_fnc_task_set,"short walk admitted"] call BCT_assertTrue;
} forEach BCT_arrivals;
[[{ BCT_arrivals findIf { isNil { _x getVariable "BCT_tested" } } < 0 },8] call BCT_waitUntil,"all final strides observed"] call BCT_assertTrue;
private _late = BCT_arrivals select 2;
[[{ _late getVariable ["bcombat_peek_watch",false] },1] call BCT_waitUntil,"watch on arrival"] call BCT_assertTrue;
_late doMove (_late getVariable "BCT_spot");
(_late getVariable "BCT_enemy") setPosATL (getPosATL _late vectorAdd [6,7,0]);
[[{ BCT_arrivals findIf { [_x] call bcombat_fnc_task_get_name == "bcombat_fnc_task_peek" } < 0 },5] call BCT_waitUntil,"all peeks ended"] call BCT_assertTrue;
removeMissionEventHandler ["EachFrame",_observer];
bcombat_fnc_owner_peek_intact = BCT_intact;
bcombat_fnc_task_set = BCT_set;
BCT_intact = nil;
BCT_set = nil;
private _terminal = { _x getVariable ["BCT_terminal",false] } count BCT_arrivals;
[_terminal > 0,"observed MOVE with terminal DoNotPlan after a confirmed plan"] call BCT_assertTrue;
{
	private _name = _x getVariable "BCT_lane";
	private _look = _x getVariable ["BCT_look",false];
	private _fire = _x getVariable ["BCT_fire",false];
	private _entries = ([_x] call BCT_ownerEntries) select { (_x select 1) == "peek" };
	diag_log format ["[BCOMBAT_TEST] INFO arrival %1 terminal %2 coast %3 look %4 fire %5 command %6 log %7",_name,_x getVariable ["BCT_terminal",false],_x getVariable ["BCT_coast",-1],_look,_fire,currentCommand _x,_entries];
	[_x getVariable ["BCT_plan",false],_name + " received an actual plan"] call BCT_assertTrue;
	[_look,!(_name in _controls || { _name == "visible" }),_name + " watch"] call BCT_assertEqual;
	[_fire,_name in ["visible","sibling"],_name + " fire handoff"] call BCT_assertEqual;
	[_entries findIf { (_x select 4) in ["doFollow self","doMove here"] } < 0,_name + " no movement cleanup"] call BCT_assertTrue;
	[[_x] call bcombat_fnc_owner_has_peek,_name + " no old step remains for cover"] call BCT_assertFalse;
	if (_name == "stop") then { [currentCommand _x,"STOP","Stop stands"] call BCT_assertEqual; };
	if (_name == "east") then {
		[((expectedDestination _x) select 0) distance2D ((_x getVariable "BCT_spot") vectorAdd [80,0,0]) < 0.1,"replacement stands"] call BCT_assertTrue;
	};
} forEach BCT_arrivals;
BCT_arrivals = nil;
[_all] call BCT_cleanup;
call BCT_endEvidence;
