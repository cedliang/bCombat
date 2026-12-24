// May a moving soldier be taken over by a hop, how, and over which ground? Only checks: nothing here gives an order. The
// lane probe (prototype.sqf) acts on the answer, the fights (reach.sqf) only count it.

// The bearing of his motion, or of his body while he stands.
MS_course = {
	params ["_u"];
	private _v = velocity _u;
	if (vectorMagnitude _v < 0.5) exitWith { getDir _u };
	((_v select 0) atan2 (_v select 1) + 360) mod 360
};
MS_angle = { params ["_a", "_b"]; ((_a - _b + 540) mod 360) - 180 };
MS_turn = missionNamespace getVariable ["bcombat_hop_turn_rate", 170];

// "stride" when his legs are in a forward stride with the rifle, "feet" in any other rifle animation on his feet (a stop
// that has begun, a sidestep, a change of posture), "" on the ground, getting up or with another weapon.
MS_strides = ["amovpercmevas", "amovpercmruns", "amovpercmtacs", "amovpercmwlks", "amovpknlmevas", "amovpknlmruns", "amovpknlmtacs", "amovpknlmwlks"];
MS_legs = {
	params ["_unit"];
	private _a = toLowerANSI (animationState _unit);
	if (_a find "ppne" >= 0 || { _a find "wrfl" < 0 }) exitWith { "" };
	if ((_a select [0, 13]) in MS_strides && { _a select [count _a - 2] == "df" || { _a find "df_" >= 0 && { _a find "_amov" < 0 } } }) exitWith { "stride" };
	if (_a find "amovp" == 0) then { "feet" } else { "" }
};

// His pace _t seconds after a new stride was asked for, measured in the lanes to within 0.1 m/s: the old pace for 0.3 s, a
// third of it with two thirds of the next for 0.2 s, then the next. From a sprint, a tactical pace or a walk the crouched
// run is reached through the upright one. A stop leaves a twelfth of the pace in the middle stage. It takes hold 0.27 to
// 0.37 s after it was asked for, so its last full step is counted up to 0.38 s. A man with his rifle lowered raises it
// first, at nearly the old pace, and stands 0.4 s later, now and then only 0.2 s.
MS_paceAt = {
	params ["_paces", "_t"];
	private _i = floor ((_t - ([0.3, 0.38] select (_paces select -1 == 0))) / 0.2);
	if (_i < 0) exitWith { _paces select 0 };
	private _k = floor (_i / 2) min (count _paces - 2);
	if (_i > 2 * _k) exitWith { _paces select (_k + 1) };
	private _next = _paces select (_k + 1);
	if (_next == 0) then { 0.08 * (_paces select _k) } else { ((_paces select _k) + 2 * _next) / 3 }
};
MS_paces = {
	params ["_unit", "_upright"];
	private _v = vectorMagnitude velocity _unit;
	private _up = (toLowerANSI animationState _unit) find "amovperc" == 0;
	if (_upright) exitWith { [[_v, 2.93, 3.93], [_v, 3.93]] select _up };
	if (_up && { _v < 3.5 || { _v > 4.4 } }) exitWith { [_v, 3.93, 2.93] };
	[_v, 2.93]
};

// The way he takes towards _toASL while he turns by all he can: [points, metres of the straight rest], or [] when he does
// not come round. The engine moves him in steps of 0.2 s, each along the way his body faces when it comes. The shipped
// steering turns him on every frame up to the first step, by 17 degrees after it and by 34 after each later one. _wait is
// the time to that first step, which nothing shows: 0 to 0.2 s. _offset is that of the stride he will run in, for the
// diagonal first leg of a corner hop. _side 1 or -1 has him go round by the right or the left,
// 0 by the shorter way. With a pace of 0 at the end he stops, turns on the spot and leaves in a straight line. _early is
// how much sooner than usual the new pace takes hold.
MS_way = {
	params ["_unit", "_toASL", "_paces", "_side", "_wait", ["_offset", 0], ["_early", 0]];
	(getPosASL _unit) params ["_x", "_y"];
	private _dir = getDir _unit;
	private _points = [getPosASL _unit];
	private _stops = _paces select -1 == 0;
	private _turn = MS_turn * _wait;
	private _round = false;
	for "_i" from 0 to 12 do {
		private _pace = [_paces, _wait + _early + 0.2 * _i] call MS_paceAt;
		private _diff = [([_x, _y, 0] getDir _toASL) - _offset, _dir] call MS_angle;
		if (_side != 0 && { abs _diff > 100 }) then { _diff = 180 * _side; };
		if ([_i > 0 && { abs _diff <= 6 }, _pace == 0] select _stops) exitWith { _round = true; };
		_dir = _dir + ((_diff min _turn) max -_turn);
		_x = _x + sin _dir * _pace * 0.2;
		_y = _y + cos _dir * _pace * 0.2;
		_points pushBack [_x, _y, getTerrainHeightASL [_x, _y]];
		_turn = MS_turn * ([0.2, 0.1] select (_i == 0));
	};
	if (!_round) exitWith { [] };
	private _rest = [_x, _y, 0] distance2D _toASL;
	_points pushBack _toASL;
	[_points, _rest]
};

// How a moving man may be taken over to _toASL: [mode, why not, its ways, side, why not the stop, why not the stride].
//   "carry"  his stride goes on and he turns in it
//   "turn"   he is stopped, turning from the first step on, and runs from there
//   ""       neither: leave him to Arma
// Each is checked for four moments of the first step, every leg by the shipped check of a hop's leg. The ground of
// the stop must be clear for both, because Arma can stop him itself in the moment he is taken over. For a spot well behind
// him the other way round is tried too. _modes says which may be used.
MS_takeover = {
	params ["_unit", "_toASL", "_upright", ["_modes", ["carry", "turn"]], ["_offset", 0]];
	private _legs = [_unit] call MS_legs;
	if (_legs == "") exitWith { ["", "not on his feet", [], 0, "not on his feet", "not on his feet"] };
	private _heights = [[0.3, 0.8, 1.3], [0.3, 0.8, 1.3, 1.7]] select (_upright || { stance _unit == "STAND" });
	private _from = getPosASL _unit;
	private _off = [_unit getDir _toASL, getDir _unit] call MS_angle;
	private _boxes = [_unit, ASLToAGL _from, (_from distance2D _toASL) + 9] call bcombat_fnc_hop_boxes_collect;
	private _check = {
		params ["_paces", "_side", "_room", "_waits"];
		private _bad = "";
		private _ways = [];
		{
			_x params ["_wait", ["_early", 0]];
			private _way = [_unit, _toASL, _paces, _side, _wait, _offset, _early] call MS_way;
			if (_way isEqualTo [] || { _way select 1 < _room }) exitWith { _bad = "too near"; };
			private _points = _way select 0;
			for "_i" from 1 to (count _points - 1) do {
				private _a = _points select (_i - 1);
				private _b = _points select _i;
				if (_a distance2D _b < 0.35) then { continue };
				_bad = [_unit, _b, _heights, _a, _i == count _points - 1, _boxes, true] call bcombat_fnc_hop_path_clear;
				if (_bad != "") exitWith {};
			};
			if (_bad != "") exitWith {};
			_ways pushBack _points;
		} forEach _waits;
		[_bad, _ways]
	};
	private _v = vectorMagnitude velocity _unit;
	private _low = (toLowerANSI animationState _unit) find "slowwrfl" >= 0;
	private _waits = [[0.01], [0.09], [0.17], [0.2]];
	if (_low) then { _waits append (_waits apply { [_x select 0, 0.2] }); };
	([[[_v, 0], [_v, 0.94 * _v, 0]] select _low, 0, 0.6, _waits] call _check) params ["_whyStop", "_stops"];
	private _whyStride = ["not asked", "not in a stride"] select (_legs != "stride");
	private _ways = [];
	private _side = 0;
	if (_whyStop in ["", "too near"] && { "carry" in _modes } && { _legs == "stride" }) then {
		private _paces = [_unit, _upright] call MS_paces;
		{
			_side = _x;
			([_paces, _side, [0.7, 0.9] select _upright, [[0.01], [0.07], [0.13], [0.2]]] call _check) params ["_bad", "_arcs"];
			_whyStride = _bad;
			_ways = _arcs + _stops;
			if (_bad == "") exitWith {};
		} forEach ([[0], [0, [1, -1] select (_off > 0)]] select (abs _off > 135));
	};
	if (_whyStride == "") exitWith { ["carry", "", _ways, _side, _whyStop, ""] };
	if (_whyStop == "" && { "turn" in _modes }) exitWith { ["turn", "", _stops, 0, "", _whyStride] };
	["", [_whyStride, _whyStop] select (_whyStop != ""), [], 0, _whyStop, _whyStride]
};
