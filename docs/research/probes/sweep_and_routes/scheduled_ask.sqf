// Why a planner now and then never answers. Eight planners are asked for in one go, first from unscheduled code and then
// from this scheduled script, beside none, 20 and 60 busy scripts. Engine commands only, bCombat has no part in it.
// Between calculatePath and the handler for its answer the scheduler can stop the script. The answer comes 2 to 4 frames
// after the question and finds no handler.
params ["_base", "_n"];
call compile preprocessFileLineNumbers "probes\common.sqf";
private _rounds = ceil (_n / 8);
private _spots = [];
private _made = [];
for "_i" from 0 to 7 do {
	private _at = _base vectorAdd [0, 60 * _i, 0];
	_spots pushBack _at;
	{
		private _w = createVehicle ["Land_CncWall4_F", _at vectorAdd [_x, 0, 0], [], 0, "CAN_COLLIDE"];
		_w setDir 90;
		_w setPosATL (_at vectorAdd [_x, 0, 0]);
		_made pushBack _w;
	} forEach [6, 28];
};
sleep 2;
{
	_x params ["_how", "_busy"];
	CM_go = true;
	for "_i" from 1 to _busy do { [] spawn { while { CM_go } do { sqrt 2 } } };
	sleep 0.5;
	private _lost = 0;
	private _frames = [];
	for "_r" from 1 to _rounds do {
		private _ask = {
			CM_rows = [];
			CM_f = diag_frameNo;
			{
				private _a = calculatePath ["man", "CARELESS", _x, _x vectorAdd [[14, 40] select (_r mod 2), 0, 0]];
				private _row = [_a, []];
				CM_rows pushBack _row;
				_a setVariable ["cm", _row];
				_a allowDamage false;
				_a addEventHandler ["PathCalculated", {
					params ["_agent", "_path"];
					if (count _path < 2) exitWith {};
					((_agent getVariable "cm") select 1) pushBack (diag_frameNo - CM_f);
					deleteVehicle _agent;
				}];
			} forEach _spots;
		};
		if (_how == "unscheduled") then { isNil _ask } else { call _ask };
		sleep 1.5;
		{ deleteVehicle (_x select 0) } forEach CM_rows;
		_lost = _lost + ({ (_x select 1) isEqualTo [] } count CM_rows);
		{ _frames append (_x select 1) } forEach CM_rows;
		sleep 0.2;
	};
	CM_go = false;
	sleep 0.3;
	_frames sort true;
	["asked %1, busy scripts %2: planners %3, never answered %4, frames to the answer %5 to %6", _how, _busy, 8 * _rounds, _lost, _frames param [0, -1], _frames param [count _frames - 1, -1]] call CM_say;
} forEach [["unscheduled", 0], ["scheduled", 0], ["unscheduled", 20], ["scheduled", 20], ["unscheduled", 60], ["scheduled", 60]];
{ deleteVehicle _x } forEach _made;
["scheduled_ask"] call CM_reply;
