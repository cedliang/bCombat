// The proposed convention gives an editable MOVE precedence on a match.
// Both private points are real. Log the sacrifice against the untreated
// soldier. test_cover_route still requires private ownership in that case.
call compile preprocessFileLineNumbers "tests\cover_launch_helpers.sqf";
call compile preprocessFileLineNumbers "tests\cover_waypoint_helpers.sqf";
call compile preprocessFileLineNumbers "bench\launch_observe.sqf";
private _saved = [bcombat_degradation_distance,bcombat_debug_enable,bcombat_allow_direct_hop,
	bcombat_allow_initiative,bcombat_allow_halt_cover];
bcombat_degradation_distance = -1;
bcombat_debug_enable = true;
bcombat_allow_direct_hop = false;
bcombat_allow_initiative = false;
bcombat_allow_halt_cover = false;
private _actors = [];
private _cases = [];
{
	private _kind = _x;
	private _offset = 875 + _forEachIndex * 1850;
	{
		private _base = [_offset + _forEachIndex * 710,5250,0];
		private _u = [west,_base] call BCT_spawnUnit;
		group _u setBehaviour "AWARE";
		_u setDir 0;
		_u setUnitPos "UP";
		_actors pushBack _u;
		private _name = _kind + ([" control"," detour"] select _x);
		private _wp = _base vectorAdd [0,520,0];
		private _prior = _wp vectorAdd [[0,120] select (_kind=="different"),0,0];
		_cases pushBack [_u,_kind,_x,_name,_wp,_prior,_base vectorAdd [-420,135,0],_base vectorAdd [330,190,0]];
	} forEach [true,false];
} forEach ["route","matching","different","replacement","locked"];
{ [[_x] call BCT_waitUnitInit,"convention soldier ready"] call BCT_assertTrue; } forEach _actors;
{ group (_x select 0) addWaypoint [_x select 4,0]; } forEach _cases;
[[{ _cases findIf { !([_x select 0,_x select 4] call BCT_routePlan) } < 0 },6] call BCT_waitUntil,
	"all solo actors started on a live editable MOVE"] call BCT_assertTrue;
sleep 1;
{
	_x params ["_u","_kind","","","","_prior"];
	if (_kind in ["matching","different"]) then { _u doMove _prior; };
} forEach _cases;
sleep 1;
call BCB_launchObserve;
{
	_x params ["_u","","_detour","_name","","_prior"];
	[[_u,_prior] call BCT_routePlan && { count formationMembers _u == 1 },_name+" prior plan visible"] call BCT_assertTrue;
	if (!_detour) then { continue };
	private _spot = getPosATL _u vectorAdd [10,0,0];
	private _s = [_u,objNull,false,"request",-1,bcombat_task_prio_cover] call bcombat_fnc_cover_situation;
	[[_s,[_spot,objNull,2,createHashMap]] call bcombat_fnc_cover_dispatch,"move",_name+" admitted"] call BCT_assertEqual;
} forEach _cases;
private _pending = (_cases select { _x select 2 }) apply { _x select 0 };
[[{
	{
		if (isNull _x) then { continue };
		private _u = _x;
		if (currentCommand _u == "STOP" && { !([_u] call bcombat_fnc_cover_moving) }
			&& { ([_u,"holding"] call BCT_ownerEntries) isNotEqualTo [] }) then {
			[_u,time+60,time+60] call bcombat_fnc_cover_hold_begin;
			_pending set [_forEachIndex,objNull];
		};
	} forEach _pending;
	(_pending findIf { !isNull _x }) < 0
},16,0.05] call BCT_waitUntil,"five actual arrivals at an owned stop"] call BCT_assertTrue;
call BCB_launchRestore;
sleep 0.5;
{
	_x params ["_u","_kind","_detour","_name","","","","_replacement"];
	private _issues = _u getVariable ["BCB_issues",[]];
	[count _issues,parseNumber _detour,_name+" native issue count"] call BCT_assertEqual;
	if (_detour) then {
		private _first = _issues param [0,[]];
		[_first param [0,"none"],"doMove",_name+" actual method"] call BCT_assertEqual;
		[(_first param [2,getPosATL _u]) distance2D _u > 5,_name+" physically moved"] call BCT_assertTrue;
		[_first param [5,false],_kind!="different",_name+" editable claim"] call BCT_assertEqual;
	};
	if (_kind=="replacement") then { _u doMove _replacement; };
} forEach _cases;
sleep 0.5;
{
	_x params ["_u","_kind","_detour","_name","","","_turn"];
	if (_detour) then {
		isNil {
			if (_kind=="locked") then {
				_u disableAI "PATH";
				[_u,time,time] call bcombat_fnc_cover_hold_begin;
				[_u] call bcombat_fnc_task_rejoin;
				[[_u,"move"] call bcombat_fnc_owner_holds,_name+" held during lock"] call BCT_assertTrue;
				_u enableAI "PATH";
			};
			[_u,time,time] call bcombat_fnc_cover_hold_begin;
			[_u] call bcombat_fnc_task_rejoin;
		};
		private _expected = switch (_kind) do {
			case "replacement": { "none" };
			case "different": { "doMove prior move" };
			default { "doFollow self" };
		};
		[([_u,"released"] call BCT_ownerLastEntry) param [4,"none"],_expected,_name+" hand-back"] call BCT_assertEqual;
	};
} forEach _cases;
sleep 1;
{
	_x params ["_u","","","","","","_turn"];
	_x pushBack getPosATL _u;
	[group _u,currentWaypoint group _u] setWaypointPosition [_turn,0];
} forEach _cases;
sleep 17;
{
	_x params ["_u","_kind","_detour","_name","","_prior","_turn","_replacement","_before"];
	private _goal = switch (_kind) do {
		case "replacement": { _replacement };
		case "different": { _prior };
		case "matching": { [_prior,_turn] select _detour };
		default { _turn };
	};
	private _gain = (_before distance2D _goal)-(_u distance2D _goal);
	diag_log format ["[BCOMBAT_TEST] INFO solo convention %1 %2 gain %3 goal %4 plan %5",clientOwner,_name,_gain,_goal,expectedDestination _u];
	[[_u,_goal] call BCT_routePlan,_name+" held its designated plan"] call BCT_assertTrue;
	[_gain > 10,_name+" travelled on the designated plan"] call BCT_assertTrue;
	[[_u] call BCT_routeClean,_name+" released state"] call BCT_assertTrue;
} forEach _cases;
[_actors] call BCT_cleanup;
bcombat_degradation_distance = _saved select 0;
bcombat_debug_enable = _saved select 1;
bcombat_allow_direct_hop = _saved select 2;
bcombat_allow_initiative = _saved select 3;
bcombat_allow_halt_cover = _saved select 4;
