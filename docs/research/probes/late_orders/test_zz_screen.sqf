// Screen probe: can test_perception's squadmate see the enemy before he is screened, turned away and locked?
//
// Lanes as in that test: an observer, an enemy 34 m north of him, a squadmate 7 m to his left who must not see the enemy.
// The three are created in one frame. The wall follows after _wall frames, the turn and the locks after _lock frames.
// Zero means the same frame as the soldiers. A second later: how many squadmates hold a sighting of their own, and how
// long after creation they got it. BCT_screenLanes lanes at a time: with many soldiers created at once each looks later.
private _cases = [[0, 0], [1, 1], [2, 2], [3, 3], [10, 10], [0, 10], [10, 0]];
private _tally = createHashMap;
private _count = missionNamespace getVariable ["BCT_screenLanes", 1];
for "_round" from 1 to (missionNamespace getVariable ["BCT_screenRounds", 105]) do {
	private _lanes = [];
	private _all = [];
	isNil {
		for "_i" from 0 to _count - 1 do {
			private _case = _cases select ((_i + _round) mod count _cases);
			private _base = [1200 + 900 * (_i mod 7), 1200 + 1200 * floor (_i / 7), 0];
			private _unit = [west, _base] call BCT_spawnUnit;
			private _enemy = [east, _base vectorAdd [0, 34, 0]] call BCT_spawnUnit;
			private _friend = (group _unit) createUnit ["B_Soldier_F", _base vectorAdd [-7, 0, 0], [], 0, "NONE"];
			_all append [_unit, _enemy, _friend];
			private _place = {
				params ["_base", "_all"];
				private _wall = createVehicle ["Land_CncWall4_F", _base vectorAdd [-7, 4, 0], [], 0, "CAN_COLLIDE"];
				_wall setDir 0;
				_all pushBack _wall;
			};
			private _bind = {
				params ["_unit", "_enemy", "_friend"];
				{
					_x allowDamage false;
					_x setUnitPos "UP";
					_x disableAI "MOVE";
					_x disableAI "AUTOCOMBAT";
					(group _x) setCombatMode "BLUE";
				} forEach [_unit, _enemy, _friend];
				{ removeAllWeapons _x; _x disableAI "ALL"; } forEach [_friend, _enemy];
				_friend setDir 180;
				_friend doWatch objNull;
				_unit disableAI "FSM";
				_unit setDir 0;
			};
			{
				_x params ["_after", "_code", "_args"];
				if (_after == 0) then { _args call _code; } else {
					[{ diag_frameNo >= (_this select 0) }, { (_this select 2) call (_this select 1); }, [diag_frameNo + _after, _code, _args]] call CBA_fnc_waitUntilAndExecute;
				};
			} forEach [[_case select 0, _place, [_base, _all]], [_case select 1, _bind, [_unit, _enemy, _friend]]];
			_lanes pushBack [_case, _unit, _enemy, _friend, time];
		};
	};
	sleep ([1, 3] select (_count > 7));
	{
		_x params ["_case", "_unit", "_enemy", "_friend", "_born"];
		private _his = (_friend targetKnowledge _enemy) select 2;
		private _own = (_unit targetKnowledge _enemy) select 2;
		private _row = _tally getOrDefault [_case, [0, 0, 0, []], true];
		_row set [0, (_row select 0) + 1];
		if (_own >= 0) then { _row set [1, (_row select 1) + 1]; };
		if (_his >= 0) then { _row set [2, (_row select 2) + 1]; (_row select 3) pushBack parseNumber ((_his - _born) toFixed 3); };
	} forEach _lanes;
	{ deleteVehicle _x; } forEach _all;
	sleep 0.2;
};
{
	(_tally getOrDefault [_x, [0, 0, 0, []]]) params ["_n", "_own", "_his", "_when"];
	diag_log format ["[screen] wall after %1 frames, locks after %2: lanes %3, observer saw %4, squadmate saw %5, first at %6 s", _x select 0, _x select 1, _n, _own, _his, _when];
} forEach _cases;
diag_log format ["[screen] fps %1", diag_fps toFixed 0];
[true, "screen probe ran"] call BCT_assertTrue;
