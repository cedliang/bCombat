// The lines behind the runs to cover that were aimed at a corner, asked of the engine on the ground of the recorded fights, without a
// fight (docs/plans/corner_routine.md#why-the-aimed-run-lost). aimed.py writes the places to tests\aimed_data.txt and reads the
// answers. A run: [number, scene, his place at the hold, 3 s later, the enemy the cover was chosen against as the run was asked for,
// where he believed him, the same enemy at the hold, 3 s later, where the run began, how far its end was then and at the hold, the
// living enemies at the hold, 3 s later, the hits: [he, the shooter, the enemy chosen against]]. A place is [x, y, stance].
//   [AIM] ["lines", number, at the hold, 3 s later]   ["spots", number, against the true place, against the believed one, how many see each]
//         ["viewers", number, of his place, 3 s later]   ["hits", number, heights of him that the shooter sees and the enemy chosen against]
// "lines" are, for each place of the enemy that is known: heights of a kneeling man he sees (1 knee, 2 middle, 4 chest), the middle 0.2 m to
// the left and right (8, 16), and the metres to the edge of what hides the kneeling man within 3 m: + inside, - outside, and its side.
AI_eye = [1.7, 1.15, 0.35, 0.35];
AI_aim = [1.3, 1.0, 0.3, 0.3];
AI_bodies = [[0.5, 1.0, 1.45], [0.35, 0.75, 1.1], [0.12, 0.2, 0.3], [0.12, 0.2, 0.3]];
AI_origin = [3000, 3000, 0];
AI_at = { params ["_p", ["_z", 0]]; private _at = AI_origin vectorAdd [_p select 0, _p select 1, 0]; _at set [2, (getTerrainHeightASL _at) + _z]; _at };
AI_free = { params ["_a", "_b"]; lineIntersectsSurfaces [_a, _b, objNull, objNull, true, 1, "FIRE", "VIEW"] isEqualTo [] };
AI_round = { parseNumber (_this toFixed 2) };
AI_lines = {
	params ["_place", "_enemy"];
	if (_place isEqualTo [] || { _enemy isEqualTo [] }) exitWith { [] };
	private _eye = [_enemy, AI_eye select (_enemy param [2, 1])] call AI_at;
	private _foot = [_place] call AI_at;
	private _to = _eye vectorDiff _foot;
	private _right = vectorNormalized [_to select 1, -(_to select 0), 0];
	private _mask = 0;
	{
		_x params ["_bit", "_aside", "_z"];
		if ([_eye, _foot vectorAdd (_right vectorMultiply _aside) vectorAdd [0, 0, _z]] call AI_free) then { _mask = _mask + _bit; };
	} forEach [[1, 0, 0.35], [2, 0, 0.75], [4, 0, 1.1], [8, -0.2, 0.75], [16, 0.2, 0.75]];
	private _covered = { [_foot vectorAdd (_right vectorMultiply _this), _eye, objNull] call bcombat_fnc_corner_covered };
	private _is = 0 call _covered;
	private _edge = [3, ""];
	for "_i" from 1 to 60 do {
		if (((-0.05 * _i) call _covered) isNotEqualTo _is) exitWith { _edge = [0.05 * _i, "L"]; };
		if (((0.05 * _i) call _covered) isNotEqualTo _is) exitWith { _edge = [0.05 * _i, "R"]; };
	};
	[_mask, ([-1, 1] select _is) * (_edge select 0), _edge select 1]
};
AI_viewers = {
	params ["_place", "_foes"];
	if (_place isEqualTo []) exitWith { [] };
	private _middle = [_place, 0.75] call AI_at;
	(_foes select { [[_x select [1, 2], AI_eye select (_x select 3)] call AI_at, _middle] call AI_free }) apply { _x select 0 }
};
// The corners the first build would have been offered for a run that ended here, against the enemy at that place.
AI_spots = {
	params ["_place", "_enemy", "_unit"];
	if (_place isEqualTo [] || { _enemy isEqualTo [] }) exitWith { [] };
	private _found = [];
	{
		private _from = [_place] call AI_at;
		_from = _from vectorAdd _x;
		_from set [2, getTerrainHeightASL _from];
		{
			if ("anchor" in _x) then {
				private _spot = (_x get "anchor") vectorDiff AI_origin;
				if (_found findIf { ((_x select 0) distance2D _spot) < 0.1 } < 0) then {
					_found pushBack [[(_spot select 0) call AI_round, (_spot select 1) call AI_round], _x get "side", _x get "why"];
				};
			};
		} forEach ([_unit, _from, [_enemy, AI_aim select (_enemy param [2, 1])] call AI_at, 0.4] call bcombat_fnc_corner_find);
	} forEach [[0, 0, 0], [1, 0, 0], [-1, 0, 0], [0, 1, 0], [0, -1, 0]];
	_found
};
private _unit = [west, [100, 100, 0], "B_Soldier_F"] call BCT_spawnUnit;
(parseSimpleArray loadFile "tests\aimed_data.txt") params ["_scenes", "_runs"];
{
	_x params ["_scene", "_objects"];
	private _built = _objects apply {
		_x params ["_class", "_px", "_py", "_dir"];
		private _at = AI_origin vectorAdd [_px, _py, 0];
		private _o = createVehicle [_class, _at, [], 0, "CAN_COLLIDE"];
		_o setDir _dir;
		_o setPosATL _at;
		_o
	};
	sleep 2;
	private _mine = _runs select { (_x select 1) == _scene };
	{
		_x params ["_number", "", "_hold", "_later", "_asked", "_believed", "_enemyHold", "_enemyLater", "", "", "", "_foes", "_foesLater", "_hits"];
		isNil {
			private _spots = [_hold, _asked, _unit] call AI_spots;
			{ diag_log text format ["[AIM] %1", str _x]; } forEach [
				["lines", _number, [_asked, _enemyHold, _believed] apply { [_hold, _x] call AI_lines }, [_asked, _enemyLater] apply { [_later, _x] call AI_lines }],
				["spots", _number, _spots, [_hold, _believed, _unit] call AI_spots, _spots apply { count ([_x select 0, _foes] call AI_viewers) }],
				["viewers", _number, [_hold, _foes] call AI_viewers, [_later, _foesLater] call AI_viewers],
				["hits", _number, _hits apply {
					_x params ["_he", "_shooter", "_other"];
					private _heights = AI_bodies select (_he select 2);
					[_shooter, _other] apply {
						if (_x isEqualTo []) then { -1 } else {
							private _eye = [_x, AI_eye select (_x select 2)] call AI_at;
							{ [_eye, [_he, _x] call AI_at] call AI_free } count _heights
						}
					}
				}]
			];
		};
		if (_forEachIndex mod 5 == 4) then { sleep 0.03; };
	} forEach _mine;
	diag_log text format ["[AIMED] %1: %2 runs, %3 of %4 objects", _scene, count _mine, { !isNull _x } count _built, count _objects];
	{ deleteVehicle _x; } forEach _built;
	sleep 1;
} forEach _scenes;
[[_unit]] call BCT_cleanup;
[true, "x"] call BCT_assertTrue;
