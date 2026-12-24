// What a soldier on real ground would be offered. He is set down at a spot, asked, and set down at the next: nothing is ordered,
// nobody fights. Spots lie on a spiral within 75 m of the middle of the place, in the open air and clear of things. At each the
// enemy is believed to be in up to four directions, 40 to 150 m off, always where he could have fired at the spot from: a man on his
// feet there and a kneeling man here see each other. The shipped search for cover under fire is asked with the radii of its
// settings, from rest and without an order.
//   P place name | spots asked, places of the spiral that were no spot, directions without such a place
//   A spot bearing range | covers usable within 25 m, metres to the nearest | the cover he would choose: metres, kind, class, height,
//     stance he can fire from there ("-" none), object, under a roof (0 or 1), metres nearer to the enemy
//     | may he run there directly ("ok" or the reason), the same for a first leg | corners there: how many, metres to the nearest,
//       open side, kind, else what the nearest edge lacked | milliseconds of the search
//   N spot bearing range | from the cover chosen: covers within 25 m that are 5 m or more away, metres to the nearest | of those 5 m or
//     more nearer to the enemy: how many, metres to the nearest, may he run to it directly, height, can he fire from it, under a roof
//   X spot bearing range | nothing usable
// "Usable" is hard cover the search returns for that threat: one for each object, building or fold of the ground it looked at.
call compile preprocessFileLineNumbers "sc_tool.sqf";
call compile preprocessFileLineNumbers "sc_corner.sqf";
if (isNil "RG_spots") then { RG_spots = 60; };
if (isNil "RG_spread") then { RG_spread = 75; };
private _places = [
	["village core (Sofia)", [25681, 21365]],
	["village edge (Kalochori)", [21352, 16362]],
	["town (Kavala)", [3650, 13100]],
	["walled fields", [14000, 17500]],
	["forest", [24000, 22500]],
	["rocky slope", [8500, 25000]]
];
(_places select RG_place) params ["_name", "_mid"];
private _u = [west, [_mid select 0, _mid select 1, 0]] call BCT_spawnUnit;
[[_u] call BCT_waitUnitInit, "the soldier did not initialize"] call BCT_assertTrue;
(group _u) setBehaviour "COMBAT";
_u allowDamage false;
sleep 3;
RG_clear = {
	params ["_asl"];
	private _p = _asl vectorAdd [0, 0, 0.8];
	(lineIntersectsSurfaces [_asl vectorAdd [0, 0, 0.3], _asl vectorAdd [0, 0, 25], _u, objNull, true, 1, "GEOM", "VIEW"]) isEqualTo []
		&& { ([0, 45, 90, 135, 180, 225, 270, 315] findIf { (lineIntersectsSurfaces [_p, _p vectorAdd [0.7 * sin _x, 0.7 * cos _x, 0], _u, objNull, true, 1, "GEOM", "FIRE"]) isNotEqualTo [] }) < 0 }
};
RG_roof = { params ["_asl"]; parseNumber ((lineIntersectsSurfaces [_asl vectorAdd [0, 0, 0.5], _asl vectorAdd [0, 0, 25], _u, objNull, true, 1, "GEOM", "FIRE"]) isNotEqualTo []) };
// The hard covers from where he stands, each [score, result] as the search returns them, and the chosen one after the full comparison.
RG_ask = {
	params ["_threat"];
	private _base = getPosASL _u;
	private _anchor = [true, _threat, 1];
	private _reach = (bcombat_cover_radius select 0) max (bcombat_cover_radius select 1);
	private _t = diag_tickTime;
	private _pool = [_u, objNull, bcombat_cover_radius select 0, bcombat_cover_radius select 1, [], [_anchor, _reach, [[], 0, []]], [_base, _anchor]] call bcombat_fnc_cover_collect;
	private _options = [];
	private _best = [];
	if (_pool isNotEqualTo []) then {
		[_u, objNull, "fight", _pool, _options, [_u] call bcombat_fnc_cover_peek_stances] call bcombat_fnc_cover_evaluate;
		_best = [_options] call bcombat_fnc_utility_best;
	};
	_t = (diag_tickTime - _t) * 1000;
	[(_options apply { _x select 2 }) select { ((_x select 3) get "class") == "hard" }, if (_best isEqualTo []) then { [] } else { _best select 2 }, _t]
};
RG_nearer = { params ["_pos", "_from", "_threat"]; (_from distance2D _threat) - (_pos distance2D _threat) };
// Standing at rest with his rifle up. Without the switch he is often still caught in the fall from the last place.
RG_put = { params ["_asl", "_threat"]; _u switchMove "AmovPercMstpSrasWrflDnon"; _u setDir (_asl getDir _threat); _u setPosASL _asl; _u setVelocity [0, 0, 0]; };
private _spots = 0;
private _none = 0;
private _shut = 0;
for "_i" from 0 to (RG_spots * 6) do {
	if (_spots >= RG_spots) exitWith {};
	private _r = RG_spread * sqrt ((_i + 0.5) / (RG_spots * 2));
	if (_r > RG_spread) exitWith {};
	private _a = _i * 137.508;
	private _spot = [(_mid select 0) + _r * sin _a, (_mid select 1) + _r * cos _a, 0];
	_spot set [2, getTerrainHeightASL _spot];
	if (surfaceIsWater _spot || { !([_spot] call RG_clear) }) then { _none = _none + 1; continue };
	private _n = _spots;
	_spots = _spots + 1;
	{
		private _quarter = _x;
		private _threat = [];
		private _range = 0;
		private _bearing = 0;
		{
			_range = _x;
			{
				_bearing = _quarter + _x;
				private _p = [(_spot select 0) + _range * sin _bearing, (_spot select 1) + _range * cos _bearing, 0];
				_p set [2, (getTerrainHeightASL _p) + 1.5];
				if (!surfaceIsWater _p && { (lineIntersectsSurfaces [_spot vectorAdd [0, 0, 1.05], _p, _u, objNull, true, 1, "VIEW", "FIRE"]) isEqualTo [] }) exitWith { _threat = _p };
			} forEach [0, 15, -15, 30, -30];
			if (_threat isNotEqualTo []) exitWith {};
		} forEach ([[60, 90, 120, 150, 40], [90, 120, 150, 60, 40], [120, 150, 90, 60, 40], [150, 120, 90, 60, 40]] select ((_n + _forEachIndex) mod 4));
		if (_threat isEqualTo []) then { _shut = _shut + 1; continue };
		private _key = format ["%1 %2 %3", _n, round _bearing, _range];
		// One frame a question, so that nothing moves between the answers.
		isNil {
			[_spot, _threat] call RG_put;
			([_threat] call RG_ask) params ["_covers", "_best", "_ms"];
			if (_best isEqualTo []) exitWith { ("X " + _key) call RG_log };
			private _near = (_covers apply { _spot distance2D (_x select 0) }) select { _x <= 25 };
			_best params ["_at", "_object", "_kind", "_meta"];
			private _asl = AGLToASL _at;
			private _hop = [_u, _at] call bcombat_fnc_hop_probe;
			private _why = _hop get "why";
			private _first = if (_why == "") then { "ok" } else { ([_u, _at] call bcombat_fnc_hop_launch_probe) get "why" };
			private _edges = [_u, _asl, _threat, "kneel"] call SCC_find;
			private _corners = _edges select { (_x get "why") == "" };
			private _corner = if (_corners isEqualTo []) then { ["-", "-", if (_edges isEqualTo []) then { "none" } else { (_edges select 0 get "why") splitString " " joinString "_" }] } else {
				private _c = _corners select 0;
				[(_c get "reach") toFixed 1, ["left", "right"] select ((_c get "side") > 0), _c get "kind"]
			};
			(format ["A %1|%2|%3|%4|%5|%6|%7|%8|%9", _key, format ["%1 %2", count _near, if (_near isEqualTo []) then { "-" } else { (selectMin _near) toFixed 1 }],
				format ["%1 %2 %3 %4 %5 %6 %7 %8", (_spot distance2D _at) toFixed 1, ["outdoor", "building"] select (_kind == 1), _meta get "class", _meta get "height",
					["-", _meta getOrDefault ["engage", ""]] select ((_meta getOrDefault ["engage", ""]) != ""), if (isNull _object) then { "ground" } else { ((getModelInfo _object) select 0) splitString " " joinString "_" },
					[_asl] call RG_roof, ([_at, _spot, _threat] call RG_nearer) toFixed 1],
				["ok", _why] select (_why != ""), ["ok", _first] select (_first != "" && { _first != "ok" }), count _corners, _corner joinString " ", (_ms toFixed 1), count _covers]) call RG_log;
			// The next cover, from this one.
			[_asl, _threat] call RG_put;
			([_threat] call RG_ask) params ["_next"];
			_next = _next select { private _d = _at distance2D (_x select 0); _d >= 5 && { _d <= 25 } };
			private _ahead = _next select { ([_x select 0, _at, _threat] call RG_nearer) >= 5 };
			private _sort = { params ["_list"]; private _l = []; { _l pushBack [_at distance2D (_x select 0), _forEachIndex] } forEach _list; _l sort true; _l };
			private _any = [_next] call _sort;
			private _fore = [_ahead] call _sort;
			private _to = if (_fore isEqualTo []) then { ["-", "-", "-", "-", "-"] } else {
				private _c = _ahead select (_fore select 0 select 1);
				private _w = ([_u, _c select 0] call bcombat_fnc_hop_probe) get "why";
				private _stance = [_u, AGLToASL (_c select 0), _threat, objNull, [_u] call bcombat_fnc_cover_peek_stances, -1] call bcombat_fnc_cover_spot_engage_stance;
				[(_fore select 0 select 0) toFixed 1, (["ok", _w] select (_w != "")) splitString " " joinString "_", (_c select 3) get "height", ["-", _stance] select (_stance != ""), [AGLToASL (_c select 0)] call RG_roof]
			};
			(format ["N %1|%2 %3|%4 %5", _key, count _any, if (_any isEqualTo []) then { "-" } else { (_any select 0 select 0) toFixed 1 }, count _fore, _to joinString " "]) call RG_log;
		};
		sleep 0.01;
	} forEach [0, 90, 180, 270];
};
(format ["P %1|%2|%3 %4 %5", RG_place, _name, _spots, _none, _shut]) call RG_log;
[_spots >= 20, format ["only %1 spots", _spots]] call BCT_assertTrue;
true
