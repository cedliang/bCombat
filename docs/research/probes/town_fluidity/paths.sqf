// Every path the twelve squads get, and whether it runs through something solid by itself.
// One line per path: soldier, time, behaviour he read, whether he led, length, index of the first solid leg or -1, points.
TF_solidLeg = {
	params ["_man", "_a", "_b"];
	private _dir = vectorNormalized (_b vectorDiff _a);
	private _across = _dir vectorCrossProduct [0, 0, 0.3];
	private _all = true;
	{
		private _side = _across vectorMultiply _x;
		{
			private _off = _side vectorAdd [0, 0, _x];
			if (_all && { ([_man, _a vectorAdd _off, _b vectorAdd _off] call TF_between) isEqualTo [] }) then { _all = false };
		} forEach [0.5, 1, 1.6];
	} forEach [-1, 0, 1];
	_all
};
{
	{
		_x addEventHandler ["PathCalculated", {
			params ["_man", "_path"];
			if (isNil "TF_zero" || { count _path < 2 }) exitWith {};
			private _ground = _path apply { [_x select 0, _x select 1, getTerrainHeightASL _x] };
			private _long = 0;
			private _bad = -1;
			for "_i" from 1 to (count _ground - 1) do {
				private _a = _ground select (_i - 1);
				private _b = _ground select _i;
				_long = _long + (_a distance2D _b);
				if (_bad < 0 && { _i < 60 } && { _a distance2D _b > 0.3 } && { [_man, _a, _b] call TF_solidLeg }) then { _bad = _i };
			};
			private _base = ((TF_squads select floor ((_man getVariable "TF_id") / 6)) select 1) select 2;
			diag_log text format ["[TF] path %1", [_man getVariable "TF_id", round (100 * (time - TF_zero)),
				["CARELESS", "SAFE", "AWARE", "COMBAT", "STEALTH"] find (behaviour _man), parseNumber (_man == leader _man), round _long, _bad,
				(_ground select [0, 60]) apply { [round (10 * ((_x select 0) - (_base select 0))), round (10 * ((_x select 1) - (_base select 1)))] }]];
		}];
	} forEach (_x select 3);
} forEach TF_squads;
