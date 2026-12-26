// Separate non-combat mission. A plan need only give the beginning of a long route.
// Retain the first nonempty answer once, even if the engine sends a duplicate.
{
	_x params ["_town", "_points"];
	private _origin = _points select 0;
	if (_town == "Kavala") then {
		for "_east" from 3400 to 3750 step 50 do {
			for "_north" from 12700 to 13150 step 50 do {
				private _shift = [_east, _north, 0] vectorDiff _origin;
				private _grid = _points apply { _x vectorAdd _shift };
				if (_grid findIf { surfaceIsWater _x } >= 0) then { continue };
				private _h = _grid apply { getTerrainHeightASL _x };
				diag_log text format ["[TC] %1", ["grid", _east, _north, count nearestTerrainObjects [[_east,_north,0], ["HOUSE","BUILDING"], 120, false, true], (selectMax _h) - (selectMin _h)]];
			};
		};
	};
	private _counts = [["HOUSE","BUILDING"], ["WALL","FENCE"]] apply { count nearestTerrainObjects [_origin, _x, 120, false, true] };
	private _z = _points apply { getTerrainHeightASL _x };
	diag_log text format ["[TC] %1", ["ground", _town, _counts, selectMin _z, selectMax _z, { surfaceIsWater _x } count _points]];
	{
		private _from = _points select _x;
		private _to = _points select (7 + _forEachIndex);
		TC_plan = [];
		isNil {
			TC_agent = calculatePath ["man", "CARELESS", _from, _to];
			TC_agent addEventHandler ["PathCalculated", {
				params ["", "_path"];
				if (count _path >= 2 && { TC_plan isEqualTo [] }) then { TC_plan = +_path; };
			}];
		};
		private _deadline = time + 3;
		waitUntil { TC_plan isNotEqualTo [] || { time >= _deadline } };
		private _last = TC_plan param [count TC_plan - 1 max 0, _from];
		diag_log text format ["[TC] %1", ["route", _town, _x, count TC_plan, _from distance2D _last, _last distance2D _to]];
		deleteVehicle TC_agent;
	} forEach [1,2,3,6];
} forEach TC_grid;

// Verify that the synchronous event receiver can read the caller's local options.
private _check = ["TC_check", {
    diag_log text format ["[TC] %1", ["scope", _options, _best, _s]];
}] call CBA_fnc_addEventHandler;
private _options = ["cover"];
private _best = ["stay"];
private _s = [1];
["TC_check", []] call CBA_fnc_localEvent;
["TC_check", _check] call CBA_fnc_removeEventHandler;
true
