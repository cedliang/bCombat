// The corner: the lanes it is tried on, what an enemy can see of a soldier, how a corner is recognised by rays, and the
// prototype of the routine. Research code for the lanes and the mission to watch; it needs tool.sqf and nothing of bCombat.

// --- the lanes -------------------------------------------------------------------------------------------------------------
// A lane has its own frame: K, the foot of the edge he fights from, is its origin; x runs along the face he hides behind,
// towards the open side; y runs from him towards that face. With _mirror -1 the open side is on his left.
//   "corner"  the outer corner of a house: a block 5 m by 10 m and 4 m high fills x < 0, y > 0
//   "crate"   the same corner with a container, 3 m long and 2.6 m high, standing where he would come out
//   "jog"     two such blocks in a row, the second set back by 0.3 m: a step in a wall, narrower than a man
//   "wall"    the end of a free-standing wall, 6 m long, 0.26 m thick, 3.4 m high
//   "open"    nothing
// Where the enemy stands, by name, _range metres off: "N" along the far face, "E" on the open side, "W" along the wall.
SCL_build = {
	params ["_kind", "_origin", ["_mirror", 1]];
	private _lane = createHashMapFromArray [["kind", _kind], ["o", +_origin], ["m", _mirror], ["things", []]];
	private _o = +_origin;
	_o set [2, 0];
	private _put = {
		params ["_class", "_lx", "_ly", ["_dir", 0]];
		private _at = [(_o select 0) + _mirror * _lx, (_o select 1) + _ly, 0];
		private _t = createVehicle [_class, _at, [], 0, "CAN_COLLIDE"];
		_t setDir _dir;
		_t setPosATL _at;
		_t enableSimulationGlobal false;
		(_lane get "things") pushBack _t;
		_t
	};
	switch (_kind) do {
		case "corner": { ["Land_VR_Block_05_F", -2.5, 5] call _put; };
		case "crate": { ["Land_VR_Block_05_F", -2.5, 5] call _put; ["Land_Cargo10_grey_F", 1.58, -1.3] call _put; };
		case "jog": { ["Land_VR_Block_05_F", -2.5, 5] call _put; ["Land_VR_Block_05_F", 2.5, 5.3] call _put; };
		case "wall": { ["Land_Wall_IndCnc_4_F", -3, 0.13] call _put; };
	};
	_lane
};
// A place of the lane's frame in the world (ASL, on the ground).
SCL_at = {
	params ["_lane", "_lx", "_ly"];
	private _o = _lane get "o";
	private _p = [(_o select 0) + (_lane get "m") * _lx, (_o select 1) + _ly, 0];
	_p set [2, getTerrainHeightASL _p];
	_p
};
// A place of the world in the lane's frame.
SCL_rel = {
	params ["_lane", "_pos"];
	private _o = _lane get "o";
	[((_pos select 0) - (_o select 0)) * (_lane get "m"), (_pos select 1) - (_o select 1)]
};
SCL_threat = {
	params ["_lane", "_name", "_range"];
	switch (_name) do {
		case "N": { [_lane, [2, 1] select ((_lane get "kind") == "wall"), _range] call SCL_at };
		case "E": { [_lane, _range, -1.3] call SCL_at };
		case "W": { [_lane, -_range, -1] call SCL_at };
		default { [_lane, 0, _range] call SCL_at };
	}
};

// --- what an enemy can hit ---------------------------------------------------------------------------------------------------
// Rays from an eye through a grid a body wide and high round the soldier, 0.15 m by 0.25 m: how many of the 88 strike him
// first, in the detail bullets use. The top two rows are his head when he stands, and counted apart.
SCO_cells = {
	params ["_unit", "_eye", ["_ignore", objNull]];
	private _c = getPosASL _unit;
	private _los = [(_c select 0) - (_eye select 0), (_c select 1) - (_eye select 1), 0];
	private _len = vectorMagnitude _los;
	if (_len < 1) exitWith { [0, 0] };
	_los = _los vectorMultiply (1 / _len);
	private _right = [_los select 1, -(_los select 0), 0];
	private _n = 0;
	private _high = 0;
	for "_i" from -5 to 5 do {
		private _base = _c vectorAdd (_right vectorMultiply (_i * 0.15));
		for "_j" from 0 to 7 do {
			private _p = _base vectorAdd [0, 0, 0.1 + 0.25 * _j];
			private _hits = lineIntersectsSurfaces [_eye, _p vectorAdd (_los vectorMultiply 1.2), _ignore, objNull, true, 1, "FIRE", "NONE"];
			if (_hits isNotEqualTo [] && { ((_hits select 0) select 2) == _unit }) then { _n = _n + 1; if (_j >= 6) then { _high = _high + 1; }; };
		};
	};
	[_n, _high]
};

// --- recognising a corner -----------------------------------------------------------------------------------------------------
// Is there, within a step of _place, a spot from which this soldier can fight _threat (the place he believes the enemy at)
// round an edge: room to be hidden, an edge, room to come out past it?
// By stance: the heights a body is tried at, the eye, the muzzle (bCombat's own figures for the last two).
SCC_body = createHashMapFromArray [["kneel", [[0.35, 0.75, 1.1], 1.05, 0.82]], ["stand", [[0.4, 0.9, 1.35, 1.7], 1.53, 1.30]]];
// How near cover must be to be his: metres from the body to the face. Where he is to stand from the face, and how far
// inside the edge the middle of his body, for the lean and for the step.
SCC_reach = 3;
SCC_standoff = 0.8;
SCC_inside = 0.35;
// How far past the edge his eye is to be when he has stepped out, and how wide the hidden room must be.
SCC_past = 0.3;
SCC_room = 0.6;
SCC_rays = 0;

// The first thing that is not a man on the line: [] or [place ASL, normal, object, metres].
SCC_hit = {
	params ["_a", "_b", "_unit", ["_lod", "FIRE"], ["_lod2", "VIEW"]];
	SCC_rays = SCC_rays + 1;
	private _hits = (lineIntersectsSurfaces [_a, _b, _unit, objNull, true, 3, _lod, _lod2]) select { !((_x select 2) isKindOf "CAManBase") };
	if (_hits isEqualTo []) exitWith { [] };
	(_hits select 0) params ["_p", "_n", "_o"];
	[_p, _n, _o, _a distance _p]
};
// Is every height of a body at _foot covered against the threat by something within reach? And can an eye and a muzzle
// there reach the threat?
SCC_covered = {
	params ["_foot", "_threat", "_heights", "_unit"];
	(_heights findIf {
		private _a = _foot vectorAdd [0, 0, _x];
		private _dir = vectorNormalized ((_threat vectorAdd [0, 0, 1.2]) vectorDiff _a);
		([_a, _a vectorAdd (_dir vectorMultiply SCC_reach), _unit] call SCC_hit) isEqualTo []
	}) < 0
};
SCC_clear = {
	params ["_foot", "_threat", "_eye", "_muzzle", "_unit"];
	([_eye, _muzzle] findIf {
		private _a = _foot vectorAdd [0, 0, _x];
		private _b = _threat vectorAdd [0, 0, 1.2];
		// To a metre short of where he believes the enemy: the enemy himself and what he stands at are not in the way.
		private _len = ((_a distance _b) - 1) min 250;
		([_a, _a vectorAdd ((vectorNormalized (_b vectorDiff _a)) vectorMultiply _len), _unit] call SCC_hit) isNotEqualTo []
	}) < 0
};

// The states of the places across the line to the threat at the depth of _foot, from 1.6 m on the left to 1.6 m on the
// right: "B" a body there is covered, "O" an eye and muzzle there reach the threat, "P" neither, "X" he cannot get there.
SCC_profile = {
	params ["_foot", "_threat", "_stance", "_unit", ["_step", 0.1], ["_span", 1.6]];
	(SCC_body get _stance) params ["_heights", "_eye", "_muzzle"];
	private _fwd = _threat vectorDiff _foot;
	_fwd set [2, 0];
	_fwd = vectorNormalized _fwd;
	private _right = [_fwd select 1, -(_fwd select 0), 0];
	private _count = round (_span / _step);
	private _states = [];
	_states resize (2 * _count + 1);
	{
		private _side = _x;
		private _shut = false;
		for "_i" from ([0, 1] select (_side > 0)) to _count do {
			private _q = _foot vectorAdd (_right vectorMultiply (_side * _i * _step));
			_q set [2, getTerrainHeightASL _q];
			if (!_shut && { _i > 0 }) then {
				// Can he get there from the place before it? Two rays at knee and chest.
				private _p = _foot vectorAdd (_right vectorMultiply (_side * (_i - 1) * _step));
				_p set [2, getTerrainHeightASL _p];
				_shut = ([0.35, 1.0] findIf { ([_p vectorAdd [0, 0, _x], _q vectorAdd [0, 0, _x], _unit, "GEOM", "FIRE"] call SCC_hit) isNotEqualTo [] }) >= 0;
			};
			private _state = "X";
			if (!_shut) then {
				_state = if ([_q, _threat, _heights, _unit] call SCC_covered) then { "B" } else { ["P", "O"] select ([_q, _threat, _eye, _muzzle, _unit] call SCC_clear) };
			};
			_states set [_count + _side * _i, _state];
		};
	} forEach [-1, 1];
	[_states, _fwd, _right, _count, _step]
};

// Every corner he could fight this threat from near _place: an array of HashMaps, nearest first.
//   "side" 1 the open side is on his right, -1 on his left    "anchor" where he hides (ASL)    "facing" towards the threat
//   "out" where a step out ends    "edge" the foot of the edge    "face" metres from the anchor to the face
//   "room" metres of covered ground inside the edge    "angle" between the face he hides behind and the one round the
//   edge, in degrees, -1 if none was found    "kind" "corner", "end" (a wall's end, thinner than 0.6 m) or "edge"
//   "why" "" if all is there, else what is missing    "rays" what it cost
SCC_find = {
	params ["_unit", "_place", "_threat", "_stance"];
	private _rays0 = SCC_rays;
	(SCC_body get _stance) params ["_heights", "_eye", "_muzzle"];
	private _foot = +_place;
	_foot set [2, getTerrainHeightASL _foot];
	private _found = [];
	// First across the line at his own depth.
	([_foot, _threat, _stance, _unit] call SCC_profile) params ["_states", "_fwd", "_right", "_count", "_step"];
	{
		private _side = _x;
		// The covered place nearest to him from which the next places on this side stop being covered.
		private _edgeAt = -1;
		for "_k" from 0 to (2 * _count) do {
			// Places in the order of their distance from the middle.
			private _i = _count + (ceil (_k / 2)) * ([1, -1] select (_k mod 2));
			private _j = _i + _side;
			if (_j >= 0 && { _j <= 2 * _count } && { (_states select _i) == "B" } && { (_states select _j) in ["O", "P"] }) exitWith { _edgeAt = _i; };
		};
		if (_edgeAt < 0) then { continue; };
		private _cand = createHashMapFromArray [["side", _side], ["why", ""], ["stance", _stance]];
		// The edge between the last covered place and the next, to 2 cm.
		private _in = (_edgeAt - _count) * _step;
		private _outS = _in + _side * _step;
		for "_b" from 1 to 3 do {
			private _mid = (_in + _outS) / 2;
			private _q = _foot vectorAdd (_right vectorMultiply _mid);
			if ([_q, _threat, _heights, _unit] call SCC_covered) then { _in = _mid; } else { _outS = _mid; };
		};
		private _edgeS = (_in + _outS) / 2;
		// The face: what the chest ray of a body inside the edge meets.
		private _mine = _foot vectorAdd (_right vectorMultiply (_edgeS - _side * SCC_inside));
		private _chest = _mine vectorAdd [0, 0, _heights select 1];
		private _faceHit = [_chest, _chest vectorAdd ((vectorNormalized ((_threat vectorAdd [0, 0, 1]) vectorDiff _chest)) vectorMultiply SCC_reach), _unit] call SCC_hit;
		if (_faceHit isEqualTo []) then { _cand set ["why", "no face"]; _found pushBack _cand; continue; };
		private _face = _faceHit select 3;
		// The anchor: inside the edge, and at the standoff from the face. The line to the threat need not meet the face at a
		// right angle, so the edge is found again at that depth.
		private _foot2 = _foot vectorAdd (_fwd vectorMultiply (_face - SCC_standoff));
		_foot2 set [2, getTerrainHeightASL _foot2];
		private _lo = _edgeS - _side * 0.5;
		private _hi = _edgeS + _side * 0.5;
		private _loCovered = [_foot2 vectorAdd (_right vectorMultiply _lo), _threat, _heights, _unit] call SCC_covered;
		private _hiCovered = [_foot2 vectorAdd (_right vectorMultiply _hi), _threat, _heights, _unit] call SCC_covered;
		if (!_loCovered || { _hiCovered }) then { _cand set ["why", "no edge at the standoff"]; _found pushBack _cand; continue; };
		for "_b" from 1 to 6 do {
			private _mid = (_lo + _hi) / 2;
			if ([_foot2 vectorAdd (_right vectorMultiply _mid), _threat, _heights, _unit] call SCC_covered) then { _lo = _mid; } else { _hi = _mid; };
		};
		private _edge2 = (_lo + _hi) / 2;
		private _anchor = _foot2 vectorAdd (_right vectorMultiply (_edge2 - _side * SCC_inside));
		_anchor set [2, getTerrainHeightASL _anchor];
		private _edge = _foot2 vectorAdd (_right vectorMultiply _edge2) vectorAdd (_fwd vectorMultiply SCC_standoff);
		_edge set [2, getTerrainHeightASL _edge];
		_cand set ["anchor", _anchor];
		_cand set ["edge", _edge];
		_cand set ["face", SCC_standoff];
		_cand set ["facing", _anchor getDir _threat];
		_cand set ["reach", _foot distance2D _anchor];
		// Room to be hidden: covered ground, where a body can be, from the edge inwards.
		private _room = 0;
		for "_i" from 1 to 12 do {
			private _q = _foot2 vectorAdd (_right vectorMultiply (_edge2 - _side * 0.1 * _i));
			private _p = _foot2 vectorAdd (_right vectorMultiply (_edge2 - _side * 0.1 * (_i - 1)));
			if (([0.35, 1.0] findIf { ([_p vectorAdd [0, 0, _x], _q vectorAdd [0, 0, _x], _unit, "GEOM", "FIRE"] call SCC_hit) isNotEqualTo [] }) >= 0) exitWith {};
			if !([_q, _threat, _heights, _unit] call SCC_covered) exitWith {};
			_room = 0.1 * _i;
		};
		_cand set ["room", _room];
		if (_room < SCC_room) then { _cand set ["why", "no room to be hidden"]; };
		// Room to come out: a place past the edge where an eye and a muzzle reach the threat, and free ground to it.
		private _out = [];
		{
			private _q = _foot2 vectorAdd (_right vectorMultiply (_edge2 + _side * _x));
			_q set [2, getTerrainHeightASL _q];
			if ([_q, _threat, _eye, _muzzle, _unit] call SCC_clear) exitWith { _out = _q; };
		} forEach [SCC_past, SCC_past + 0.15, SCC_past + 0.3];
		if (_out isEqualTo []) then { if ((_cand get "why") == "") then { _cand set ["why", "no line from past the edge"]; }; } else {
			_cand set ["out", _out];
			private _lane = [_unit, _anchor, _out vectorAdd (_right vectorMultiply (_side * 0.25)), SCT_heights get _stance, 0.25, false] call SCT_lane;
			if (_lane != "" && { (_cand get "why") == "" }) then { _cand set ["why", "no room to come out: " + _lane]; };
		};
		// The face round the edge, for the angle between the two: a ray from past the edge and behind the first face,
		// back towards the thing. A wall's end is thinner than that; it is tried again just behind the face.
		private _n1 = _faceHit select 1;
		_cand set ["angle", -1];
		_cand set ["kind", "edge"];
		{
			private _from = _edge vectorAdd (_right vectorMultiply (_side * 0.4)) vectorAdd (_fwd vectorMultiply _x) vectorAdd [0, 0, _heights select 1];
			private _sideHit = [_from, _from vectorAdd (_right vectorMultiply (_side * -1.2)), _unit] call SCC_hit;
			if (_sideHit isNotEqualTo []) exitWith {
				private _n2 = _sideHit select 1;
				private _a = [_n1 select 0, _n1 select 1, 0];
				private _b = [_n2 select 0, _n2 select 1, 0];
				if (vectorMagnitude _a > 0.2 && { vectorMagnitude _b > 0.2 }) then {
					_cand set ["angle", acos (((vectorNormalized _a) vectorDotProduct (vectorNormalized _b)) min 1 max -1)];
				};
				_cand set ["kind", ["corner", "end"] select (_forEachIndex > 0)];
			};
		} forEach [0.6, 0.12];
		_cand set ["rays", SCC_rays - _rays0];
		_found pushBack _cand;
	} forEach [1, -1];
	_found = _found apply { [_x getOrDefault ["reach", 99], _x] };
	_found sort true;
	_found apply { _x select 1 }
};

// An independent look at a corner that was found: of 5 by the body's heights places of a body at the anchor, how many can
// the threat's eye reach; do the eye and the muzzle at the place out reach the threat; is the ground between them free.
SCC_check = {
	params ["_unit", "_cand", "_threat", "_stance"];
	(SCC_body get _stance) params ["_heights", "_eye", "_muzzle"];
	private _anchor = _cand get "anchor";
	private _fwd = _threat vectorDiff _anchor;
	_fwd set [2, 0];
	_fwd = vectorNormalized _fwd;
	private _right = [_fwd select 1, -(_fwd select 0), 0];
	private _seen = 0;
	private _from = _threat vectorAdd [0, 0, 1.5];
	{
		private _lat = _x;
		{
			private _p = _anchor vectorAdd (_right vectorMultiply _lat) vectorAdd [0, 0, _x];
			if (([_from, _p, _unit] call SCC_hit) isEqualTo []) then { _seen = _seen + 1; };
		} forEach _heights;
	} forEach [-0.25, -0.125, 0, 0.125, 0.25];
	private _out = _cand getOrDefault ["out", []];
	private _line = _out isNotEqualTo [] && { [_out, _threat, _eye, _muzzle, _unit] call SCC_clear };
	[_seen, _line]
};
