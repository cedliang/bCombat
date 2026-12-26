// One column and the perimeter squad from the three-town scene.
// The scene sets the clocks and moves the opposition. It reads no observation.
call compile preprocessFileLineNumbers "bench\teamfight_layouts.sqf";
call compile preprocessFileLineNumbers "observe.sqf";
QS_config params ["_start","_home","_goal","_orientation","_fight","_march"];
private _west = _orientation == "w";
private _column = [[east,west] select _west,_start,45,"RED","COLUMN",8,"AWARE",true] call BTF_spawnSquad;
private _post = [[west,east] select _west,_home,225,"YELLOW","LINE",8,"COMBAT",true] call BTF_spawnSquad;
_column params ["_force","_attackers"];
_post params ["_defence","_guards"];
[createHashMapFromArray [["group",_force]],_goal,false] call BTF_setSquadGoal;
[_guards,_attackers] call QS_start;
[_guards + _attackers,"town post"] call BTF_waitAllInit;
private _when = QS_zero + _fight;
waitUntil { sleep 0.02; time >= _when };

// A clear patch in the lee of the town, tested against a fixed sector
// around the post, never against the actual places of its defenders.
private _eyes = [0,90,180,270] apply { AGLToASL ((_home getPos [24,_x]) vectorAdd [0,0,1.65]) };
_eyes pushBack (AGLToASL (_home vectorAdd [0,0,1.65]));
private _occupied = [];
private _shelter = {
	params ["_man","_base"];
	private _best = [];
	private _most = -1;
	private _back = _home getDir _base;
	{
		private _distance = _x;
		{
			private _at = _base getPos [_distance,_back + _x];
			if (_at distance2D _home < 70 || { surfaceIsWater _at }) then { continue };
			_at = _at findEmptyPosition [0,4,typeOf _man];
			if (_at isEqualTo [] || { surfaceIsWater _at } || { _occupied findIf { _x distance2D _at < 2 } >= 0 }) then { continue };
			_at set [2,0];
			private _top = (AGLToASL _at) vectorAdd [0,0,1.6];
			private _low = _top vectorDiff [0,0,1];
			if (lineIntersects [_low,_top vectorAdd [0,0,5],_man]) then { continue };
			private _hard = { [_x,_top,_man] call bcombat_fnc_is_hard_occluded } count _eyes;
			private _score = _hard + 6 * ({ [_x,_low,_man] call bcombat_fnc_is_hard_occluded } count _eyes);
			if (_score > _most) then { _best = _at; _most = _score; };
			if (_most == 35) exitWith {};
		} forEach [0,30,-30,60,-60,85,-85];
		if (_most == 35) exitWith {};
	} forEach [8,14,21,30,42,55,75,95,120,155,190];
	if (_best isEqualTo []) then { _best = _start vectorAdd [0,-20,0]; };
	_occupied pushBack _best;
	[_best,_most]
};

["withdraw",time] call QS_log;
private _return = [];
isNil {
	_force setCombatMode "BLUE";
	{
		if (!alive _x) then { continue };
		_return pushBack [_x,getPosATL _x];
		_x setUnitCombatMode "BLUE";
		_x disableAI "FIREWEAPON";
		_x disableAI "PATH";
		_x stop true;
		_x setUnitPos "DOWN";
	} forEach _attackers;
};
{
	_x params ["_man","_base"];
	([_man,_base] call _shelter) params ["_at","_score"];
	if (alive _man) then {
		_man setPosATL _at;
		["withdrawn",time,_attackers find _man,_base distance2D _at,_score] call QS_log;
	};
} forEach _return;
private _rest = time + 10;
waitUntil { sleep 0.02; time >= _rest };
private _length = if (isNil "QS_quiet") then { [300,210] select _march } else { QS_quiet };
isNil {
	QS_lull = time;
	QS_length = _length;
	["lull",time,_length,diag_tickTime - QS_wall] call QS_log;
};
waitUntil { sleep 0.01; time >= QS_lull + _length };
isNil {
	QS_after = time;
	["after",time,_march,diag_tickTime - QS_wall] call QS_log;
	call QS_snapshot;
	if (_march) then {
		private _to = _home vectorAdd [34,70,0];
		private _wp = _defence addWaypoint [_to,0];
		_wp setWaypointType "MOVE";
		_defence setCurrentWaypoint _wp;
		["order",time,_guards find leader _defence,_to] call QS_log;
	} else {
		_force setCombatMode "RED";
		{
			_x params ["_man","_base"];
			if (!alive _man) then { continue };
			// With an early return he comes on from where he hid. Put back, he would stand in full view at once.
			if (isNil "QS_quiet") then { _man setPosATL _base; };
			_man setUnitPos "AUTO";
			_man stop false;
			_man enableAI "PATH";
			_man enableAI "FIREWEAPON";
			_man setUnitCombatMode "RED";
			_man doMove _goal;
		} forEach _return;
	};
};
waitUntil { sleep 0.05; time >= QS_after + (if (isNil "QS_quiet" || { _march }) then { [100,90] select _march } else { 120 }) };
call QS_finish;
true
