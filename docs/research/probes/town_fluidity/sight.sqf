// Choose opponent posts from geometry alone: the road point ahead that sees most of the first 30-100 m of the way.
{
	_x params ["_name", "", "_start", "_goal", "", "_way"];
	private _first = _way select { private _i = _way find _x; _i >= 3 && { _i <= 10 } };
	private _seen = { // Both ways at rifle height for a crouched and a standing man.
		params ["_a", "_b"];
		(lineIntersectsSurfaces [AGLToASL (_a vectorAdd [0, 0, 1.5]), AGLToASL (_b vectorAdd [0, 0, 1.2]), objNull, objNull, true, 1, "FIRE", "GEOM"]) isEqualTo []
	};
	private _best = [-1];
	{
		private _p = getPosATL _x;
		_p set [2, 0];
		if (_p distance2D _start < 80 || { _p distance2D _goal > (_start distance2D _goal) - 50 }) then { continue };
		private _n = { private _d = _x distance2D _p; _d >= 50 && { _d <= 150 } && { [_p, _x] call _seen } } count _first;
		// Prefer a middling range when two posts see as much.
		private _score = _n - abs ((_p distance2D (_first select 3)) - 95) / 100;
		if (_score > (_best select 0)) then { _best = [_score, _n, _p] };
	} forEach ((_way select 9) nearRoads 170);
	private _p = _best param [2, []];
	diag_log text format ["[TF] post %1", [_name, _p apply { round (_x * 10) / 10 }, _best param [1, 0], count _first,
		if (_p isEqualTo []) then { -1 } else { round (_p distance2D (_first select 3)) }]];
	sleep 0.05;
} forEach (call compile preprocessFileLineNumbers "routes.sqf");
TF_done = true;
