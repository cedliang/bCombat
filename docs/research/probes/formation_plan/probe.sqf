// One open WEDGE with a single waypoint. Read every frame, flush after observation.
if (_hc || !(_mode in ["native","normal","detail"]) || _cycles != 1 || _window < 15 || _window > 60 || !(call BCR_clearStock)) exitWith { false };
if !(_case in ["north","eastward","westward"]) exitWith { false };
call compile preprocessFileLineNumbers "bench\helpers.sqf";
BCF_base = [1800,4100,0];
BCF_point = {
	if (count _this < 2 || { (_this select [0,2]) isEqualTo [0,0] }) exitWith { [] };
	[(_this select 0) - (BCF_base select 0), (_this select 1) - (BCF_base select 1)]
};
BCF_shots = 0;
BCF_bad = 0;
BCF_peak = 0;
BCF_data = [];
BCF_team = [];
BCF_group = createGroup [west,true];
{
	private _start = BCF_base vectorAdd _x;
	private _u = BCF_group createUnit ["B_Soldier_F",_start,[],0,"NONE"];
	_u setPosATL _start;
	_u setDir 0;
	[_u] call BCB_prepPassive;
	BCF_team pushBack _u;
} forEach [[0,0,0],[3.5,-3.5,0],[-3.5,-3.5,0],[7,-7,0]];
BCF_group setBehaviour "COMBAT";
BCF_enemy = [east,BCF_base vectorAdd [0,126,0]] call BCT_spawnUnit;
[BCF_enemy] call BCB_prepUnarmed;
BCF_enemy disableAI "ALL";
BCF_enemy setDir 180;
{ _x addEventHandler ["FiredMan",{ BCF_shots = BCF_shots + 1 }] } forEach (BCF_team + [BCF_enemy]);
sleep 1.5;
BCF_check = {
	if (groupOwner BCF_group != 2 || { formation BCF_group != "WEDGE" || { combatMode BCF_group != "BLUE" }
		|| { units BCF_group isNotEqualTo BCF_team } || { leader BCF_group != (BCF_team select 0) }
		|| { !local BCF_enemy || !alive BCF_enemy } || { BCF_team findIf {
			!alive _x || !local _x || { owner _x != 2 || { behaviour _x != "COMBAT" }
				|| { !(_x checkAIFeature "PATH") || !(_x checkAIFeature "MOVE") } }
		} >= 0 }
	}) then { BCF_bad = BCF_bad + 1 };
};
BCF_read = {
	private _t = time;
	private _f = diag_frameNo;
	private _tick = diag_tickTime;
	call BCF_check;
	{
		private _e = expectedDestination _x;
		BCF_data pushBack ["line",_f,_t,_forEachIndex,(getPosATL _x) call BCF_point,velocity _x,
			(formationPosition _x) call BCF_point,(_e param [0,[]]) call BCF_point,_e param [1,""],
			BCF_team find (formationLeader _x), BCF_team find (formLeader _x),formationDirection _x,
			currentCommand _x,getUnitState _x,formationTask _x,unitReady _x,currentWaypoint BCF_group];
	} forEach BCF_team;
	if (_f != diag_frameNo) then { BCF_bad = BCF_bad + 1 };
	BCF_peak = BCF_peak max (1000 * (diag_tickTime - _tick));
};
private _goal = switch (_case) do {
	case "eastward": { [33,44,0] };
	case "westward": { [-33,44,0] };
	default { [0,55,0] };
};
private _controls = {
	params ["_tag"];
	[_tag,BCF_team apply {
		[netId _x,_x getVariable ["bcombat_init_done",false],if (_loaded) then { [_x] call bcombat_fnc_in_scope } else { false },
			_x getVariable ["bcombat_degradation_cache",[]],count (_x getVariable ["bcombat_owner_log",[]])]
	}] call BCR_log;
};
["before"] call _controls;
private _startTime = -1;
private _id = -1;
isNil {
	{ _x doFollow (leader BCF_group) } forEach (BCF_team select [1]);
	{ _x reveal [BCF_enemy,4] } forEach BCF_team;
	private _wp = BCF_group addWaypoint [BCF_base vectorAdd _goal,0];
	_wp setWaypointType "MOVE";
	_wp setWaypointCompletionRadius 2;
	BCF_group setCurrentWaypoint _wp;
	_startTime = time;
	BCF_data pushBack ["order",_startTime,diag_frameNo,count allUnits,count allPlayers,formation BCF_group,
		groupOwner BCF_group,combatMode BCF_group,_wp select 1,currentWaypoint BCF_group,
		(waypointPosition _wp) call BCF_point,waypointType _wp,waypointCompletionRadius _wp,
		BCF_team apply { [netId _x,side _x == west,_x knowsAbout BCF_enemy,_x checkAIFeature "AUTOCOMBAT"] },
		[side BCF_enemy == east,owner BCF_enemy,(getPosATL BCF_enemy) call BCF_point]];
	call BCF_check;
	_id = addMissionEventHandler ["EachFrame",{ call BCF_read }];
};
sleep _window;
removeMissionEventHandler ["EachFrame",_id];
["after"] call _controls;
["summary",time,count BCF_data,BCF_bad,BCF_peak,BCF_shots,count allUnits] call BCR_log;
{ _x call BCR_log } forEach BCF_data;
[BCF_team + [BCF_enemy]] call BCT_cleanup;
BCF_bad == 0 && BCF_shots == 0
