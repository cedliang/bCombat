// What a threat point can see of a man at a spot, beside it and near it. Rays only. It reads nothing of the mod and
// changes nothing: no command, no reveal, no variable but HP_*. Loaded by the lanes (lanes.sqf) and by the dry run in
// fights (holds_probe.sqf). read_places.py turns the lines into kinds of place.
//
// Heights above the floor: lying body, kneeling hips, kneeling muzzle, kneeling eye, standing chest, standing eye
// (eye and muzzle heights as measured for the mod's bcombat_stance_heights).
HP_heights = [0.3, 0.6, 0.9, 1.05, 1.3, 1.55];
HP_steps = 10;
HP_step = 0.25;
HP_objects = createHashMap;

HP_r = { (round (_this * 100)) / 100 };
HP_log = { diag_log text ("[HP] " + _this); };

// The first surface that stops a round (or, with "VIEW", a look) on the way from one point to another, men left out:
// [place ASL, normal, object] or []. The ground counts and has no object.
HP_hit = {
	params ["_from", "_to", "_a", "_b", ["_lod", "FIRE"]];
	private _out = [];
	{
		_x params ["_pos", "_normal", "_obj", "_parent"];
		private _o = [_obj, _parent] select (!isNull _parent);
		if !(_o isKindOf "CAManBase") exitWith { _out = [_pos, _normal, _o]; };
	} forEach (lineIntersectsSurfaces [_from, _to, _a, _b, true, 4, _lod, "NONE"]);
	if (_out isEqualTo [] && { terrainIntersectASL [_from, _to] }) then { _out = [terrainIntersectAtASL [_from, _to], [0, 0, 1], objNull]; };
	_out
};

// What the threat point has of a point: 0 sees it and can hit it, 1 cannot see it but nothing stops a round (leaves,
// smoke), 2 cannot see it and a round is stopped, 3 sees it through something that stops a round.
HP_code = {
	params ["_threat", "_point", "_a", "_b"];
	private _seen = ([_a, "VIEW", _b] checkVisibility [_threat, _point]) > 0.5;
	private _hard = ([_threat, _point, _a, _b] call HP_hit) isNotEqualTo [];
	[[1, 0] select _seen, [2, 3] select _seen] select _hard
};

// An object's number in this log. The first use writes its line: number, class, model, size of its box, heading,
// whether it is a house, whether it can be entered, the map's own kinds for it, and its place.
HP_object = {
	if (isNull _this) exitWith { -1 };
	private _key = str _this;
	private _id = HP_objects getOrDefault [_key, -1];
	if (_id < 0) then {
		_id = count HP_objects;
		HP_objects set [_key, _id];
		private _o = _this;
		private _bb = boundingBoxReal _o;
		private _size = ((_bb select 1) vectorDiff (_bb select 0)) apply { _x call HP_r };
		private _kinds = ["HOUSE", "BUILDING", "WALL", "FENCE", "ROCK", "ROCKS", "TREE", "SMALL TREE", "BUSH", "HIDE", "RUIN", "CHAPEL", "CHURCH", "FUELSTATION", "BUNKER", "FORTRESS", "VIEW-TOWER", "LIGHTHOUSE", "QUAY", "TRANSMITTER", "STACK", "POWER LINES", "RAILWAY", "TOURISM", "WATERTOWER", "FOUNTAIN", "CROSS", "SHIPWRECK", "POWERSOLAR", "POWERWAVE", "POWERWIND", "HOSPITAL", "BUSSTOP"]
			select { _o in (nearestTerrainObjects [_o, [_x], 2, false, true]) };
		(format ["O %1|%2|%3|%4|%5|%6|%7|%8|%9", _id, typeOf _o, (getModelInfo _o) select 0, _size joinString "/", round getDir _o,
			[0, 1] select (_o isKindOf "House"), [0, 1] select ((_o buildingPos 0) isNotEqualTo [0, 0, 0]), _kinds joinString "+",
			((getPosASL _o) apply { round _x }) joinString "/"]) call HP_log;
	};
	_id
};

// The floor under a point near a known height.
HP_floor = {
	params ["_x", "_y", "_z", "_unit"];
	private _hit = [[_x, _y, _z + 0.8], [_x, _y, _z - 1], _unit, objNull, "GEOM"] call HP_hit;
	if (_hit isEqualTo []) then { getTerrainHeightASL [_x, _y] } else { (_hit select 0) select 2 }
};

// Whether a man fits at a spot he reaches by a straight step from the spot before: 0 free, 1 free and another man
// stands within half a metre, 2 something is in the way.
HP_room = {
	params ["_c", "_prev", "_unit", "_right", "_fwd"];
	private _blocked = false;
	{
		private _h = [0, 0, _x];
		if (([_prev vectorAdd _h, _c vectorAdd _h, _unit, objNull, "GEOM"] call HP_hit) isNotEqualTo []) exitWith { _blocked = true; };
		{
			if (([(_c vectorAdd (_x vectorMultiply 0.3)) vectorAdd _h, (_c vectorAdd (_x vectorMultiply -0.3)) vectorAdd _h, _unit, objNull, "GEOM"] call HP_hit) isNotEqualTo []) exitWith { _blocked = true; };
		} forEach [_right, _fwd];
		if (_blocked) exitWith {};
	} forEach [0.5, 1.2];
	if (_blocked) exitWith { 2 };
	[0, 1] select ((((ASLToAGL _c) nearEntities ["CAManBase", 0.5]) - [_unit]) isNotEqualTo [])
};

// The first surface toward the threat from a point: [metres to it, heading its face points to, how steeply the face
// leans (0 for a wall, 90 for flat ground), object] or [-1].
HP_face = {
	params ["_from", "_threat", "_unit", "_enemy", ["_lod", "FIRE"], ["_reach", 60]];
	private _to = _from vectorAdd ((vectorNormalized (_threat vectorDiff _from)) vectorMultiply ((_from distance _threat) min _reach));
	private _h = [_from, _to, _unit, _enemy, _lod] call HP_hit;
	if (_h isEqualTo []) exitWith { [-1] };
	_h params ["_pos", "_n", "_o"];
	[(_from distance _pos) call HP_r, round (((_n select 0) atan2 (_n select 1)) + 360) mod 360, round asin (((_n select 2) max -1) min 1), _o call HP_object]
};

// One measurement of a spot toward one threat point. _p is where his feet are (ASL), _t the threat point (ASL).
// Returns a string:
//   range | heading to the threat | profile | top | faces | ends | walls
// profile: 21 cells for 2.5 m to his left, his own spot and 2.5 m to his right, 0.25 m apart, across the line to the
//   threat. A cell is "." (free ground) or "m" (free, a man stands there) and six digits of HP_code for the six heights,
//   or "b" (something is in the way of the step there), "d" (the ground steps more than 0.35 m) or "x" (beyond one of
//   those, not looked at).
// top: HP_code at his own spot for 0.2 to 2.0 m in steps of 0.1 m.
// faces: the first hard surface toward the threat from 0.3, 0.6 and 1.05 m at his own spot, then the first surface
//   that stops a look from 1.05 m, then from the threat toward his spot at 0.6 m (the far side of what hides him;
//   its distance is from his spot).
// ends: for his left and his right, "-" or: cells to the first one that sees the threat from a kneeling or standing
//   eye ; the near face in front of the cell before it at 0.9 m ; then, from one cell further out and 0.15, 0.4, 0.8,
//   1.5 and 3 m beyond that face, what a ray across the line of sight toward the hidden side meets within 2 m: the
//   second face. Faces are distance/heading/lean/object, "-" for none.
// walls: for every cell of the profile, metres to the first thing that stops a round on the way toward the threat
//   from 0.9 m there, and its object; "-" for nothing within 12 m, "x" for a cell not looked at. It shows where
//   what is in front of him ends, whether or not the threat's place is in view from there.
HP_measure = {
	params ["_p", "_t", "_unit", "_enemy"];
	private _d = [(_t select 0) - (_p select 0), (_t select 1) - (_p select 1), 0];
	private _range = vectorMagnitude _d;
	if (_range < 1) exitWith { "near" };
	private _fwd = _d vectorMultiply (1 / _range);
	private _right = [_fwd select 1, -(_fwd select 0), 0];
	private _codes = { params ["_c"]; HP_heights apply { [_t, _c vectorAdd [0, 0, _x], _unit, _enemy] call HP_code } };
	private _cells = [];
	_cells resize (2 * HP_steps + 1);
	private _spots = +_cells;
	_cells set [HP_steps, [0, [_p] call _codes]];
	_spots set [HP_steps, _p];
	{
		private _side = _x;
		private _prev = _p;
		private _open = true;
		for "_i" from 1 to HP_steps do {
			private _cell = [4, []];
			if (_open) then {
				private _c = _p vectorAdd (_right vectorMultiply (_side * _i * HP_step));
				_c set [2, [_c select 0, _c select 1, _prev select 2, _unit] call HP_floor];
				private _room = if (abs ((_c select 2) - (_prev select 2)) > 0.35) then { 3 } else { [_c, _prev, _unit, _right, _fwd] call HP_room };
				if (_room < 2) then {
					_cell = [_room, [_c] call _codes];
					_spots set [HP_steps + _side * _i, _c];
					_prev = _c;
				} else {
					_cell = [_room, []];
					_open = false;
				};
			};
			_cells set [HP_steps + _side * _i, _cell];
		};
	} forEach [-1, 1];
	private _profile = (_cells apply { ([".", "m", "b", "d", "x"] select (_x select 0)) + ((_x select 1) joinString "") }) joinString ",";
	private _top = [];
	for "_h" from 2 to 20 do { _top pushBack ([_t, _p vectorAdd [0, 0, _h / 10], _unit, _enemy] call HP_code); };
	private _str = { if (_this isEqualTo [-1]) then { "-" } else { _this joinString "/" } };
	private _faces = ([0.3, 0.6, 1.05] apply { ([_p vectorAdd [0, 0, _x], _t, _unit, _enemy] call HP_face) call _str });
	_faces pushBack (([_p vectorAdd [0, 0, 1.05], _t, _unit, _enemy, "VIEW"] call HP_face) call _str);
	private _body = _p vectorAdd [0, 0, 0.6];
	private _far = [_t, _body, _unit, _enemy] call HP_hit;
	_faces pushBack (if (_far isEqualTo []) then { "-" } else { format ["%1/%2", ((_far select 0) distance _body) call HP_r, (_far select 2) call HP_object] });
	private _ends = [-1, 1] apply {
		private _side = _x;
		private _at = -1;
		for "_i" from 1 to HP_steps do {
			private _cell = _cells select (HP_steps + _side * _i);
			if ((_cell select 0) >= 2) exitWith {};
			if (((_cell select 1) select 3) in [0, 3] || { ((_cell select 1) select 5) in [0, 3] }) exitWith { _at = _i; };
		};
		if (_at < 0) then { "-" } else {
			private _before = (_spots select (HP_steps + _side * (_at - 1))) vectorAdd [0, 0, 0.9];
			private _near = [_before, _t, _unit, _enemy] call HP_face;
			private _out = [str _at, _near call _str];
			if ((_near select 0) >= 0) then {
				private _beyond = ((_spots select (HP_steps + _side * _at)) vectorAdd (_right vectorMultiply (_side * HP_step))) vectorAdd [0, 0, 0.9];
				{
					private _from = _beyond vectorAdd (_fwd vectorMultiply ((_near select 0) + _x));
					private _h = [_from, _from vectorAdd (_right vectorMultiply (-2 * _side)), _unit, _enemy] call HP_hit;
					_out pushBack (if (_h isEqualTo []) then { "-" } else {
						private _n = _h select 1;
						format ["%1/%2/%3/%4", (_from distance (_h select 0)) call HP_r, round (((_n select 0) atan2 (_n select 1)) + 360) mod 360,
							round asin (((_n select 2) max -1) min 1), (_h select 2) call HP_object]
					});
				} forEach [0.15, 0.4, 0.8, 1.5, 3];
			};
			_out joinString ";"
		}
	};
	private _walls = [];
	{
		private _c = _spots select _forEachIndex;
		_walls pushBack (if (isNil "_c") then { "x" } else {
			private _f = [_c vectorAdd [0, 0, 0.9], _t, _unit, _enemy, "FIRE", 12] call HP_face;
			if (_f isEqualTo [-1]) then { "-" } else { format ["%1/%2", (round ((_f select 0) * 10)) / 10, _f select 3] }
		});
	} forEach _cells;
	[_range call HP_r, round ((((_fwd select 0) atan2 (_fwd select 1)) + 360) mod 360), _profile, _top joinString "", _faces joinString ";", _ends joinString "!", _walls joinString ","] joinString "|"
};

// Ground near him from which he would see the threat point. 36 spots: 3, 6 and 9 m away in twelve directions, the
// first toward the threat and then clockwise. For each: "b" something is in the straight way there, "r" no room for a
// man, "d" the ground is more than 1.5 m higher or lower, or four digits: HP_code at 0.6 m (his body kneeling), at
// 1.05 m and at 1.55 m (his eye kneeling and standing), and how many of the two points a third and two thirds of the
// way, at 1.3 m, the threat point sees. The way is a straight line, so a place behind a corner counts as blocked.
HP_ring = {
	params ["_p", "_t", "_unit", "_enemy"];
	private _d = [(_t select 0) - (_p select 0), (_t select 1) - (_p select 1), 0];
	if (vectorMagnitude _d < 1) exitWith { "near" };
	private _az0 = (_d select 0) atan2 (_d select 1);
	private _out = [];
	{
		private _r = _x;
		for "_k" from 0 to 11 do {
			private _az = _az0 + 30 * _k;
			private _dir = [sin _az, cos _az, 0];
			private _c = _p vectorAdd (_dir vectorMultiply _r);
			_c set [2, getTerrainHeightASL _c];
			_out pushBack (call {
				if (abs ((_c select 2) - (_p select 2)) > 1.5) exitWith { "d" };
				if ([0.5, 1.2] findIf { ([_p vectorAdd [0, 0, _x], _c vectorAdd [0, 0, _x], _unit, objNull, "GEOM"] call HP_hit) isNotEqualTo [] } >= 0) exitWith { "b" };
				if (([_c, _c, _unit, _dir, [_dir select 1, -(_dir select 0), 0]] call HP_room) == 2) exitWith { "r" };
				private _see = [0.6, 1.05, 1.55] apply { [_t, _c vectorAdd [0, 0, _x], _unit, _enemy] call HP_code };
				private _shown = { ([_unit, "VIEW", _enemy] checkVisibility [_t, (_p vectorAdd ((_c vectorDiff _p) vectorMultiply _x)) vectorAdd [0, 0, 1.3]]) > 0.5 } count [1 / 3, 2 / 3];
				(_see joinString "") + str _shown
			});
		};
	} forEach [3, 6, 9];
	_out joinString ","
};
