// ----------------------------------------
// bCombat Library: cover.sqf
// ----------------------------------------
// Cover position queries and encapsulated group cover blacklist.

bcombat_fnc_building_position = {
	params [
		["_building", objNull, [objNull]],
		["_unit", objNull, [objNull]],
		["_enemy", objNull, [objNull]]
	];

	private _positions = _building buildingPos -1;
	if (_positions isEqualTo []) exitWith { nil };

	private _bestDistSqr = -1;
	private _ret = nil;

	{
		private _distSqr = _enemy distanceSqr _x;
		if (_bestDistSqr == -1 || { _distSqr < _bestDistSqr }) then {
			_bestDistSqr = _distSqr;
			_ret = _x;
		};
	} forEach _positions;

	_ret
};

bcombat_fnc_find_cover_pos = {
	params [
		["_unit", objNull, [objNull]],
		["_enemy", objNull, [objNull]],
		["_dist", [40, 0], [[]]]
	];

	_dist params [["_r1", 40, [0]], ["_r2", 0, [0]]];

	private _grp = group _unit;
	private _p = getPosATL _unit;
	private _blacklist = [_grp] call bcombat_fnc_cover_blacklist_purge;
	private _objects = [];
	private _ret = nil;

	if (_r2 > 0) then {
		// Include map-baked and Eden/Zeus/script-placed "House" buildings sorted nearest-first.
		_objects append (nearestObjects [_p, ["House"], _r2]);
	};

	if (_r1 > 0) then {
		// Fast spatial-index lookup for map-baked terrain cover (excludes buildings, roads, and units).
		_objects append (nearestTerrainObjects [_p, ["TREE", "SMALL TREE", "BUSH", "ROCK", "ROCKS", "WALL", "FENCE", "HIDE"], _r1, true]);
	};

	scopeName "bcombat_fnc_find_cover_pos_loop";

	if (_objects isNotEqualTo []) then {
		{
			if (_x isKindOf "House" && { ((_x buildingPos 0) select 0) != 0 }) then {
				private _r = [_x, _unit, _enemy] call bcombat_fnc_building_position;

				if (!isNil "_r" && { _blacklist find (str _r) == -1 }) then {
					if ((_unit distanceSqr _r) < 25) then {
						breakTo "bcombat_fnc_find_cover_pos_loop";
					};

					_ret = [_r, _x, 1];
					breakTo "bcombat_fnc_find_cover_pos_loop";
				};
			} else {
				private _bbox = boundingBoxReal _x;
				private _dx = ((_bbox select 1) select 0) - ((_bbox select 0) select 0);
				private _dy = ((_bbox select 1) select 1) - ((_bbox select 0) select 1);
				private _dz = ((_bbox select 1) select 2) - ((_bbox select 0) select 2);
				private _min = _dx min _dy;
				private _max = _dx max _dy;

				if (
					((getPosATL _x) select 2) < 0.2
					&& { _dz > 1.5 }
					&& { _dz < 30 }
					&& { _min >= 0.3 }
					&& { _max > 1 }
					&& { _max / _min < 3.5 }
				) then {
					private _r = getPosATL _x;

					if ((_unit distanceSqr _r) < 25) then {
						breakTo "bcombat_fnc_find_cover_pos_loop";
					};

					if (_blacklist find (str _r) == -1) then {
						_ret = [_r, _x, 2];
						breakTo "bcombat_fnc_find_cover_pos_loop";
					};
				};
			};
		} forEach _objects;
	};

	if (!isNil "_ret") exitWith {
		if (bcombat_debug_enable) then {
			private _msg = format ["bcombat_fnc_find_cover_pos() - FOUND: unit = %1, ret = %2, blacklist = %3", _unit, _ret, _blacklist];
			[_msg, 30] call bcombat_fnc_debug;
		};

		_ret
	};

	if (bcombat_debug_enable) then {
		private _msg = format ["bcombat_fnc_find_cover_pos() - FAILED: unit = %1", _unit];
		[_msg, 30] call bcombat_fnc_debug;
	};

	nil
};

// Encapsulated group cover blacklist (lazy-purges expired entries on read/add).
bcombat_fnc_cover_blacklist_purge = {
	private _target = if (_this isEqualType []) then { _this param [0, grpNull] } else { _this };
	private _grp = if (_target isEqualType grpNull) then { _target } else { group _target };

	if (isNull _grp) exitWith { [] };

	private _array = _grp getVariable ["bcombat_cover_blacklist", []];
	if (_array isNotEqualTo []) then {
		private _filtered = [];
		for "_n" from 0 to (count _array) - 2 step 2 do {
			if ((_array select (_n + 1)) >= time) then {
				_filtered pushBack (_array select _n);
				_filtered pushBack (_array select (_n + 1));
			};
		};
		_array = _filtered;
		_grp setVariable ["bcombat_cover_blacklist", _array];
	};

	_array
};

bcombat_fnc_cover_blacklist_add = {
	params ["_unitOrGroup", "_pos", ["_ttl", 15, [0]]];

	private _grp = if (_unitOrGroup isEqualType grpNull) then { _unitOrGroup } else { group _unitOrGroup };
	if (isNull _grp) exitWith { [] };

	private _array = [_grp] call bcombat_fnc_cover_blacklist_purge;
	_array pushBack (str _pos);
	_array pushBack (time + _ttl);
	_grp setVariable ["bcombat_cover_blacklist", _array];

	_array
};

bcombat_fnc_cover_blacklist_has = {
	params ["_unitOrGroup", "_pos"];

	private _grp = if (_unitOrGroup isEqualType grpNull) then { _unitOrGroup } else { group _unitOrGroup };
	if (isNull _grp) exitWith { false };

	private _array = [_grp] call bcombat_fnc_cover_blacklist_purge;
	(str _pos) in _array
};

// Compatibility alias for legacy `_unit call bcombat_fnc_blacklist_purge` callers.
bcombat_fnc_blacklist_purge = {
	_this call bcombat_fnc_cover_blacklist_purge
};
