// The corner: the lanes it is tried on, what an enemy can see of a soldier, how a corner is recognised by rays, and the
// prototype of the routine. Research code for the lanes and the mission to watch; it needs tool.sqf and nothing of bCombat.

// --- the lanes -------------------------------------------------------------------------------------------------------------
// A lane has its own frame: K, the foot of the edge he fights from, is its origin; x runs along the face he hides behind,
// towards the open side; y runs from him towards that face. With _mirror -1 the open side is on his left.
//   "corner"  the outer corner of a house: a block 5 m by 10 m and 4 m high fills x < 0, y > 0
//   "crate"   the same corner with a container, 3 m long and 2.6 m high, standing where he would come out
//   "jog"     two such blocks in a row, the second set back by 0.3 m: a step in a wall, narrower than a man
//   "wall"    the end of a free-standing wall, 6 m long, 0.26 m thick, 2.4 m high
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
// Walls 8 m high round a lane whose enemy stands to the north (or _name of SCL_threat), so that its soldier sees his own enemy
// and no other lane's: thirty metres apart to the sides, from 16 m behind him to 12 m behind the enemy.
SCL_screen = {
	params ["_lane", "_range", ["_name", "N"]];
	private _o = _lane get "o";
	private _m = _lane get "m";
	private _walls = [[0, -16, 90], [0, _range + 12, 90]];
	for "_i" from 0 to ((ceil ((_range + 40) / 20)) - 1) do { _walls pushBack [-15, -10 + 20 * _i, 0]; _walls pushBack [15, -10 + 20 * _i, 0]; };
	{
		_x params ["_dx", "_dy", "_dir"];
		private _at = switch (_name) do {
			case "E": { [(_o select 0) + _m * _dy, (_o select 1) - _dx, 0] };
			case "W": { [(_o select 0) - _m * _dy, (_o select 1) + _dx, 0] };
			default { [(_o select 0) + _dx, (_o select 1) + _dy, 0] };
		};
		private _t = createVehicle ["Land_VR_Block_01_F", _at, [], 0, "CAN_COLLIDE"];
		_t setDir (_dir + ([0, 90] select (_name in ["E", "W"])));
		_t setPosATL _at;
		_t enableSimulationGlobal false;
		(_lane get "things") pushBack _t;
	} forEach _walls;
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
// Rays from an eye through a grid a body wide and high round the soldier, 0.15 m by 0.275 m: how many of the 63 strike him
// first, in the detail bullets use. The top two rows are his head when he stands, and counted apart.
SCO_cells = {
	params ["_unit", "_eye", ["_ignore", objNull]];
	private _c = getPosASL _unit;
	private _los = [(_c select 0) - (_eye select 0), (_c select 1) - (_eye select 1), 0];
	private _len = vectorMagnitude _los;
	if (_len < 7) exitWith { [0, 0] };
	_los = _los vectorMultiply (1 / _len);
	private _right = [_los select 1, -(_los select 0), 0];
	private _n = 0;
	private _high = 0;
	// The rays begin six metres short of him: what lies nearer to the eye than that is not his cover.
	for "_i" from -4 to 4 do {
		private _base = _c vectorAdd (_right vectorMultiply (_i * 0.15));
		for "_j" from 0 to 6 do {
			private _p = _base vectorAdd [0, 0, 0.15 + 0.275 * _j];
			private _from = _eye vectorAdd ((_p vectorDiff _eye) vectorMultiply (1 - (6 / _len)));
			private _hits = lineIntersectsSurfaces [_from, _p vectorAdd (_los vectorMultiply 1.2), _ignore, objNull, true, 1, "FIRE", "NONE"];
			if (_hits isNotEqualTo [] && { ((_hits select 0) select 2) == _unit }) then { _n = _n + 1; if (_j >= 5) then { _high = _high + 1; }; };
		};
	};
	[_n, _high]
};

// --- recognising a corner -----------------------------------------------------------------------------------------------------
// Is there, within a step of _place, a spot from which this soldier can fight _threat (the place he believes the enemy at)
// round an edge: room to be hidden, an edge, room to come out past it?
// By stance: the heights a body is tried at, the eye, the muzzle (bCombat's own figures for the last two).
SCC_body = createHashMapFromArray [["kneel", [[0.35, 0.75, 1.1], 1.05, 0.82]], ["stand", [[0.4, 0.9, 1.35, 1.7], 1.53, 1.30]]];
// How near cover must be to be his: metres from the body to the face. Where he is to stand from the face: anything solid
// nearer than 1.2 m, ahead of him or up to 60 degrees to a side, keeps the lean from moving his body. A face that lies slantwise
// is nearer than the line to the threat says, so the first standoff that leaves him that room is taken.
SCC_reach = 3;
if (isNil "SCC_standoffs") then { SCC_standoffs = [1.3, 1.6, 1.9]; };
if (isNil "SCC_lean_free") then { SCC_lean_free = 1.2; };
// By stance and open side: how far inside the edge the middle of his body hides, and how far past it a step out ends. He holds the
// rifle on his right, and on his left his eye stands further behind the edge than his body.
if (isNil "SCC_spots") then { SCC_spots = createHashMapFromArray [["kneel R", [0.35, 0.3]], ["kneel L", [0.3, 0.45]], ["stand R", [0.42, 0.3]], ["stand L", [0.35, 0.45]]]; };
SCC_spot = { params ["_stance", "_side"]; SCC_spots get (_stance + ([" L", " R"] select (_side > 0))) };
// How far a lean carries his eye to its side from where it is at rest (leanwall.sqf, in the open and 1.2 m or more from a face).
SCC_lean_eye = createHashMapFromArray [["kneel R", 0.42], ["kneel L", 0.5], ["stand R", 0.61], ["stand L", 0.67]];
// How wide the hidden room must be.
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
// A man who faces the threat has his eye 0.13 to 0.16 m to the right of the middle of his body. Both lines are asked for: with the
// open side on his left the eye is the last to come out, on his right the middle of the body.
// Metres to the nearest solid thing ahead of a man at _foot, in a fan of 60 degrees to either side, 1.3 if there is none nearer.
SCC_ahead = {
	params ["_foot", "_fwd", "_right", "_unit"];
	private _near = 1.3;
	{
		private _dir = (_fwd vectorMultiply (cos _x)) vectorAdd (_right vectorMultiply (sin _x));
		{
			private _a = _foot vectorAdd [0, 0, _x];
			private _hit = [_a, _a vectorAdd (_dir vectorMultiply 1.3), _unit, "GEOM", "FIRE"] call SCC_hit;
			if (_hit isNotEqualTo []) then { _near = _near min (_hit select 3); };
		} forEach [0.35, 1.0];
	} forEach [0, -30, 30, -60, 60];
	_near
};
SCC_eye_right = 0.15;
SCC_clear = {
	params ["_foot", "_threat", "_eye", "_muzzle", "_unit"];
	private _to = vectorNormalized [(_threat select 0) - (_foot select 0), (_threat select 1) - (_foot select 1), 0];
	private _aside = [SCC_eye_right * (_to select 1), -SCC_eye_right * (_to select 0), 0];
	([[0, _eye], [1, _eye], [0, _muzzle], [1, _muzzle]] findIf {
		private _a = _foot vectorAdd (_aside vectorMultiply (_x select 0)) vectorAdd [0, 0, _x select 1];
		private _b = _threat vectorAdd [0, 0, 1.2];
		// To a metre short of where he believes the enemy: the enemy himself and what he stands at are not in the way.
		private _len = ((_a distance _b) - 1) min 250;
		([_a, _a vectorAdd ((vectorNormalized (_b vectorDiff _a)) vectorMultiply _len), _unit] call SCC_hit) isNotEqualTo []
	}) < 0
};

// The states of the places across the line to the threat at the depth of _foot, from 1.6 m on the left to 1.6 m on the
// right: "B" a body there is covered, "O" an eye and muzzle there reach the threat, "P" neither, "X" he cannot get there.
SCC_profile = {
	params ["_foot", "_threat", "_stance", "_unit", ["_step", 0.2], ["_span", 1.6]];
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
//   "out" where a step out ends    "lean" whether a lean has the room and its eye reaches the threat
//   "edge" the foot of the edge    "face" metres from the anchor to the face
//   "room" metres of covered ground inside the edge    "angle" between the face he hides behind and the one round the
//   edge, in degrees, -1 if none was found    "kind" "corner", "end" (a wall's end, thinner than 0.6 m) or "edge"
//   "ahead" metres to the nearest solid thing ahead of him there (SCC_ahead)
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
		([_stance, _side] call SCC_spot) params ["_inside", "_past"];
		// The edge between the last covered place and the next, to 2 cm.
		private _in = (_edgeAt - _count) * _step;
		private _outS = _in + _side * _step;
		for "_b" from 1 to 4 do {
			private _mid = (_in + _outS) / 2;
			private _q = _foot vectorAdd (_right vectorMultiply _mid);
			if ([_q, _threat, _heights, _unit] call SCC_covered) then { _in = _mid; } else { _outS = _mid; };
		};
		private _edgeS = (_in + _outS) / 2;
		// The face: what the chest ray of a body inside the edge meets.
		private _mine = _foot vectorAdd (_right vectorMultiply (_edgeS - _side * _inside));
		private _chest = _mine vectorAdd [0, 0, _heights select 1];
		private _faceHit = [_chest, _chest vectorAdd ((vectorNormalized ((_threat vectorAdd [0, 0, 1]) vectorDiff _chest)) vectorMultiply SCC_reach), _unit] call SCC_hit;
		if (_faceHit isEqualTo []) then { _cand set ["why", "no face"]; _found pushBack _cand; continue; };
		private _face = _faceHit select 3;
		private _standoff = SCC_standoffs select 0;
		{
			private _q = _mine vectorAdd (_fwd vectorMultiply (_face - _x));
			_q set [2, getTerrainHeightASL _q];
			if (([_q, _fwd, _right, _unit] call SCC_ahead) >= SCC_lean_free) exitWith { _standoff = _x; };
		} forEach SCC_standoffs;
		// The anchor: inside the edge, and at the standoff from the face. The line to the threat need not meet the face at a
		// right angle, so the edge is found again at that depth.
		private _foot2 = _foot vectorAdd (_fwd vectorMultiply (_face - _standoff));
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
		private _anchor = _foot2 vectorAdd (_right vectorMultiply (_edge2 - _side * _inside));
		_anchor set [2, getTerrainHeightASL _anchor];
		private _edge = _foot2 vectorAdd (_right vectorMultiply _edge2) vectorAdd (_fwd vectorMultiply _standoff);
		_edge set [2, getTerrainHeightASL _edge];
		_cand set ["anchor", _anchor];
		_cand set ["edge", _edge];
		_cand set ["face", _standoff];
		_cand set ["facing", _anchor getDir _threat];
		_cand set ["reach", _foot distance2D _anchor];
		// Room to be hidden: covered ground, where a body can be, from the edge inwards.
		private _room = 0;
		for "_i" from 1 to 8 do {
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
		} forEach [_past, _past + 0.15, _past + 0.3, _past + 0.45, _past + 0.6];
		// His eye rests to the right of his middle and goes from there; his muzzle is taken to go with it.
		private _leanEye = _foot2 vectorAdd (_right vectorMultiply (_edge2 - _side * _inside + _side * (SCC_lean_eye get (_stance + ([" L", " R"] select (_side > 0)))) + SCC_eye_right));
		_leanEye set [2, getTerrainHeightASL _leanEye];
		_cand set ["ahead", [_anchor, _fwd, _right, _unit] call SCC_ahead];
		_cand set ["lean", (_cand get "ahead") >= SCC_lean_free && { ([_eye - 0.05, _muzzle] findIf {
			private _a = _leanEye vectorAdd [0, 0, _x];
			private _b = _threat vectorAdd [0, 0, 1.2];
			([_a, _a vectorAdd ((vectorNormalized (_b vectorDiff _a)) vectorMultiply (((_a distance _b) - 1) min 250)), _unit] call SCC_hit) isNotEqualTo []
		}) < 0 }];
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

// --- the routine: fighting from a corner ----------------------------------------------------------------------------------------
// A routine is how the body fights from one kind of place. It decides nothing: something above it says where the threat is
// believed to be, when to take a turn and when to stop. It answers four questions, and a fifth call seats him.
//   SCR_offer [unit, threat ASL, stance, place ASL or []]   does it apply here? The corner to use (SCC_find's record), or an
//                                                           empty HashMap
//   SCR_worth [offer, "lean" or "step"]                     what one turn would give, from the lanes: [s to the first round,
//                                                           cells of 63 shown, s from the word to go back to being hidden,
//                                                           share of the turns that bring a round]
//   SCR_method [offer]                                      which of the two serves better there
//   SCR_begin [unit, offer, options]                        takes him to the anchor and holds the routine's record
//   SCR_turn  [unit, "lean", "step" or "auto", window s, threat]   one turn: out, fire, back. "" if it was begun, else why not
//   SCR_stop  [unit, why]                                   now: back behind cover, and the routine is over
// The record's "funnel" holds what happened and when, "log" one row a turn, and "result" is "" while the routine runs.
SCR_catchment = 1.5;
// A turn is broken off when he is suppressed by more than the first (getSuppression), and none is begun above the second.
SCR_suppressed = [0.5, 0.25];
// A turn goes back after this many rounds once it has been out for a second, or when no round has come in this many seconds.
SCR_burst = 4;
SCR_patience = 3.5;
if (isNil "SCR_lean_back") then { SCR_lean_back = "step"; };
if (isNil "SCR_back_gait") then { SCR_back_gait = "walk"; };
SCR_all = [];
SCR_eh = -1;
// From the lanes at 40 m (arms.sqf, resight.sqf, seat.sqf), by stance, side and method: s from the word to the first round, cells of 63
// shown while he is out, s from the word back until nothing of him shows, share of the turns that brought a round. The step's times are
// those of a stride stopped by playMoveNow; stopped by switchMove its first round comes 0.3 to 0.4 s sooner.
SCR_figures = createHashMapFromArray [
	["kneel R lean", [0.75, 5, 0.8, 0.93]], ["kneel L lean", [0.73, 7, 0.8, 0.96]], ["kneel R step", [1.52, 10, 1.1, 0.99]], ["kneel L step", [1.75, 10, 1.1, 0.99]],
	["stand R lean", [0.69, 11, 1.1, 0.99]], ["stand L lean", [0.73, 10, 1.1, 0.53]], ["stand R step", [1.49, 13, 1.0, 0.98]], ["stand L step", [1.66, 13, 1.0, 0.99]]
];

// In RED Arma puts an order of its own, ATTACK, over the STOP that holds him, and he walks off. How the routine keeps him,
// the option "keep":
//   "none"    not at all: the routine ends with "order ATTACK"
//   "accept"  ATTACK does not end the routine, and nothing is done about it
//   "restop"  doStop again whenever ATTACK shows, twice a second at most
//   "pulse"   his own combat mode to BLUE and back in one call whenever ATTACK shows, as bcombat_fnc_attack_pulse does
//   "hidden"  the same, only while he is hidden: while he is out ATTACK is let stand
//   "yellow"  his own combat mode is YELLOW while the routine runs, if it was RED, and what it was afterwards
//   "speed"   ATTACK is accepted, his speed capped at 0.01 while the routine runs, as the shipped pause of a hold does
//   "path"    ATTACK is accepted, PATH off while the routine runs
//   "move"    ATTACK is accepted, MOVE off while the routine runs
SCR_attacks = ["ATTACK", "ATTACKFIRE", "ATTACK AND FIRE"];
SCR_keep_begin = {
	params ["_r", "_unit"];
	private _keep = _r get "keep";
	if (_keep in ["accept", "speed", "path", "move", "hidden"]) then { _r set ["command", [_r get "command"] + SCR_attacks]; };
	switch (_keep) do {
		case "yellow": { if (unitCombatMode _unit == "RED") then { _r set ["was", "RED"]; _unit setUnitCombatMode "YELLOW"; }; };
		case "speed": { if ((getForcedSpeed _unit) < 0) then { _r set ["was", -1]; _unit forceSpeed 0.01; }; };
		case "path"; case "move": {
			private _f = toUpperANSI _keep;
			if (_unit checkAIFeature _f) then { _r set ["was", _f]; _unit disableAI _f; _unit setVariable ["SCT_own", [_f]]; };
		};
	};
};
// What the routine changed is given back, if it still stands as the routine left it.
SCR_keep_end = {
	params ["_r", "_unit"];
	private _was = _r get "was";
	_unit setVariable ["SCT_own", nil];
	if ((_r get "keep") == "hidden" && { local _unit }) then { [_r, _unit, true] call SCR_keep_tick; };
	if (isNil "_was" || { !local _unit }) exitWith {};
	switch (_r get "keep") do {
		case "yellow": { if (unitCombatMode _unit == "YELLOW") then { _unit setUnitCombatMode _was; }; };
		case "speed": { if (abs ((getForcedSpeed _unit) - 0.01) < 0.001) then { _unit forceSpeed -1; }; };
		case "path"; case "move": { _unit enableAI _was; };
	};
};
SCR_keep_tick = {
	params ["_r", "_unit", ["_last", false]];
	if !(currentCommand _unit in SCR_attacks) exitWith {};
	if (isNil { _r get "attackAt" }) then { _r set ["attackAt", time]; [_r, "ATTACK"] call SCR_note; };
	if (!_last && { time - (_r getOrDefault ["keptAt", 0]) < 0.5 }) exitWith {};
	private _keep = _r get "keep";
	if !(_keep in ["restop", "pulse", "hidden"]) exitWith {};
	if (_keep == "hidden" && { (_r get "state") in ["out", "fire"] } && { !_last }) exitWith {};
	_r set ["keptAt", time];
	_r set ["kept", (_r get "kept") + 1];
	if (_keep == "restop") exitWith { doStop _unit; };
	private _mode = unitCombatMode _unit;
	_unit setUnitCombatMode "BLUE";
	_unit setUnitCombatMode _mode;
};

// With the option "hush" he holds his fire while he is hidden: FIREWEAPON is off from the word back until he is out again. Without it
// he fires a round or two a turn into the wall in front of him.
SCR_hush = {
	params ["_r", "_unit", "_on"];
	if (_on) exitWith {
		if ((_r get "hush") && { !(_r get "hushed") } && { _unit checkAIFeature "FIREWEAPON" }) then { _unit disableAI "FIREWEAPON"; _r set ["hushed", true]; };
	};
	if (_r get "hushed") then { _r set ["hushed", false]; if (local _unit) then { _unit enableAI "FIREWEAPON"; }; };
};

SCR_note = { params ["_r", "_what"]; (_r get "funnel") pushBack [time - (_r get "t0"), _what]; };

SCR_offer = {
	params ["_unit", "_threat", "_stance", ["_place", []]];
	if (_place isEqualTo []) then { _place = getPosASL _unit; };
	private _found = ([_unit, _place, _threat, _stance] call SCC_find) select { (_x get "why") == "" && { (_x get "reach") <= SCR_catchment } };
	if (_found isEqualTo []) exitWith { createHashMap };
	_found select 0
};

SCR_worth = {
	params ["_offer", "_method"];
	if (count _offer == 0 || { _method == "lean" && { !(_offer getOrDefault ["lean", true]) } }) exitWith { [] };
	+(SCR_figures getOrDefault [format ["%1 %2 %3", _offer get "stance", ["L", "R"] select ((_offer get "side") > 0), _method], []])
};
// The lean shows less of him and gets him firing sooner; the step is taken where a lean often brings no round.
SCR_method = {
	params ["_offer"];
	private _lean = [_offer, "lean"] call SCR_worth;
	private _step = [_offer, "step"] call SCR_worth;
	["lean", "step"] select (_lean isEqualTo [] || { _step isNotEqualTo [] && { (_lean select 3) < (_step select 3) - 0.2 } })
};

// Out, a stop by switchMove lets him fire about 0.4 s sooner. Back, it would let him go on firing at the wall in front of him:
// that way is always stopped by playMoveNow.
SCR_step = {
	params ["_r", "_unit", "_mark", ["_out", false], ["_gait", "walk"]];
	[_unit, _mark, (_r get "offer") get "facing", createHashMapFromArray [["command", _r get "command"], ["boxes", false], ["gait", _gait], ["stopBy", ["move", _r get "stopBy"] select _out]]] call SCT_step_start
};

// _options: "command" the order he is under (default "STOP"), "keep" (above, default "none"), "stopBy" (tool.sqf), "leanBack" ("action" leaves
// the lean by the stance's own action and then steps to the anchor, "step" steps there straight out of it), "backGait" ("walk" or "tac"),
// "hush" (above, default false).
SCR_begin = {
	params ["_unit", "_offer", ["_options", createHashMap]];
	private _r = createHashMapFromArray [["unit", _unit], ["offer", _offer], ["state", "seat"], ["t0", time], ["funnel", []], ["log", []], ["result", ""], ["begun", 0], ["turns", 0],
		["command", _options getOrDefault ["command", "STOP"]], ["keep", _options getOrDefault ["keep", "none"]], ["kept", 0], ["stopBy", _options getOrDefault ["stopBy", SCT_stop_by]],
		["leanBack", _options getOrDefault ["leanBack", SCR_lean_back]], ["backGait", _options getOrDefault ["backGait", SCR_back_gait]],
		["stance", _offer get "stance"], ["rounds", 0], ["stop", ""], ["hush", _options getOrDefault ["hush", false]], ["hushed", false], ["side", ["L", "R"] select ((_offer get "side") > 0)]];
	_unit setVariable ["SCR", _r];
	[_r, _unit] call SCR_keep_begin;
	[_r, _unit, true] call SCR_hush;
	_r set ["step", [_r, _unit, _offer get "anchor"] call SCR_step];
	_r set ["fired", _unit addEventHandler ["Fired", {
		private _r = (_this select 0) getVariable "SCR";
		if (!isNil "_r" && { (_r get "state") in ["out", "fire", "back"] }) then {
			if ((_r get "rounds") == 0) then { _r set ["firstRound", time]; [_r, "fired"] call SCR_note; };
			_r set ["rounds", (_r get "rounds") + 1];
		};
	}]];
	SCR_all pushBack _r;
	if (SCR_eh < 0) then { SCR_eh = addMissionEventHandler ["EachFrame", { call SCR_tick; }]; };
	_r
};

// Begins one turn. With _threat (ASL) the place he believes the enemy at now is asked first: is he still covered at the anchor
// from there, and does the place out still see it?
SCR_turn = {
	params ["_unit", ["_method", "lean"], ["_window", 5], ["_threat", []]];
	private _r = _unit getVariable "SCR";
	if (isNil "_r") exitWith { "no routine" };
	if ((_r get "state") != "hold" || { (_r get "stop") != "" }) exitWith { "busy" };
	private _offer = _r get "offer";
	if (_method == "auto") then { _method = [_offer] call SCR_method; };
	private _why = switch (true) do {
		// Coming out without leave to fire shows him for nothing.
		case (!(_unit checkAIFeature "FIREWEAPON") && { !(_r get "hushed") }): { "FIREWEAPON locked" };
		case !(unitCombatMode _unit in ["YELLOW", "RED"]): { "hold fire" };
		case (_method == "lean" && { !((_r get "stance") in SCT_leans) }): { "stance" };
		case (_method == "lean" && { !(_offer getOrDefault ["lean", true]) }): { "no line leaned" };
		case (([_unit, _r get "command"] call SCT_locked) != ""): { [_unit, _r get "command"] call SCT_locked };
		case ((getSuppression _unit) > (SCR_suppressed select 1)): { "suppressed" };
		case (([_unit] call SCT_stance) != (_r get "stance")): { "pose" };
		case (_threat isNotEqualTo [] && { !([_offer get "anchor", _threat, (SCC_body get (_r get "stance")) select 0, _unit] call SCC_covered) }): { "not covered" };
		case (_threat isNotEqualTo [] && { !([_offer get "out", _threat, (SCC_body get (_r get "stance")) select 1, (SCC_body get (_r get "stance")) select 2, _unit] call SCC_clear) }): { "no line" };
		default { "" };
	};
	if (_why == "") then {
		if (_threat isNotEqualTo []) then { _offer set ["facing", (_offer get "anchor") getDir _threat]; };
		_r set ["method", _method];
		_r set ["window", _window];
		_r set ["rounds", 0];
		_r set ["firstRound", -1];
		_r set ["outAt", time];
		_r set ["fireAt", -1];
		if (_method == "lean") then {
			_r set ["outFrom", getPosASL _unit];
			if !([_unit, _r get "side", _r get "command"] call SCT_lean_in) then { _why = "lean refused"; };
		} else {
			private _step = [_r, _unit, _offer get "out", true] call SCR_step;
			_r set ["step", _step];
			if !((_step get "result") in ["", "there"]) then { _why = _step get "result"; };
		};
	};
	if (_why != "") exitWith { if ((_r getOrDefault ["refused", ""]) != _why) then { _r set ["refused", _why]; [_r, "no turn: " + _why] call SCR_note; }; _why };
	_r set ["refused", ""];
	_r set ["begun", (_r get "begun") + 1];
	_r set ["state", "out"];
	[_r, "begun"] call SCR_note;
	""
};

SCR_stop = {
	params ["_unit", ["_why", "stopped"]];
	private _r = _unit getVariable "SCR";
	if (isNil "_r" || { (_r get "result") != "" } || { (_r get "stop") != "" }) exitWith {};
	_r set ["stop", _why];
	_r set ["stopAt", time];
};

SCR_end = {
	params ["_r", "_why"];
	private _unit = _r get "unit";
	_r set ["result", _why];
	_r set ["end", time];
	[_r, "ended: " + _why] call SCR_note;
	[_r, _unit, false] call SCR_hush;
	if (!isNull _unit) then { _unit removeEventHandler ["Fired", _r get "fired"]; _unit setVariable ["SCR", nil]; [_r, _unit] call SCR_keep_end; };
};

// Back behind cover from wherever the turn stands. A lean is left by one command; a step goes back by the tool.
SCR_back = {
	params ["_r", "_unit", "_why"];
	[_r, "back ordered: " + _why] call SCR_note;
	_r set ["backAt", time];
	_r set ["backWhy", _why];
	_r set ["state", "back"];
	[_r, _unit, true] call SCR_hush;
	if ((_r get "method") == "step") exitWith { [_unit, "back"] call SCT_step_stop; };
	// Where the lean left him at the anchor there is no step to take, and he would stay leaned.
	if ((_r get "leanBack") == "step" && { (_unit distance2D ((_r get "offer") get "anchor")) > 0.16 }) exitWith { _unit setVariable ["SCT_lean", nil]; };
	[_unit, "action"] call SCT_lean_out;
};

SCR_tick = {
	{
		private _r = _x;
		private _unit = _r get "unit";
		if (isNull _unit || { !alive _unit } || { !local _unit }) then { [_r, "lost"] call SCR_end; continue; };
		private _state = _r get "state";
		private _offer = _r get "offer";
		[_r, _unit] call SCR_keep_tick;
		// While a step of the tool runs MOVE is off by its own hand, and it reads the locks and orders itself.
		private _lock = if (isNil { _unit getVariable "SCT_step" }) then { [_unit, _r get "command"] call SCT_locked } else { "" };
		switch (_state) do {
			case "seat": {
				private _step = _r get "step";
				if ((_r get "stop") != "" && { (_step get "result") == "" }) then { [_unit, _r get "stop"] call SCT_step_stop; };
				if ((_step get "result") == "") exitWith {};
				if ((_r get "stop") != "") exitWith { [_r, _r get "stop"] call SCR_end; };
				if !((_step get "result") in ["arrived", "there"]) exitWith { [_r, "not seated: " + (_step get "result")] call SCR_end; };
				_r set ["seatError", (getPosASL _unit) distance2D (_offer get "anchor")];
				[_r, "seated"] call SCR_note;
				_r set ["state", "hold"];
			};
			case "hold": {
				if ((_r get "stop") != "") exitWith { [_r, _r get "stop"] call SCR_end; };
				if (_lock != "") exitWith { [_r, _lock] call SCR_end; };
			};
			// Coming out and out: the word to stop, an order or a lock ends the routine, the rest only the turn.
			case "out"; case "fire": {
				private _fire = _state == "fire";
				private _since = time - (_r get (["outAt", "fireAt"] select _fire));
				private _why = switch (true) do {
					case ((_r get "stop") != ""): { _r get "stop" };
					case (_lock != ""): { _r set ["stop", _lock]; _r set ["stopAt", time]; _lock };
					case ((getSuppression _unit) > (SCR_suppressed select 0)): { "suppressed" };
					case (!_fire && { _since > 4 }): { "never out" };
					case (_fire && { _since > (_r get "window") }): { "window" };
					case (_fire && { (_r get "rounds") >= SCR_burst && { _since > 1 } }): { "burst" };
					case (_fire && { (_r get "rounds") == 0 && { _since > SCR_patience } }): { "no round" };
					default { "" };
				};
				if (_why != "") exitWith { [_r, _unit, _why] call SCR_back; };
				if (_fire) exitWith {};
				private _is = if ((_r get "method") == "lean") then { toLowerANSI (animationState _unit) == (((SCT_leans get (_r get "stance")) get (_r get "side")) select 1) } else { ((_r get "step") get "result") != "" };
				// Something in front kept his body where it was and only his head came over: he sees nothing so. The next turns are steps.
				if (_is && { (_r get "method") == "lean" } && { (_unit distance2D (_r get "outFrom")) < 0.1 }) exitWith { _offer set ["lean", false]; [_r, _unit, "lean blocked"] call SCR_back; };
				if (_is) then { [_r, _unit, false] call SCR_hush; [_r, "out"] call SCR_note; _r set ["state", "fire"]; _r set ["fireAt", time]; };
			};
			case "back": {
				// Under a lock on animation nothing more is asked of his body.
				if (_lock in ["ANIM locked", "not ours", "player"]) exitWith { [_r, _lock] call SCR_end; };
				if (!isNil { _unit getVariable "SCT_step" }) exitWith {};
				if (([_unit, (_r get "leanBack") == "step"] call SCT_stance) != (_r get "stance")) exitWith {
					if (time - (_r get "backAt") > 5) then { [_r, "not back in his stance"] call SCR_end; };
				};
				// An order that came is obeyed from where he stands; otherwise the tool takes him to the anchor.
				if (_lock != "") exitWith { [_r, _lock] call SCR_end; };
				_r set ["step", [_r, _unit, _offer get "anchor", false, _r get "backGait"] call SCR_step];
				_r set ["state", "fix"];
			};
			case "fix": {
				private _step = _r get "step";
				if ((_step get "result") == "") exitWith {};
				[_r, "back"] call SCR_note;
				_r set ["turns", (_r get "turns") + 1];
				_r set ["anchorError", (getPosASL _unit) distance2D (_offer get "anchor")];
				private _from = _r get "outAt";
				// One row a turn: method, s since the routine began, s until out, s until the first round, rounds, s until the word
				// back, why it came, s from that word until he stood at the anchor, m from it, degrees off his facing.
				(_r get "log") pushBack [_r get "method", _from - (_r get "t0"), if ((_r get "fireAt") < 0) then { -1 } else { (_r get "fireAt") - _from },
					if ((_r get "firstRound") < 0) then { -1 } else { (_r get "firstRound") - _from }, _r get "rounds", (_r get "backAt") - _from, _r get "backWhy", time - (_r get "backAt"),
					_r get "anchorError", [getDir _unit, _offer get "facing"] call SCT_angle];
				if ((_r get "stop") != "") exitWith { [_r, _r get "stop"] call SCR_end; };
				_r set ["state", "hold"];
			};
		};
	} forEach SCR_all;
	SCR_all = SCR_all select { (_x get "result") == "" };
	if (SCR_all isEqualTo [] && { SCR_eh >= 0 }) then { removeMissionEventHandler ["EachFrame", SCR_eh]; SCR_eh = -1; };
};
