// One incoming window, a real waypoint edit at first issue and
// another opportunity after the ordinary search budget. Keep the actual
// collector, utility comparison, ownership and travel on both attempts.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
call compile preprocessFileLineNumbers "tests\cover_launch_helpers.sqf";
call compile preprocessFileLineNumbers "tests\cover_waypoint_helpers.sqf";
call compile preprocessFileLineNumbers "bench\launch_observe.sqf";
private _saved = [bcombat_degradation_distance, bcombat_debug_enable, bcombat_allow_smoke_grenades, bcombat_allow_halt_cover];
bcombat_degradation_distance = -1;
bcombat_debug_enable = true;
bcombat_allow_smoke_grenades = false;
bcombat_allow_halt_cover = false;
private _cases = [];
private _people = [];
private _walls = [];
private _makeWall = {
	params ["_where"];
	private _wall = createVehicle ["Land_Stone_8m_F",_where,[],0,"CAN_COLLIDE"];
	_wall setDir 0;
	_wall setPosATL _where;
	_walls pushBack _wall;
	_wall
};
{
	private _base = [900 + 2250 * (_forEachIndex mod 4),850 + 3100 * floor (_forEachIndex / 4),0];
	if (_x in ["immediate","array"]) then {
		_base = [1970,[2320,5420] select (_x == "array"),0];
	};
	private _u = [west,_base] call BCT_spawnUnit;
	private _p = objNull;
	if !(_x in ["solo","immediate"]) then { _p = (group _u) createUnit ["B_Soldier_F",_base vectorAdd [5,-5,0],[],0,"NONE"]; };
	private _team = [_u,_p] - [objNull];
	private _v = [east,_base vectorAdd [0,165,0]] call BCT_spawnUnit;
	{ [_x] call BCB_prepPassive; _x setDir 0; _x setUnitPos "UP"; } forEach _team;
	[_v] call BCB_prepUnarmed;
	_v disableAI "ALL";
	(group _u) setBehaviour "AWARE";
	_people append (_team + [_v]);
	_u setVariable ["BCT_editTo",_base vectorAdd [-200,160,0]];
	_cases pushBack [_u,_p,_v,_x,_base vectorAdd [0,510,0]];
} forEach ["turn","shift","stop","point","team","lock","final","another","cancel","busy","occupied","solo","immediate","array"];
{ [[_x] call BCT_waitUnitInit, "reconsideration actor"] call BCT_assertTrue; } forEach _people;
{
	_x params ["_u","","_v","","_north"];
	_u reveal [_v,4];
	(group _u) addWaypoint [_north,0];
} forEach _cases;
[[{ _cases findIf { !([_x select 0,_x select 4] call BCT_routePlan) } < 0 },6] call BCT_waitUntil,
	"acquired routes before incoming reaction"] call BCT_assertTrue;
sleep 4;

call BCB_launchObserve;
BCT_replanLaunch = bcombat_fnc_cover_launch;
bcombat_fnc_cover_launch = {
	private _u = _this select 0;
	if (count _this >= 4 && { _u getVariable ["BCT_applyEdit",false] }) then {
		_u setVariable ["BCT_applyEdit",nil];
		private _g = group _u;
		[_g,currentWaypoint _g] setWaypointPosition [_u getVariable "BCT_editTo",0];
	};
	private _ok = _this call BCT_replanLaunch;
	// A matching order on the cancellation frame can already be
	// indistinguishable from the editable route on the next frame.
	private _inGap = _u getVariable ["BCT_inGap",""];
	if (!_ok && { count _this >= 4 } && { _inGap != "" }) then {
		_u setVariable ["BCT_inGap",nil];
		_u setVariable ["BCT_firstVeto",!isNil { _u getVariable "bcombat_cover_replan" }];
		private _goal = _u getVariable "BCT_editTo";
		if (_inGap == "array") then { (units group _u) doMove _goal; } else { _u doMove _goal; };
	};
	_ok
};
private _start = time;
isNil {
	_start = time;
	{
		_x params ["_u","","_v","_case"];
		_x pushBack ([(getPosATL _u) vectorAdd [-12,0,0]] call _makeWall);
		_u setVariable ["BCT_applyEdit",true];
		if (_case in ["immediate","array"]) then { _u setVariable ["BCT_inGap",_case]; };
		_u setVariable ["bcombat_suppression_level",100];
		[_u,_v,getPosATL _v,1] call bcombat_fnc_bullet_incoming;
		private _spot = [_u] call bcombat_fnc_cover_target;
		[_spot isNotEqualTo [], _case + " first offer accepted"] call BCT_assertTrue;
		_x append [_spot,_u getVariable "bcombat_bullet_last_window"];
	} forEach _cases;
};
waitUntil { time - _start >= 0.5 };
{
	_x params ["_u","_p","","_case","","_wall"];
	if (_case in ["immediate","array"]) then {
		[_u getVariable ["BCT_firstVeto",false],_case + " intervened immediately after actual veto"] call BCT_assertTrue;
		[isNil { _u getVariable "bcombat_cover_replan" },_case + " canceled in the handoff"] call BCT_assertTrue;
	} else {
		[!isNil { _u getVariable "bcombat_cover_replan" },_case + " fresh comparison pending"] call BCT_assertTrue;
	};
	[[_u,"move"] call bcombat_fnc_owner_holds,_case + " no interim movement claim"] call BCT_assertFalse;
	[(group _u) getVariable ["bcombat_cover_blacklist",[]],[],_case + " old reservation cleared"] call BCT_assertEqual;
	[_u getVariable ["bcombat_move_to_cover_checktime",-1],_start,_case + " no long charge on veto"] call BCT_assertEqual;
	switch (_case) do {
		case "shift": {
			deleteVehicle _wall;
			[(getPosATL _u) vectorAdd [10,4,0]] call _makeWall;
		};
		case "stop": { doStop _u; };
		case "point": { _u doMove (_u getVariable "BCT_editTo"); };
		case "team": { [_u,_p] doMove (_u getVariable "BCT_editTo"); };
		case "cancel": { [_u] call bcombat_fnc_task_clear; };
		case "lock": { _u disableAI "PATH"; };
		case "final"; case "busy"; case "occupied"; case "another": {
			_u setVariable ["BCT_launchCase",["ordinary",_case,{
				params ["_u","_case"];
				private _g = group _u;
				_u setVariable ["BCT_second",true];
				private _spot = [_u] call bcombat_fnc_cover_target;
				if (_case == "busy") exitWith {
					[((units _g) - [_u]) select 0,_spot,4] call bcombat_fnc_cover_blacklist_add;
				};
				if (_case == "occupied") exitWith {
					private _other = [west,_spot] call BCT_spawnUnit;
					_other disableAI "ALL";
					_other setPosATL _spot;
					_u setVariable ["BCT_occupant",_other];
				};
				if (_case == "final") then {
					(units _g) doMove (_u getVariable "BCT_editTo");
					sleep 0.2;
				} else {
					[_g,currentWaypoint _g] setWaypointPosition [(getPosATL _u) vectorAdd [0,350,0],0];
				};
			}]];
		};
	};
} forEach _cases;
waitUntil { time - _start >= 6 };
bcombat_fnc_cover_launch = BCT_replanLaunch;
BCT_replanLaunch = nil;
call BCB_launchRestore;
{
	_x params ["_u","","","_case","","","_spot","_window"];
	private _starts = _u getVariable ["BCB_issues",[]];
	private _allowed = _case in ["turn","shift","solo"];
	private _late = _case in ["final","another","busy","occupied"];
	[(_u getVariable ["bcombat_bullet_last_window",[]]) isEqualRef _window,_case + " one real window"] call BCT_assertTrue;
	[_u getVariable ["bcombat_suppression_time",-1],_start,_case + " unmodified stimulus time"] call BCT_assertEqual;
	[_u getVariable ["BCB_searches",0],[1,2] select (_allowed || _late),_case + " bounded work"] call BCT_assertEqual;
	[isNil { _u getVariable "bcombat_cover_replan" },_case + " released opportunity"] call BCT_assertTrue;
	[count _starts,parseNumber _allowed,_case + " actual starts"] call BCT_assertEqual;
	if (_late) then { [_u getVariable ["BCT_second",false], _case + " changed in second scheduled probe"] call BCT_assertTrue; };
	if (_allowed && { _starts isNotEqualTo [] }) then {
		(_starts select 0) params ["","_at","_from","_dest"];
		[_at - _start > 1 && { _at - _start < 1.4 }, _case + " start within the window"] call BCT_assertTrue;
		[(_from distance2D _dest) - (_u distance2D _dest) > 2,_case + " physical approach"] call BCT_assertTrue;
		if (_case == "solo") then { [_starts select 0 select 5,"solo actually tracked the new waypoint"] call BCT_assertTrue; };
		if (_case == "shift") then { [_spot distance2D _dest > 8, "new wall on the opposite side"] call BCT_assertTrue; };
	} else {
		[[_u,"move"] call bcombat_fnc_owner_holds,_case + " no move after veto"] call BCT_assertFalse;
		[(_u getVariable ["bcombat_move_to_cover_checktime",-1]) < _start + 2,_case + " no long veto cost"] call BCT_assertTrue;
	};
	if (_case in ["busy","occupied"]) then {
		[([_u,"abandoned"] call BCT_ownerLastEntry) param [5,""],"destination unavailable",
			_case + " confirmed again at actual issue"] call BCT_assertEqual;
	};
	if (!isNil { _u getVariable "BCT_occupant" }) then { _people pushBack (_u getVariable "BCT_occupant"); };
	[_u] call bcombat_fnc_task_clear;
} forEach _cases;
// The matching command must keep its original point through a later
// group edit. Require physical progress by both members of the array.
private _turn = [];
{
	_x params ["_u","","","_case"];
	if !(_case in ["immediate","array"]) then { continue };
	private _goal = _u getVariable "BCT_editTo";
	private _g = group _u;
	{ _turn pushBack [_x,_u,_goal,_x distance2D _goal]; } forEach units _g;
	[_g,currentWaypoint _g] setWaypointPosition [_goal vectorAdd [-320,-230,0],0];
} forEach _cases;
[count _turn,3,"all recipients of the two orders"] call BCT_assertEqual;
[[{
	_turn findIf {
		_x params ["_member","_u","_goal","_before"];
		formLeader _member != _u || { formationLeader _member != _u } || { !([_u,_goal] call BCT_routePlan) }
			|| { _before - (_member distance2D _goal) <= 10 }
	} < 0
},10,0.1] call BCT_waitUntil,"solo and both team members physically follow the fixed point after a route edit"] call BCT_assertTrue;
[_people + _walls] call BCT_cleanup;
bcombat_degradation_distance = _saved select 0;
bcombat_debug_enable = _saved select 1;
bcombat_allow_smoke_grenades = _saved select 2;
bcombat_allow_halt_cover = _saved select 3;
