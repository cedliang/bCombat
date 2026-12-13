// Test the command behind a traced change without loading either addon.
if (_mode != "native" || _hc || _cycles != 1 || _window < 2 || _window > 25
	|| !(_case in ["orderA","orderB"]) || !(call BCR_clearStock)) exitWith { false };
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _arms = ["control","retry","forward","reverse"];
private _step = [0,45,0];
if (_case == "orderB") then { reverse _arms; _step = [-27,36,0] };
private _groups = [];
private _people = [];
private _data = [];
private _bad = 0;
BCF_shots = 0;
{
	private _origin = [3000 + 300*_forEachIndex,3100,0];
	private _g = createGroup [west,true];
	private _members = [];
	{
		private _pos = _origin vectorAdd _x;
		private _u = _g createUnit ["B_Soldier_F",_pos,[],0,"NONE"];
		_u setDir 0;
		_u setPosATL _pos;
		[_u] call BCB_prepPassive;
		_u addEventHandler ["FiredMan",{ BCF_shots = BCF_shots + 1 }];
		_members pushBack _u;
	} forEach [[0,0,0],[5,-5,0],[-5,-5,0],[10,-10,0]];
	_groups pushBack [_x,_g,_origin,_members,_origin vectorAdd _step];
	_people append _members;
} forEach _arms;
sleep 2;
private _read = {
	params ["_mark"];
	{
		_x params ["_arm","_g","_origin","_members","_target"];
		if (groupOwner _g != 2 || { leader _g != (_members select 0) }
			|| { units _g isNotEqualTo _members || { formation _g != "WEDGE" || combatMode _g != "BLUE" } }) then {
			_bad = _bad + 1;
		};
		{
			private _u = _x;
			if (!local _u || !alive _u || { owner _u != 2 || { behaviour _u != "COMBAT" }
				|| { !(_u checkAIFeature "PATH") || !(_u checkAIFeature "MOVE") } }) then { _bad = _bad + 1 };
			private _e = expectedDestination _u;
			private _plan = _e param [0,[]];
			_data pushBack ["orderState",_mark,_arm,diag_frameNo,time,_forEachIndex,netId _u,
				_members find (formationLeader _u),_members find (formLeader _u),formationTask _u,currentCommand _u,
				unitReady _u,getUnitState _u,_e param [1,""],if (count _plan < 2) then { -1 } else { _plan distance2D _target },
				_u distance2D _target,velocity _u,currentWaypoint _g];
		} forEach _members;
	} forEach _groups;
};
private _start = -1;
isNil {
	_start = time;
	{
		_x params ["_arm","_g","_origin","_members","_target"];
		{ _x doFollow (leader _g) } forEach (_members select [1]);
		private _wp = _g addWaypoint [_target,0];
		_wp setWaypointType "MOVE";
		_wp setWaypointCompletionRadius 2;
		_g setCurrentWaypoint _wp;
		_data pushBack ["waypoint",_arm,groupOwner _g,formation _g,combatMode _g,_origin,waypointPosition _wp,
			waypointType _wp,waypointCompletionRadius _wp,currentWaypoint _g,_wp select 1];
	} forEach _groups;
};
waitUntil {
	sleep 0.01;
	(time - _start > 6) || { _groups findIf {
		private _ldr = leader (_x select 1);
		private _e = expectedDestination _ldr;
		currentCommand _ldr != "MOVE" || { (_e param [1,""]) != "LEADER PLANNED" }
			|| { (_e select 0) distance2D (_x select 4) > 1 }
	} < 0 }
};
isNil {
	["before"] call _read;
	{
		_x params ["_arm","_g","_origin","_members","_target"];
		if (_arm != "control") then {
			private _ldr = leader _g;
			private _e = expectedDestination _ldr;
			if ((_e param [1,""]) != "LEADER PLANNED") then { _bad = _bad + 1 } else { _ldr doMove (_e select 0) };
		};
	} forEach _groups;
	["repeat"] call _read;
	for "_j" from 1 to 3 do {
		{
			_x params ["_arm","_g","_origin","_members"];
			if (_arm == "forward") then { (_members select _j) doFollow (leader _g) };
			if (_arm == "reverse") then { (_members select (4-_j)) doFollow (leader _g) };
		} forEach _groups;
		[format ["follow%1",_j]] call _read;
	};
};
sleep 0.001;
isNil { ["next"] call _read };
sleep _window;
isNil { ["later"] call _read };
["summary",_start,count allUnits,count allPlayers,_bad,BCF_shots] call BCR_log;
{ _x call BCR_log } forEach _data;
[_people] call BCT_cleanup;
_bad == 0 && BCF_shots == 0
