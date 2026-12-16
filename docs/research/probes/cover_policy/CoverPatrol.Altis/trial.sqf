// Two approaches from the same Altis town in sites_town.sqf, site 3.
// One live opponent and no supplied cues. Keep the original six even if they split.
params ["_case"];
private _b = _case == "streetsB";
private _site = [
	[[25792,21292,0],[25866.2,21366.2,0]],
	[[25640,21244,0],[25714.2,21169.8,0]]
] select _b;
_site params ["_base","_enemyAt"];
private _dir = _base getDir _enemyAt;
private _first = _base getPos [290,_dir];
private _next = _base getPos [190,_dir+90];
private _west = createGroup [west,true];
private _east = createGroup [east,true];
private _crew = [];
for "_i" from 0 to 5 do {
	private _p = (_base getPos [3 * floor (_i / 2),_dir+180]) getPos [1.3,_dir + ([-90,90] select (_i mod 2))];
	private _man = _west createUnit ["B_Soldier_F",_p,[],0,"NONE"];
	_man allowDamage false;
	_man allowFleeing 0;
	_man setDir _dir;
	_crew pushBack _man;
};
_west setBehaviour "AWARE";
_west setCombatMode "YELLOW";
private _opponent = _east createUnit ["O_Soldier_F",_enemyAt,[],0,"NONE"];
_opponent allowDamage false;
_opponent allowFleeing 0;
_opponent setDir (_dir + 180);
_opponent disableAI "PATH";
_east setBehaviour "COMBAT";
_east setCombatMode "YELLOW";
BCP_actors = +_crew;
private _until = time + 8;
waitUntil { sleep 0.1; time > _until || { _crew findIf { !(_x getVariable ["bcombat_init_done",false]) } < 0 } };
private _ready = worldName == "Altis" && { _crew findIf { !(_x getVariable ["bcombat_init_done",false]) } < 0 };
private _wp = _west addWaypoint [_first,0];
private _start = time;
private _note = {
	params ["_text"];
	diag_log format ["[COVER_PATROL] %1 %2 %3",_case,time-_start,_text];
	if (hasInterface) then { hintSilent _text; };
};
private _sample = {
	params ["_stage"];
	{
		diag_log format ["[COVER_PATROL] %1 %2 %3 member %4 %5",_case,time-_start,_stage,_forEachIndex,
			[getPosATL _x,currentCommand _x,_crew find formLeader _x,_crew find formationLeader _x,
				expectedDestination _x,[_x] call bcombat_fnc_task_get_name,[_x] call bcombat_fnc_cover_owns_stop]];
	} forEach _crew;
};
diag_log format ["[COVER_PATROL] scene %1 %2 %3 observer terrain %4 water %5",worldName,_first,_next,
	getTerrainHeightASL [25610,21334],surfaceIsWater [25610,21334]];
[["Street A. Moving north-east. Watch the first detours.","Street B. Moving south-east. Watch the first detours."] select _b] call _note;
private _before = [];
private _after = [];
private _turned = false;
private _early = false;
private _log = 0;
waitUntil {
	sleep 0.1;
	private _elapsed = time - _start;
	if (_elapsed >= 35 && { !isNull _opponent }) then {
		deleteVehicle _opponent;
		["Opponent withdrawn. Watch who rejoins during the lull."] call _note;
	};
	if (_elapsed >= 58 && { _before isEqualTo [] }) then {
		_before = _crew apply { getPosATL _x };
		["edit"] call _sample;
		if (currentWaypoint _west >= count waypoints _west) then {
			_west setCurrentWaypoint (_west addWaypoint [_next,0]);
		} else {
			[_west,currentWaypoint _west] setWaypointPosition [_next,0];
		};
		_turned = (waypointPosition [_west,currentWaypoint _west]) distance2D _next < 0.15;
		[["New order. Turn right toward the south-east.","New order. Turn right toward the south-west."] select _b] call _note;
	};
	if (_elapsed >= 78 && { !_early }) then { _early = true; ["after20"] call _sample; };
	if (_elapsed >= _log) then { _log = _elapsed + 1; ["check"] call _sample; };
	_elapsed >= 120
};
["after62"] call _sample;
_after = _crew apply { getPosATL _x };
["Observation complete. Compare the six paths and their actual final plans in the RPT."] call _note;
BCP_actors = [];
{ deleteVehicle _x; } forEach (_crew + units _east);
if (!isNull _west) then { deleteGroup _west; };
if (!isNull _east) then { deleteGroup _east; };
[_ready,0,_turned,_before,_after]
