// ----------------------------------------
// bCombat Library: corner.sqf
// ----------------------------------------
// Fighting from a corner. Behind the end of a wall or the corner of a house a soldier in cover sees nothing and hits
// nothing. This recognises such a place near him, seats him a fixed distance inside the edge, and lets him come out by a
// lean or one step, fire a burst and go back, for as long as his cover hold lasts. It needs Driven Movement
// (docs/plans/corner_routine.md, measured in docs/research/step_and_corner.md).
//
// The cover hold stays the owner: its STOP and its "move" claim (lib/owner.sqf). Seating and each turn run as a registry
// task, so that a better cover, a throw or a grenade takes him out of them. Between turns no task runs. The record
// "bcombat_corner" on the soldier belongs to one hold and ends with it. Its "state":
//   "ask"    looks for a corner, at most every five seconds and four times a hold. Not only against the
//            enemy he fights but against those his squad has had in view as well, one after another
//   "watch"  knows one, and stays where he is until a turn there is worth taking. Nothing of his changes
//   "wait"   goes there now: kneels first
//   "seat"   steps to the spot                                        (task)
//   "hold"   hidden at the spot
//   "out"    comes out                                                (task)
//   "fire"   out, free to fire. Arma aims and fires                   (task)
//   "look"   out, and watches a lane where an enemy may come (lib/corner_watch.sqf, only with bcombat_dev_body)  (task)
//   "back"   goes back: leaves the lean, or stops a step half way     (task)
//   "fix"    steps to the spot                                        (task)
//   "away"   another task had him. Back to "watch" if the hold still stands
// What a mission, a player or a setting may take back at any time is asked in every frame from "wait" to "fix", before anything else
// (bcombat_fnc_corner_judge): a lock, an order, a stance, another behaviour, a leader who is a player, hold fire, the end of the hold.
// From "seat" to "fix", but not in "fire" and "look", his fire is held as long as nobody he knows of has him in view (bcombat_fnc_corner_guard).
// He goes to the corner to fight from it and not to hide there: a place just inside an edge hides him from one enemy, the middle
// of a face from many (docs/plans/corner_routine.md#results-and-handoff).
//
// It never fires for him, never aims for him, and knows of the enemy only what he does.
//
// His steps and leans here are movement that bCombat plays, so they come under Driven Movement
// (bcombat_allow_driven_movement). With that off there is no routine. Its lean does not ask bcombat_allow_lean. That setting is
// for the lean of a soldier who looks round his cover (lib/lean.sqf).

// Script variables, no settings: the parts that a benchmark or a playtest may want to tell apart.
if (isNil "bcombat_corner_routine") then { bcombat_corner_routine = true; };
// The cover move aims at the spot where one is recognised near the cover chosen. Off: in fights it cost men and won nothing.
if (isNil "bcombat_corner_aim") then { bcombat_corner_aim = false; };
// His fire is held while he is hidden. Without it he fires a round or two a turn into the wall in front of him.
if (isNil "bcombat_corner_hush") then { bcombat_corner_hush = true; };
// In RED Arma puts an ATTACK over his STOP and walks him off. His own combat mode to BLUE and back takes it off again.
if (isNil "bcombat_corner_pulse") then { bcombat_corner_pulse = true; };
// The corner is looked for also against the enemies his squad has had in view, and he may come out against one of them while he does
// not see the target Arma gave him. Off: only against the enemies he fights, by his own knowledge.
if (isNil "bcombat_corner_ask_squad") then { bcombat_corner_ask_squad = true; };

// Whether there is a routine at all on this machine. Going there and coming out are initiative of his own.
bcombat_fnc_corner_allowed = { bcombat_corner_routine && { bcombat_allow_driven_movement } && { bcombat_allow_initiative } };

// Above every ordinary fire task: an enemy he sees while he is out is what he came out for. Below cover and throws.
bcombat_task_prio_corner = bcombat_task_prio_hit_return_fire;

// --- Where he stands ---
// Measured kneeling (docs/research/step_and_corner.md#where-he-stands). By the side that is open:
// how far the middle of his body lies inside the edge, and how far past it a step out ends. His rifle is on his right.
bcombat_corner_spots = createHashMapFromArray [["R", [0.35, 0.3]], ["L", [0.3, 0.45]]];
// Metres from the face in front of him. Anything solid nearer than corner_lean_free, ahead or up to 60 degrees aside, keeps
// a lean from moving his body. The first distance that leaves the room is taken, for a face that lies slantwise.
bcombat_corner_standoffs = [1.3, 1.6, 1.9];
bcombat_corner_lean_free = 1.2;
// How far a lean carries his eye, and how far his eye rests to the right of his middle.
bcombat_corner_lean_eye = createHashMapFromArray [["R", 0.42], ["L", 0.5]];
bcombat_corner_eye_right = 0.15;
// How far a lean carries his feet.
bcombat_corner_lean_shift = createHashMapFromArray [["R", 0.22], ["L", 0.27]];
// The heights at which a kneeling body is asked for, metres.
bcombat_corner_heights = [0.35, 0.75, 1.1];
// How near cover must be to be his, and how much covered ground there must be inside the edge.
bcombat_corner_reach = 3;
bcombat_corner_room = 0.6;
// A short walk seats him from as far as this. With the way out it must stay within the 3 m that count as his place
// (bcombat_fnc_cover_at_hold). A run to cover, which goes to the middle of a face as a rule, is turned to a corner of it from
// farther off, if at all.
bcombat_corner_catchment = 2.2;
bcombat_corner_place = 2.9;
bcombat_corner_aim_catchment = 3;
// No run is turned to a place nearer to him than this.
bcombat_corner_run_from = 1.7;

// --- The turn ---
// s from the word to the first round, cells of 63 he shows while out, share of the turns that brought a round.
bcombat_corner_worth = createHashMapFromArray [
	["lean R", [0.75, 5, 0.93]], ["lean L", [0.73, 7, 0.96]], ["step R", [1.5, 10, 0.99]], ["step L", [1.75, 10, 0.99]]
];
// Transition in, settled state. Asked for as the settled state itself, a lean holds his fire for seven seconds.
bcombat_corner_leans = createHashMapFromArray [
	["R", (bcombat_lean_poses get "LeanR") select [3, 2]], ["L", (bcombat_lean_poses get "LeanL") select [3, 2]]
];
bcombat_corner_window = 5;
bcombat_corner_burst = 4;
bcombat_corner_patience = 3.5;
// getSuppression: above the first a turn is broken off, above the second none is begun.
bcombat_corner_suppressed = [0.5, 0.25];
// Seconds hidden between two turns, for the boldest and the most cautious.
bcombat_corner_rest = [1.5, 5];
// No turn with less than this left of the hold.
bcombat_corner_time_left = 3;
// Seconds after the end of the hold in which a man who was out may still get home.
bcombat_corner_home_seconds = 4;
bcombat_corner_asks = 4;
bcombat_corner_ask_every = 5;
bcombat_corner_ask_again = 2;
// The enemies one sweep places and the looks it takes at most. Where the ground beside him is what is missing against one enemy,
// it is missing against those within so many degrees of him as well.
bcombat_corner_ask_known = 8;
bcombat_corner_ask_most = 5;
bcombat_corner_ask_apart = 8;
// Metres to either side at which a line to an enemy is tried before the look, which costs sixty times as much.
bcombat_corner_hope_at = [0.1, 0.5, 0.9, 1.3, 1.7, 2.1, 2.5, 2.9];
// Also enemies of whom his squad has a place and a sight time, but no member had them in view: heard shots, for the most part.
bcombat_corner_ask_reported = false;

// The handler notes the time in each record it plays (tickAt). A routine without a note for so many seconds, or this long past the
// end of its hold and the way home, has lost it (bcombat_fnc_corner_rescue).
bcombat_corner_silent_margin = 1;

bcombat_corners = [];
bcombat_corner_pfh = -1;
bcombat_corner_frame = -1;

// --- Recognising a corner ---

// The first thing on the line that is not a man, nor _but: [] or [place ASL, normal, metres].
bcombat_fnc_corner_ray = {
	params ["_a", "_b", "_unit", ["_lod", "FIRE"], ["_lod2", "VIEW"], ["_but", objNull]];
	private _hits = lineIntersectsSurfaces [_a, _b, _unit, _but, true, 3, _lod, _lod2];
	private _index = _hits findIf { !((_x select 2) isKindOf "CAManBase") };
	if (_index < 0) exitWith { [] };
	(_hits select _index) params ["_at", "_normal"];
	[_at, _normal, _a distance _at]
};

// Is a body at _foot (ASL) covered from _point at every height, by something within reach?
bcombat_fnc_corner_covered = {
	params ["_foot", "_point", "_unit"];
	(bcombat_corner_heights findIf {
		private _a = _foot vectorAdd [0, 0, _x];
		private _dir = vectorNormalized (_point vectorDiff _a);
		([_a, _a vectorAdd (_dir vectorMultiply bcombat_corner_reach), _unit] call bcombat_fnc_corner_ray) isEqualTo []
	}) < 0
};

// Do eye and muzzle of a man kneeling at _foot reach _point? Both the middle of his body and the line of his eye are asked: with the
// open side on his left the eye is the last to come out, on his right the body. To a metre short of the point, because what the
// enemy stands at is not in the way.
bcombat_fnc_corner_line_open = {
	params ["_foot", "_point", "_unit", ["_asides", [0, bcombat_corner_eye_right]]];
	private _to = vectorNormalized [(_point select 0) - (_foot select 0), (_point select 1) - (_foot select 1), 0];
	private _right = [_to select 1, -(_to select 0), 0];
	(bcombat_stance_heights get "Middle") params ["_muzzle", "_eye"];
	private _open = true;
	{
		private _from = _foot vectorAdd (_right vectorMultiply _x);
		{
			private _a = _from vectorAdd [0, 0, _x];
			private _far = ((_a distance _point) - 1) min 250;
			if (([_a, _a vectorAdd ((vectorNormalized (_point vectorDiff _a)) vectorMultiply _far), _unit] call bcombat_fnc_corner_ray) isNotEqualTo []) exitWith { _open = false; };
		} forEach [_eye, _muzzle];
		if (!_open) exitWith {};
	} forEach _asides;
	_open
};

// Can a body get from one place to the next beside it? Two rays, at knee and chest.
bcombat_fnc_corner_shut = {
	params ["_from", "_to", "_unit"];
	([0.35, 1.0] findIf { ([_from vectorAdd [0, 0, _x], _to vectorAdd [0, 0, _x], _unit, "GEOM", "FIRE"] call bcombat_fnc_corner_ray) isNotEqualTo [] }) >= 0
};

// Metres to the nearest solid thing ahead of a man at _foot, 60 degrees to either side, 1.3 if there is none nearer.
bcombat_fnc_corner_ahead = {
	params ["_foot", "_fwd", "_right", "_unit"];
	private _near = 1.3;
	{
		private _dir = (_fwd vectorMultiply (cos _x)) vectorAdd (_right vectorMultiply (sin _x));
		{
			private _a = _foot vectorAdd [0, 0, _x];
			private _hit = [_a, _a vectorAdd (_dir vectorMultiply 1.3), _unit, "GEOM", "FIRE"] call bcombat_fnc_corner_ray;
			if (_hit isNotEqualTo []) then { _near = _near min (_hit select 2); };
		} forEach [0.35, 1.0];
	} forEach [0, -30, 30, -60, 60];
	_near
};

// The corners at which he could fight _point (ASL, aim height) from near _place (ASL), nearest first, each a HashMap:
//   "why" "" if all is there, else what is missing     "side" "R" or "L", the open side     "anchor" where he hides
//   "out" where a step out ends    "facing" towards the point    "lean" whether a lean has the room and reaches the point
//   "reach" metres from _place to the anchor
// First the places across the line to the point, eight on either side, _apart metres from each other: "B" a body there is
// covered, "O" it is not, "X" he cannot get there. An edge is where "B" meets "O".
bcombat_fnc_corner_find = {
	params ["_unit", "_place", "_point", ["_apart", 0.2]];
	private _foot = +_place;
	_foot set [2, getTerrainHeightASL _foot];
	private _fwd = _point vectorDiff _foot;
	_fwd set [2, 0];
	_fwd = vectorNormalized _fwd;
	private _right = [_fwd select 1, -(_fwd select 0), 0];
	private _count = 8;
	private _states = [];
	_states resize (2 * _count + 1);
	{
		private _side = _x;
		private _shut = false;
		private _before = _foot;
		for "_i" from (parseNumber (_side > 0)) to _count do {
			private _at = _foot vectorAdd (_right vectorMultiply (_side * _i * _apart));
			_at set [2, getTerrainHeightASL _at];
			if (!_shut && { _i > 0 }) then { _shut = [_before, _at, _unit] call bcombat_fnc_corner_shut; };
			_before = _at;
			_states set [_count + _side * _i, if (_shut) then { "X" } else { ["O", "B"] select ([_at, _point, _unit] call bcombat_fnc_corner_covered) }];
		};
	} forEach [-1, 1];

	private _found = [];
	{
		private _side = _x;
		// The covered place nearest to him from which the next on this side is not.
		private _edgeAt = -1;
		for "_k" from 0 to (2 * _count) do {
			private _i = _count + (ceil (_k / 2)) * ([1, -1] select (_k mod 2));
			private _j = _i + _side;
			if (_j >= 0 && { _j <= 2 * _count } && { (_states select _i) == "B" } && { (_states select _j) == "O" }) exitWith { _edgeAt = _i; };
		};
		if (_edgeAt < 0) then { continue };
		private _corner = [_unit, _foot, _point, _fwd, _right, _side, (_edgeAt - _count) * _apart, _apart] call bcombat_fnc_corner_at_edge;
		_found pushBack [_corner getOrDefault ["reach", 99], _forEachIndex, _corner];
	} forEach [1, -1];
	_found sort true;
	_found apply { _x select 2 }
};

// One edge, looked at closely. _in is how far to the right of _foot the last covered place lies, _apart how far off the next.
bcombat_fnc_corner_at_edge = {
	params ["_unit", "_foot", "_point", "_fwd", "_right", "_side", "_in", "_apart"];
	private _name = ["L", "R"] select (_side > 0);
	private _corner = createHashMapFromArray [["side", _name], ["why", ""]];
	private _fail = { if ((_corner get "why") == "") then { _corner set ["why", _this]; }; };
	(bcombat_corner_spots get _name) params ["_inside", "_past"];
	private _covered = { [_this select 0, _point, _unit] call bcombat_fnc_corner_covered };
	// The edge between the last covered place and the next, to 2 cm.
	private _out = _in + _side * _apart;
	for "_i" from 1 to 5 do {
		private _mid = (_in + _out) / 2;
		if ([_foot vectorAdd (_right vectorMultiply _mid)] call _covered) then { _in = _mid; } else { _out = _mid; };
	};
	private _edge = (_in + _out) / 2;
	// The face in front of a body inside the edge, and the first distance from it that leaves a lean its room.
	private _mine = _foot vectorAdd (_right vectorMultiply (_edge - _side * _inside));
	private _chest = _mine vectorAdd [0, 0, bcombat_corner_heights select 1];
	private _faceHit = [_chest, _chest vectorAdd ((vectorNormalized (_point vectorDiff _chest)) vectorMultiply bcombat_corner_reach), _unit] call bcombat_fnc_corner_ray;
	if (_faceHit isEqualTo []) exitWith { "no face" call _fail; _corner };
	private _face = _faceHit select 2;
	private _standoff = bcombat_corner_standoffs select 0;
	{
		private _at = _mine vectorAdd (_fwd vectorMultiply (_face - _x));
		_at set [2, getTerrainHeightASL _at];
		if (([_at, _fwd, _right, _unit] call bcombat_fnc_corner_ahead) >= bcombat_corner_lean_free) exitWith { _standoff = _x; };
	} forEach bcombat_corner_standoffs;
	// The line to the enemy need not meet the face at a right angle, so the edge is found again at that depth.
	private _base = _foot vectorAdd (_fwd vectorMultiply (_face - _standoff));
	_base set [2, getTerrainHeightASL _base];
	private _along = { _base vectorAdd (_right vectorMultiply _this) };
	private _lo = _edge - _side * 0.5;
	private _hi = _edge + _side * 0.5;
	if (!([_lo call _along] call _covered) || { [_hi call _along] call _covered }) exitWith { "no edge" call _fail; _corner };
	for "_i" from 1 to 6 do {
		private _mid = (_lo + _hi) / 2;
		if ([_mid call _along] call _covered) then { _lo = _mid; } else { _hi = _mid; };
	};
	_edge = (_lo + _hi) / 2;
	private _anchor = (_edge - _side * _inside) call _along;
	_anchor set [2, getTerrainHeightASL _anchor];
	{ _corner set _x; } forEach [["anchor", _anchor], ["facing", _anchor getDir _point], ["reach", _foot distance2D _anchor]];
	// A bush hides him and stops nothing.
	if (bcombat_corner_heights findIf {
		private _a = _anchor vectorAdd [0, 0, _x];
		!([_a vectorAdd ((vectorNormalized (_point vectorDiff _a)) vectorMultiply bcombat_corner_reach), _a, _unit] call bcombat_fnc_is_hard_occluded)
	} >= 0) exitWith { "soft cover" call _fail; _corner };
	// Covered ground where a body can be, from the edge inwards.
	private _room = 0;
	for "_i" from 1 to 8 do {
		private _at = (_edge - _side * 0.1 * _i) call _along;
		if ([(_edge - _side * 0.1 * (_i - 1)) call _along, _at, _unit] call bcombat_fnc_corner_shut || { !([_at] call _covered) }) exitWith {};
		_room = 0.1 * _i;
	};
	if (_room < bcombat_corner_room) exitWith { "no room to hide" call _fail; _corner };
	// A place past the edge where eye and muzzle reach the point, and free ground to it.
	private _outAt = [];
	{
		private _at = (_edge + _side * (_past + _x)) call _along;
		_at set [2, getTerrainHeightASL _at];
		if ([_at, _point, _unit] call bcombat_fnc_corner_line_open) exitWith { _outAt = _at; };
	} forEach [0, 0.15, 0.3, 0.45, 0.6];
	if (_outAt isEqualTo []) exitWith { "no line past the edge" call _fail; _corner };
	_corner set ["out", _outAt];
	// Who stands there is asked of the offer (bcombat_fnc_corner_free), and of the step itself.
	private _lane = [_unit, _anchor, _outAt vectorAdd (_right vectorMultiply (_side * 0.25)), bcombat_step_heights get "Middle", 0.25, false, false] call bcombat_fnc_step_lane;
	if (_lane != "") exitWith { ("no room to come out: " + _lane) call _fail; _corner };
	// His leaned eye, from where it rests to the right of his middle.
	private _leanAt = (_edge - _side * _inside + _side * (bcombat_corner_lean_eye get _name) + bcombat_corner_eye_right) call _along;
	_leanAt set [2, getTerrainHeightASL _leanAt];
	_corner set ["lean", ([_anchor, _fwd, _right, _unit] call bcombat_fnc_corner_ahead) >= bcombat_corner_lean_free
		&& { [_leanAt, _point, _unit, [0]] call bcombat_fnc_corner_line_open }];
	_corner
};

// Both its places free of other men and of their claims? An enemy counts where he takes him to be, if he has that place to
// bcombat_corner_taken_error metres. Where the enemy really is he would find out by a refusal here. A body that stands in the way of a
// stride is a matter for the stride (bcombat_fnc_step_lane).
bcombat_corner_taken_error = 2;
bcombat_fnc_corner_free = {
	params ["_unit", "_corner"];
	private _taken = ([_unit] call bcombat_fnc_cover_blacklist_purge) select { (_x param [2, objNull]) != _unit };
	private _enemies = ((_unit targets [true, 0, [], bcombat_initiative_memory_seconds]) select { _x isKindOf "CAManBase" && { alive _x } && { [_unit, _x] call bcombat_fnc_is_enemy } }) apply { _unit targetKnowledge _x };
	_enemies = (_enemies select { (_x select 0 || { _x select 1 }) && { (_x select 5) <= bcombat_corner_taken_error } }) apply { _x select 6 };
	([_corner get "anchor", _corner get "out"] findIf {
		private _place = _x;
		[grpNull, _place, _taken] call bcombat_fnc_cover_is_reserved
			|| { (_enemies findIf { _place distance2D _x < 1.5 }) >= 0 }
			|| { ((ASLToAGL _place) nearEntities ["CAManBase", 2]) findIf {
				_x != _unit && { alive _x } && { !([_unit, _x] call bcombat_fnc_is_enemy) } && { (_place distanceSqr (getPosASL _x)) < 2.25 }
			} >= 0 }
	}) < 0
};

// Could a kneeling man see _point from anywhere a corner beside _foot (ASL) lets him out? If not there is no use in looking for one.
// Of 202 corners found in fights one had none of these lines.
bcombat_fnc_corner_hope = {
	params ["_unit", "_foot", "_point"];
	private _to = _point vectorDiff _foot;
	private _right = vectorNormalized [_to select 1, -(_to select 0), 0];
	private _eye = _foot vectorAdd [0, 0, (bcombat_stance_heights get "Middle") select 1];
	private _end = _point vectorAdd (vectorNormalized (_eye vectorDiff _point));
	(bcombat_corner_hope_at findIf {
		private _aside = _right vectorMultiply _x;
		([_eye vectorAdd _aside, _eye vectorDiff _aside] findIf { !(terrainIntersectASL [_x, _end]) && { !(lineIntersects [_x, _end, _unit]) } }) >= 0
	}) >= 0
};

// May he be at both its places by his orders? The area of a waypoint to hold or guard ends where it ends, and one to get in, to
// unload or to loiter allows no cover at all.
bcombat_fnc_corner_in_bounds = {
	params ["_unit", "_corner"];
	(["anchor", "out"] findIf { !([_unit, ASLToAGL (_corner get _x)] call bcombat_fnc_can_move_to_cover) }) < 0
};

// The corner to use near _place, or why there is none: [HashMap, why]. _run: for a run that is only now to begin. Both places must be
// free of other men and their claims, and for a holder within what counts as his place.
bcombat_fnc_corner_offer = {
	params ["_unit", "_place", "_point", ["_run", false]];
	if (abs ((_place select 2) - (getTerrainHeightASL _place)) > 0.35) exitWith { [createHashMap, "off terrain"] };
	private _why = "no edge";
	private _offer = createHashMap;
	private _holdAt = if (_run) then { [] } else { [_unit, "holdAt", []] call bcombat_fnc_cover_field };
	{
		private _corner = _x;
		private _is = _corner get "why";
		if (_is == "" && { (_corner get "reach") > ([bcombat_corner_catchment, bcombat_corner_aim_catchment] select _run) }) then { _is = "too far"; };
		if (_is == "" && { _holdAt isNotEqualTo [] } && { [_corner get "anchor", _corner get "out"] findIf { _x distance2D _holdAt > bcombat_corner_place } >= 0 }) then { _is = "too far"; };
		if (_is == "" && { !([_unit, _corner] call bcombat_fnc_corner_free) }) then { _is = "taken"; };
		if (_is == "" && { _holdAt isNotEqualTo [] } && { !([_unit, _corner] call bcombat_fnc_corner_in_bounds) }) then { _is = "out of bounds"; };
		if (_is == "") exitWith { _offer = _corner; _why = ""; };
		_why = _is;
	} forEach ([_unit, _place, _point, [0.3, 0.4] select _run] call bcombat_fnc_corner_find);
	[_offer, _why]
};

// Could he fight from the solver's spot when he gets there? No present hold,
// order to stop, usable memory cue or firing opportunity is assumed. The only
// shared write charges this frame. Only a second look in the same solve shares it.
bcombat_fnc_corner_place = {
	params ["_unit", "_place", "_point", ["_ownFrame", -1]];
	if (!bcombat_dev_cover || { bcombat_corner_frame == diag_frameNo && { _ownFrame != diag_frameNo } }
		|| { !(call bcombat_fnc_corner_allowed) } || { !([_unit] call bcombat_fnc_is_ai_unit) }
		|| { !local group _unit } || { !([_unit] call bcombat_fnc_may_open_fire) }
		|| { [_unit] call bcombat_fnc_fire_locked_by_mission }
		|| { [_unit, ["TARGET", "AUTOTARGET"]] call bcombat_fnc_feature_locked }
		|| { !(toUpperANSI unitPos _unit in ["AUTO", toUpperANSI (_unit getVariable ["bcombat_stance", ""])]) }
		|| { [_unit] call bcombat_fnc_is_player_led && { !bcombat_dev_body || { [_unit] call bcombat_fnc_cover_locked } } }
		|| { !([_unit, ASLToAGL _place] call bcombat_fnc_can_move_to_cover) }
		|| { abs ((_place select 2) - getTerrainHeightASL _place) > 0.35 }) exitWith { "" };
	bcombat_corner_frame = diag_frameNo;

	// As in corner_free, but use a read-only snapshot. Never locate an
	// opponent by finding his actual body at either of these points.
	private _free = {
		params ["_corner"];
		private _taken = ([_unit, false] call bcombat_fnc_cover_blacklist_purge) select { (_x select 2) != _unit };
		private _known = ((_unit targets [true, 0, [], bcombat_initiative_memory_seconds]) select {
			_x isKindOf "CAManBase" && { alive _x } && { [_unit, _x] call bcombat_fnc_is_enemy }
		}) apply { _unit targetKnowledge _x };
		_known = (_known select { (_x select 0 || { _x select 1 }) && { (_x select 5) <= bcombat_corner_taken_error } }) apply { _x select 6 };
		([_corner get "anchor", _corner get "out"] findIf {
			private _at = _x;
			[grpNull, _at, _taken] call bcombat_fnc_cover_is_reserved
				|| { (_known findIf { _at distance2D _x < 1.5 }) >= 0 }
				|| { ((ASLToAGL _at) nearEntities ["CAManBase", 2]) findIf {
					_x != _unit && { alive _x } && { !([_unit, _x] call bcombat_fnc_is_enemy) } && { _at distanceSqr (getPosASL _x) < 2.25 }
				} >= 0 }
		}) < 0
	};
	private _usable = {
		params ["_corner"];
		(_corner get "why") == "" && { (_corner get "reach") <= bcombat_corner_catchment }
			&& { (_corner get "out") distance2D _place <= bcombat_corner_place }
			&& { (_corner get "anchor") distance2D _place <= bcombat_corner_place }
			&& { [_unit, _corner] call bcombat_fnc_corner_in_bounds }
			&& { [_corner] call _free }
	};
	private _edges = [_unit, _place, _point, 0.3] call bcombat_fnc_corner_find;
	if (_edges findIf { [_x] call _usable } >= 0) exitWith { "fight" };
	if (!bcombat_dev_body || { _edges findIf { (_x get "why") == "no line past the edge" && { (_x get "reach") <= bcombat_corner_catchment } } < 0 }) exitWith { "" };
	private _lanes = [_unit, _place, _point] call bcombat_fnc_corner_lanes;
	private _index = _lanes findIf {
		private _at = _x;
		([_unit, _place, _at, 0.3] call bcombat_fnc_corner_find) findIf {
			[_x] call _usable && { [_x get "anchor", _point, _unit] call bcombat_fnc_corner_covered }
				&& { !([_unit, _x, _at] call bcombat_fnc_corner_lane_taken) }
		} >= 0
	};
	["", "watch"] select (_index >= 0)
};

// --- What he knows ---

// The enemies of the list that he places well enough, in its order, _most of them: [enemy, ASL at aim height, seconds since he saw
// him himself or -1]. A report without a sighting of his own will do: the lanes hit on the first turn. For whom a corner is no
// answer, a vehicle, a man within 10 m or one beyond the reach of his weapon, counts only with _any.
bcombat_corner_nearest = 10;
bcombat_fnc_corner_threats = {
	params ["_unit", ["_enemies", []], ["_most", 1], ["_any", false]];
	private _kind = ["CAManBase", "AllVehicles"] select _any;
	private _near = [bcombat_corner_nearest, 0] select _any;
	private _placed = [];
	private _range = [_unit] call bcombat_fnc_weapon_max_range;
	{
		if (count _placed >= _most) exitWith {};
		if (!(_x isKindOf _kind) || { !alive _x } || { captive _x } || { !([_unit, _x] call bcombat_fnc_is_enemy) } || { [_unit, _x] call bcombat_fnc_is_target_ignored }) then { continue };
		private _raw = _unit targetKnowledge _x;
		private _knowledge = [_raw, time] call bcombat_fnc_knowledge_from_raw;
		// His own old sight does not count against him while a squadmate has the enemy in view: one who never saw him would do.
		if (bcombat_dev_body && { bcombat_corner_ask_squad } && { (_knowledge select 1) >= bcombat_initiative_memory_seconds }) then {
			private _view = [_unit, _x] call bcombat_fnc_squad_view_age;
			if (_view >= 0) then { _knowledge set [1, _view]; };
		};
		([_unit, _knowledge] call bcombat_fnc_anchor_from_knowledge) params ["_valid", "_anchor", "_error"];
		if (!_valid || { (_knowledge select 1) >= bcombat_initiative_memory_seconds }) then { continue };
		([_unit, _x, _raw, _anchor] call bcombat_fnc_position_evidence) params ["_seen", "_point", "", "_source"];
		private _far = _unit distance2D _point;
		if (_far < _near || { _source != "sample" && { _error > (2 max (0.2 * _far)) } } || { !_any && { _far > _range } }) then { continue };
		_placed pushBack [_x, _point, _seen];
	} forEach (_enemies arrayIntersect _enemies);
	_placed
};

// The first of them, or [].
bcombat_fnc_corner_threat = {
	params ["_unit", ["_enemies", []]];
	([_unit, _enemies] call bcombat_fnc_corner_threats) param [0, []]
};

// Whom a holder fights, in the order in which Arma would have him: his target, the one he attacks, the one he fled, the nearest.
bcombat_fnc_corner_enemies = {
	params ["_unit", "_hold"];
	[assignedTarget _unit, getAttackTarget _unit, _hold param [6, objNull], _unit findNearestEnemy _unit]
};

// The same list with the age of his squad's last view of each in place of his own, where a member of his squad dates it
// (lib/blind_hold.sqf). With bcombat_corner_ask_squad off nothing changes.
bcombat_fnc_corner_dated = {
	params ["_unit", "_threats"];
	if (bcombat_corner_ask_squad) then {
		{
			private _age = [_unit, _x select 0] call bcombat_fnc_squad_view_age;
			if (_age >= 0) then { _x set [2, _age]; };
		} forEach _threats;
	};
	_threats
};

// Against whom he looks for a corner: the enemy he fights, and those his squad has had in view, the latest
// first. The corner he finds is that enemy's from then on.
bcombat_fnc_corner_asks = {
	params ["_unit", "_hold"];
	private _asks = [_unit, [_unit, _hold] call bcombat_fnc_corner_enemies, 1] call bcombat_fnc_corner_threats;
	if (!bcombat_corner_ask_squad) exitWith { _asks };
	private _first = if (_asks isEqualTo []) then { objNull } else { _asks select 0 select 0 };
	private _known = [];
	{
		_x params ["", "_who", "", "", "", "_age"];
		if (!isNull _who && { _who != _first } && { _age < bcombat_initiative_memory_seconds }) then { _known pushBack [_age, _forEachIndex, _who]; };
	} forEach (_unit targetsQuery [objNull, sideUnknown, "", [], 0]);
	_known sort true;
	private _others = [_unit, (_known select [0, bcombat_corner_ask_known]) apply { _x select 2 }, bcombat_corner_ask_known] call bcombat_fnc_corner_threats;
	private _dated = [];
	{
		([_unit, _x select 0] call bcombat_fnc_corner_age) params ["_age", "_viewed"];
		if (_age < 0) then { continue };
		if (_viewed) then { _x set [2, _age]; };
		_dated pushBack [parseNumber !_viewed, _age, _forEachIndex, _x];
	} forEach _others;
	_dated sort true;
	_asks append (_dated apply { _x select 3 });
	_asks
};

// Seconds since his squad had _enemy in view, and true. With bcombat_corner_ask_reported else those since the youngest sight time of a
// living member, and false. [-1, false] for neither.
bcombat_fnc_corner_age = {
	params ["_unit", "_enemy"];
	private _age = [_unit, _enemy] call bcombat_fnc_squad_view_age;
	if (_age >= 0) exitWith { [_age, true] };
	if (!bcombat_corner_ask_reported) exitWith { [-1, false] };
	_age = (([_unit] call bcombat_fnc_squad_eyes) apply { [_x, _enemy] call bcombat_fnc_blind_sight_age }) call bcombat_fnc_blind_youngest;
	[[_age, -1] select (_age >= bcombat_initiative_memory_seconds), false]
};

// The enemies his corner is about, the first first: the one it was found against as long as his squad has seen him lately, else those he fights.
bcombat_fnc_corner_about = {
	params ["_r", "_unit", ["_most", 1]];
	if (_r call bcombat_fnc_corner_is_watch) exitWith { [_r, _unit, _most] call bcombat_fnc_corner_watch_about };
	private _for = _r get "for";
	private _list = [_unit, _r get "hold"] call bcombat_fnc_corner_enemies;
	if (!isNull _for && { bcombat_corner_ask_squad } && { ([_unit, _for] call bcombat_fnc_corner_age) select 0 >= 0 }) then { _list = [_for] + _list; };
	[_unit, [_unit, _list, _most] call bcombat_fnc_corner_threats] call bcombat_fnc_corner_dated
};

// Is a kneeling body at _at (ASL), the middle of it and the head, behind something for _enemy at _point? Over a low wall his head
// shows. A vehicle does not hide him from itself.
bcombat_fnc_corner_hidden = {
	params ["_at", "_point", "_unit", ["_enemy", objNull]];
	((bcombat_corner_heights select [1, 2]) findIf {
		private _a = _at vectorAdd [0, 0, _x];
		([_a, _a vectorAdd ((vectorNormalized (_point vectorDiff _a)) vectorMultiply (((_a distance _point) - 1) max 0.1)), _unit, "FIRE", "VIEW", _enemy] call bcombat_fnc_corner_ray) isEqualTo []
	}) < 0
};

// The enemies who could see him at _spot (ASL), of those he knows and can place, without _enemy: men and vehicles, as
// bcombat_fnc_corner_threats gives them. No distance is asked of targets, which would measure it to where they really are. So many are asked at once: _first in any case, then the nearest, but for the first _skip of them.
bcombat_corner_others = 8;
bcombat_fnc_corner_viewers = {
	params ["_unit", "_spot", ["_enemy", objNull], ["_first", []], ["_skip", 0]];
	private _known = (_unit targets [true, 0, [], bcombat_initiative_memory_seconds]) - [_enemy];
	if (count _known > bcombat_corner_others) then {
		_first = _first arrayIntersect _known;
		_known = (_known - _first) apply { [_unit distance2D ((_unit targetKnowledge _x) select 6), str _x, _x] };
		_known sort true;
		_skip = _skip mod (count _known);
		_known = ((_known select [_skip, count _known]) + (_known select [0, _skip])) apply { _x select 2 };
		_known = _first + _known;
	};
	([_unit, _known, bcombat_corner_others, true] call bcombat_fnc_corner_threats) select { !([_spot, _x select 1, _unit, _x select 0] call bcombat_fnc_corner_hidden) }
};

// Would he come at _spot into the view of an enemy who cannot see him at _place?
bcombat_fnc_corner_opens = {
	params ["_unit", "_spot", "_place", "_enemy"];
	(([_unit, _spot, _enemy] call bcombat_fnc_corner_viewers) findIf { [_place, _x select 1, _unit, _x select 0] call bcombat_fnc_corner_hidden }) >= 0
};

// Has somebody he knows of a line to him where he is now? The enemy he hides from has, if his spot no longer covers him from that
// one. On the way out to an enemy and back from him that one does not count, but for no longer than such a way takes. A target that
// is no enemy is one Arma does not choose by itself: somebody has told him to fire at it, and he may.
// Where he knows of more than one look can ask, whom he fights and who had him in view last are asked each time and the others in turn.
bcombat_corner_way_seconds = 2;
bcombat_fnc_corner_in_view = {
	params ["_r", "_unit"];
	private _told = assignedTarget _unit;
	// A thing without a side reads as an enemy too.
	if (alive _told && { !(_told isKindOf "AllVehicles") || { !([_unit, _told] call bcombat_fnc_is_enemy) } }) exitWith { true };
	(_r get "against") params [["_own", objNull], ["_point", []]];
	private _state = _r get "state";
	private _way = _state in ["out", "back", "fix"];
	if (_way && { time - (_r get (["backAt", "outAt"] select (_state == "out"))) > bcombat_corner_way_seconds }) then { _own = objNull; };
	if (_state == "hold" && { !isNull _own } && { !([getPosASL _unit, _point, _unit] call bcombat_fnc_corner_covered) }) exitWith { true };
	private _first = (([_unit, _r get "hold"] call bcombat_fnc_corner_enemies) + [_r get "viewer"]) - [objNull];
	_first = _first arrayIntersect _first;
	private _skip = _r get "skip";
	_r set ["skip", _skip + bcombat_corner_others - count _first];
	private _viewers = [_unit, getPosASL _unit, [objNull, _own] select (_way || { _state == "hold" }), _first, _skip] call bcombat_fnc_corner_viewers;
	_r set ["viewer", (_viewers param [0, [objNull]]) select 0];
	_viewers isNotEqualTo []
};

// --- The cover move ---

// A cover move aims at the spot itself where a corner is recognised beside the cover chosen, so that he arrives where he is
// to fight. Called by task_set before the move takes its place. The other end of the choice, the comparison
// that found the cover, is not touched. Voluntary walks are checked against their own place on the way and keep it. They
// are seated on arrival.
bcombat_fnc_corner_aim = {
	params ["_unit", "_args"];
	if (!(call bcombat_fnc_corner_allowed) || { !bcombat_corner_aim }) exitWith { _args };
	_args params ["_cover", ["_enemy", objNull], ["_trigger", "direct"]];
	private _meta = _cover param [3, createHashMap];
	if (_trigger in ["contact", "position"] || { (_cover param [2, 0]) == 1 } || { _meta isEqualType createHashMap && { "sighting" in _meta } }) exitWith { _args };
	private _offer = createHashMap;
	private _why = "no threat placed";
	private _threat = [_unit, [_enemy]] call bcombat_fnc_corner_threat;
	if (_threat isNotEqualTo []) then {
		if (bcombat_corner_frame == diag_frameNo) exitWith { _why = "one a frame"; };
		bcombat_corner_frame = diag_frameNo;
		([_unit, AGLToASL (_cover select 0), _threat select 1, true] call bcombat_fnc_corner_offer) params ["_found", "_is"];
		_offer = _found;
		_why = _is;
	};
	private _spot = if (_why == "") then { ASLToAGL (_offer get "anchor") } else { [] };
	// A run that begins within a step of its end is refused as already there. A man who passes the corner runs in along the
	// face by up to a step more, and is seated from there.
	if (_why == "" && { _unit distance _spot < bcombat_corner_run_from }) then {
		private _along = (_cover select 0) vectorDiff _spot;
		_along set [2, 0];
		private _room = (vectorMagnitude _along) min 1.3;
		_along = vectorNormalized _along;
		private _in = 0;
		while { _in = _in + 0.25; _in <= _room && { _unit distance (_spot vectorAdd (_along vectorMultiply _in)) < bcombat_corner_run_from } } do {};
		if (_in > _room) then { _why = "beside it"; } else { _spot = _spot vectorAdd (_along vectorMultiply _in); };
	};
	if (_why == "" && { !([_unit, _spot] call bcombat_fnc_can_move_to_cover) }) then { _why = "not permitted"; };
	if (bcombat_action_record > 0) then { [_unit, "corner aim", ["nothing eligible", "won"] select (_why == ""), _why] call bcombat_fnc_action_count; };
	if (_why != "") exitWith { _args };
	_cover = [] + _cover;
	_cover set [0, _spot];
	_args = [] + _args;
	_args set [0, _cover];
	// Whoever asked for the move reserves the place he chose, after this, and in place of all else of this soldier's.
	[{
		params ["_unit", "_spot"];
		if (local _unit && { ([_unit] call bcombat_fnc_cover_target) isEqualTo _spot }) then { [_unit, _spot, 25, true] call bcombat_fnc_cover_blacklist_add; };
	}, [_unit, _spot]] call CBA_fnc_execNextFrame;
	_args
};

// --- When Arma looks again ---
// Arma tests whether a soldier can see a man not at every moment but when the seconds since the last test and ten for every
// metre that either of them is away from where he was then come to twenty (docs/research/sight_retest.md). Within 50 m it is at
// once, and for a man who fires. What the last test found stands until then: a man who leans out sees nobody though his line is
// open, and a man who has gone back still counts as seeing. This keeps the last test as far as the soldier's own sight and his
// own movement show it.
bcombat_corner_retest = [20, 10, 50];

// The point of his body that is measured: over his feet, at the height of his aimPos.
bcombat_fnc_corner_body = {
	params ["_unit"];
	private _at = getPosASL _unit;
	_at set [2, (aimPos _unit) select 2];
	_at
};

bcombat_fnc_corner_sight = {
	params ["_r", "_unit"];
	private _enemy = _r get "enemy";
	if (isNull _enemy) exitWith {};
	private _last = (_unit targetKnowledge _enemy) select 2;
	private _at = [_unit] call bcombat_fnc_corner_body;
	_r set ["current", _last > 0 && { time - _last < 0.3 }];
	if (_last > (_r get "testAt")) exitWith {
		_r set ["testAt", _last];
		_r set ["testFrom", _at];
	};
	bcombat_corner_retest params ["_seconds", "_metre"];
	if (time - (_r get "testAt") + _metre * (_at distance (_r get "testFrom")) >= _seconds) then {
		_r set ["testAt", time];
		_r set ["testFrom", _at];
	};
};

// Another enemy: the last test is taken for as old as his own sight of him, here.
bcombat_fnc_corner_face = {
	params ["_r", "_unit", "_enemy"];
	if (_enemy isEqualTo (_r get "enemy")) exitWith {};
	// He watches a lane and not a man.
	if (isNull _enemy) exitWith { _r set ["enemy", objNull]; _r set ["current", false]; };
	private _last = (_unit targetKnowledge _enemy) select 2;
	_r set ["enemy", _enemy];
	_r set ["testAt", [time, _last] select (_last > time - 20)];
	_r set ["testFrom", [_unit] call bcombat_fnc_corner_body];
};

// Seconds he would be out before Arma looks for him again, if he came out now by _method ("" as he stands), after the walk to the
// anchor if he is not there. Where the test falls due while he is still behind the edge it finds nothing, and the next is far off.
// By method and side: the share of the way after which his eye is clear of the edge, and how long the way takes.
bcombat_corner_emerge = createHashMapFromArray [
	["step R", [0.5, 1.4]], ["step L", [0.85, 1.6]], ["lean R", [0.7, 0.6]], ["lean L", [0.7, 0.6]]
];
// Seconds from the word until he is seated, _this metres away.
bcombat_fnc_corner_walk = { 1 + _this / 0.9 };
bcombat_fnc_corner_due = {
	params ["_r", "_unit", "_point", ["_method", ""]];
	bcombat_corner_retest params ["_seconds", "_metre", "_near"];
	if (_r get "current" || { _unit distance2D _point < _near }) exitWith { 0 };
	private _at = [_unit] call bcombat_fnc_corner_body;
	private _from = _r get "testFrom";
	private _age = time - (_r get "testAt");
	if (_method == "") exitWith { 0 max (_seconds - _age - _metre * (_at distance _from)) };
	private _offer = _r get "offer";
	private _anchor = _offer get "anchor";
	private _way = (_offer get "out") vectorDiff _anchor;
	private _walk = _unit distance2D _anchor;
	if (_walk > 0.3) then {
		_age = _age + (_walk call bcombat_fnc_corner_walk);
		_at = [_anchor select 0, _anchor select 1, _at select 2];
	};
	if (_method == "lean") then { _way = (vectorNormalized _way) vectorMultiply (bcombat_corner_lean_shift get (_offer get "side")); };
	(bcombat_corner_emerge get (_method + " " + (_offer get "side"))) params ["_hidden", "_takes"];
	private _left = { params ["_part"]; _seconds - _age - _takes * _part - _metre * ((_at vectorAdd (_way vectorMultiply _part)) distance _from) };
	if (([_hidden] call _left) <= 0) exitWith { _seconds - _metre * (1 - _hidden) * (vectorMagnitude _way) };
	0 max ([1] call _left)
};

// --- The record ---

bcombat_fnc_corner_state = {
	params [["_unit", objNull, [objNull]]];
	private _r = _unit getVariable "bcombat_corner";
	if (isNil "_r") exitWith { "" };
	_r get "state"
};

// True while the routine moves him, in its own task.
bcombat_fnc_corner_acting = { (_this call bcombat_fnc_corner_state) in ["seat", "out", "look", "fire", "back", "fix"] };

// True from the moment he is to be seated until the routine lets go of him. He kneels (bcombat_fnc_stance_set), and the
// pause of an engine ATTACK leaves him to the routine (bcombat_fnc_cover_attack_check).
bcombat_fnc_corner_seated = { (_this call bcombat_fnc_corner_state) in ["wait", "seat", "hold", "out", "look", "fire", "back", "fix"] };

// True while the routine keeps him hidden, from when he is seated until he is out. No initiative of his own meanwhile
// (bcombat_fnc_initiative_offer), and his fire is held.
bcombat_fnc_corner_down = {
	params [["_unit", objNull, [objNull]]];
	!isNull _unit && { (_unit getVariable ["bcombat_corner", createHashMap]) getOrDefault ["down", false] }
};

// A cover hold has begun (bcombat_fnc_cover_hold_begin).
bcombat_fnc_corner_consider = {
	params ["_unit"];
	if (!(call bcombat_fnc_corner_allowed) || { !local _unit }) exitWith {};
	private _hold = [_unit] call bcombat_fnc_cover_hold;
	if (_hold isEqualTo []) exitWith {};
	private _old = _unit getVariable "bcombat_corner";
	if (!isNil "_old") then { [_old, "new hold", false] call bcombat_fnc_corner_end; };
	private _r = createHashMapFromArray [
		["unit", _unit], ["hold", _hold], ["state", "ask"], ["tickAt", time], ["next", time], ["asks", 0], ["askAt", -1e6], ["why", "no threat placed"], ["offer", createHashMap], ["before", []],
		["enemy", objNull], ["for", objNull], ["queue", []], ["current", false], ["testAt", time], ["testFrom", [_unit] call bcombat_fnc_corner_body],
		["seats", 0], ["hide", false], ["down", false], ["open", false], ["guardAt", 0], ["against", []], ["turns", 0], ["dry", 0], ["backAt", time], ["turnAt", 0], ["checkAt", 0], ["pulseAt", 0], ["boundAt", 0], ["viewer", objNull], ["skip", 0], ["reserved", []], ["arrival", expectedDestination _unit], ["stance", false], ["rounds", 0], ["handle", scriptNull], ["fired", -1]
	];
	_unit setVariable ["bcombat_corner", _r];
	// Nobody asks for the routine of a soldier who was deleted while it was silent. It would leave this one without a handler.
	if (bcombat_corners findIf { [_x] call bcombat_fnc_corner_silent } >= 0) then { call bcombat_fnc_corners_restart; };
	bcombat_corners pushBack _r;
	if (bcombat_corner_pfh < 0) then { bcombat_corner_pfh = [bcombat_fnc_corners_tick, 0] call CBA_fnc_addPerFrameHandler; };
};

bcombat_fnc_corner_set = {
	params ["_r", "_state", ["_wait", 0]];
	_r set ["state", _state];
	// Not seated any more, nor about to be again: his stance is no longer the routine's.
	if (_state in ["ask", "watch", "away"]) then { [_r, _r get "unit"] call bcombat_fnc_corner_unkneel; };
	// He looks for another corner, so the last one is free for his squad. An interruption after which he may come back to it is "away".
	if (_state == "ask") then { [_r] call bcombat_fnc_corner_unreserve; };
	_r set ["next", time + _wait];
};

// From here on his fire is held while nobody has him in view, or it is his own again. No feature is switched off for it, because a
// mission could not lock one that is off already, and its lock would go when the routine gave it back. His weapon is kept as it is
// right after a shot, anew in every frame. That stops the next shot and nothing else: he aims, turns and changes magazines, and a
// frame later it is over. About one round in thirty gets through, in bouts of a few men.
bcombat_fnc_corner_hush = {
	params ["_r", "_on"];
	if (!_on) exitWith {
		_r set ["hide", false];
		_r set ["down", false];
	};
	if (_r get "hide") exitWith {};
	_r set ["hide", true];
	_r set ["guardAt", 0];
	[_r, _r get "unit"] call bcombat_fnc_corner_guard;
};

// The one place that holds his fire, in every frame and every state of the routine that would have it held. Whether somebody has him
// in view is asked five times a second, as often as Arma itself moves a soldier far from every player. Then he may fire from where he is.
bcombat_corner_guard_every = 0.2;
bcombat_fnc_corner_guard = {
	params ["_r", "_unit"];
	if (time >= (_r get "guardAt")) then {
		_r set ["guardAt", time + bcombat_corner_guard_every];
		_r set ["open", [_r, _unit] call bcombat_fnc_corner_in_view];
	};
	// A burst of suppressive fire that he has begun is not cut off when the line that let him begin it closes.
	private _down = !(_r get "open") && { time >= (_unit getVariable ["bcombat_lof_suppress_until", 0]) };
	_r set ["down", _down];
	if (_down && { bcombat_corner_hush }) then { _unit call bcombat_fnc_corner_hush_frame; };
};
// The share of the time between two shots that makes this many seconds, for a rifle whose bolt takes longer.
bcombat_corner_hush_seconds = 0.15;
bcombat_corner_hush_shares = createHashMap;
bcombat_fnc_corner_hush_frame = {
	private _muzzle = currentMuzzle _this;
	private _weapon = currentWeapon _this;
	// Two weapons can have a muzzle of the same name.
	private _share = bcombat_corner_hush_shares get [_weapon, _muzzle];
	if (isNil "_share") then {
		private _config = configFile >> "CfgWeapons" >> _weapon;
		if (_muzzle != _weapon) then { _config = _config >> _muzzle; };
		private _times = ((getArray (_config >> "modes")) apply { getNumber (([_config >> _x, _config] select (_x == "this")) >> "reloadTime") }) select { _x > 0 };
		_share = if (_times isEqualTo []) then { 1 } else { (bcombat_corner_hush_seconds / selectMin _times) min 1 };
		bcombat_corner_hush_shares set [[_weapon, _muzzle], _share];
	};
	_this setWeaponReloadingTime [_this, _muzzle, _share];
};

// Kneels him, under bCombat's own stance tag. False if a mission has set his stance.
bcombat_fnc_corner_kneel = {
	params ["_r", "_unit"];
	private _tag = _unit getVariable ["bcombat_stance", ""];
	private _now = toUpperANSI (unitPos _unit);
	if (_now == "MIDDLE" && { _tag == "Middle" }) exitWith { true };
	// Arma can change a weak kneel to Down while the tag still says Middle. A strong Down survives the weak request below.
	if !(_now in ["AUTO", "MIDDLE", toUpperANSI _tag] || { bcombat_dev_body && { _tag == "Middle" } && { _now == "DOWN" } }) exitWith { false };
	_unit setUnitPosWeak "Middle";
	_r set ["stance", true];
	_unit setVariable ["bcombat_stance", "Middle"];
	if (toUpperANSI (unitPos _unit) == "MIDDLE") exitWith { true };
	// Arma keeps the weak request beneath a mission order, even one spelled as bCombat's last own. Withdraw it now.
	[_r, _unit] call bcombat_fnc_corner_unkneel;
	false
};

// The kneel was the routine's, so it ends with it, unless something else has taken the stance over. Beneath a stance that a mission
// has set meanwhile only the weak request and the tag go.
bcombat_fnc_corner_unkneel = {
	params ["_r", "_unit"];
	if !(_r get "stance") exitWith {};
	_r set ["stance", false];
	if (!local _unit || { !alive _unit } || { (_unit getVariable ["bcombat_stance", ""]) != "Middle" }) exitWith {};
	if (toUpperANSI (unitPos _unit) in ["AUTO", "MIDDLE"] && { [_unit] call bcombat_fnc_suppression_is_active }) exitWith {};
	_unit setUnitPosWeak "AUTO";
	_unit setVariable ["bcombat_stance", nil];
};

// His orders while seated: the hold's own STOP, and an engine ATTACK over it.
bcombat_fnc_corner_commands = { ["STOP"] + bcombat_engine_attack_commands };

// A stride does not start on a man whom Arma's ATTACK has begun to walk, so that goes first.
bcombat_fnc_corner_step = {
	params ["_r", "_unit", "_mark", "_offer"];
	[_r, _unit] call bcombat_fnc_corner_keep;
	[_unit, _mark, _offer get "facing", createHashMapFromArray [["commands", call bcombat_fnc_corner_commands], ["boxes", false], ["pose", [_unit] call bcombat_fnc_corner_pose], ["before", _r get "before"]]] call bcombat_fnc_step_start
};

// "Middle" at the rifle stop of his kneel or settled in a lean: a stride can be asked for straight out of it.
bcombat_fnc_corner_pose = {
	params ["_unit"];
	private _pose = [_unit] call bcombat_fnc_step_pose;
	if (_pose == "" && { (toLowerANSI (animationState _unit)) in ["aadjpknlmstpsraswrfldright", "aadjpknlmstpsraswrfldleft"] }) then { _pose = "Middle"; };
	_pose
};

// Brings him out of a lean where he is, within the routine.
bcombat_fnc_corner_unlean = {
	params ["_r", "_unit"];
	if !("lean" in _r) exitWith {};
	private _at = _r deleteAt "lean";
	private _anim = toLowerANSI (animationState _unit);
	if (_anim find "aadjpknl" == 0 || { _anim find "amovpknlmstpsraswrfldnon_aadjpknl" == 0 }) exitWith { _unit playActionNow "PlayerCrouch"; };
	// The transition has not shown yet and the action would let it play, so the kneel's stop replaces it.
	if (_anim == (bcombat_step_stops get "Middle") && { time - _at < 1 }) exitWith { _unit playMoveNow _anim; };
	// He stood up or lay down leaned: that way out is lib/lean.sqf's.
	if (_anim find "aadj" == 0) then {
		_r set ["lean", _at];
		[_r, _unit] call bcombat_fnc_corner_hand_lean;
	};
};

// The routine lets go of a man who leans: the lean becomes one of lib/lean.sqf's, whose exit waits out an animation lock and
// whose guard ends it on another machine. On a body that a mission or Zeus has just taken nothing is played now. That guard looks at
// him within three seconds.
bcombat_fnc_corner_hand_lean = {
	params ["_r", "_unit"];
	if !("lean" in _r) exitWith {};
	private _at = _r deleteAt "lean";
	if (!alive _unit) exitWith {};
	_unit setVariable ["bcombat_lean", [["LeanL", "LeanR"] select (((_r get "offer") get "side") == "R"), _at, clientOwner], true];
	if ([_unit] call bcombat_fnc_body_taken || { !([_unit] call bcombat_fnc_hop_may_brake) } || { !([_unit] call bcombat_fnc_cover_duty_ai) }) exitWith {};
	[_unit, "corner"] call bcombat_fnc_lean_exit;
};

// --- The end ---

// What he is doing for the routine ends where he is, and his fire is given back. The record stays.
bcombat_fnc_corner_break = {
	params ["_r", "_why"];
	private _unit = _r get "unit";
	if (isNull _unit) exitWith {};
	[_unit, _why] call bcombat_fnc_step_stop;
	[_r, _unit] call bcombat_fnc_corner_hand_lean;
	[_r, false] call bcombat_fnc_corner_hush;
	if (bcombat_action_record > 0 && { "act" in _r }) then { [_r, "called off", _why] call bcombat_fnc_corner_act_close; };
};

// _rejoin: his task, if the routine still has one, goes at once and the hold is judged by its own rules. Not where the hold itself is
// being released or another task is taking him.
bcombat_fnc_corner_end = {
	params ["_r", "_why", ["_rejoin", true]];
	if ("result" in _r) exitWith {};
	_r set ["result", _why];
	private _index = bcombat_corners findIf { _x isEqualRef _r };
	if (_index >= 0) then { bcombat_corners deleteAt _index; };
	if (bcombat_corners isEqualTo [] && { bcombat_corner_pfh >= 0 }) then {
		[bcombat_corner_pfh] call CBA_fnc_removePerFrameHandler;
		bcombat_corner_pfh = -1;
	};
	private _unit = _r get "unit";
	[_r] call bcombat_fnc_corner_unreserve;
	if (isNull _unit) exitWith {};
	[_r, _why] call bcombat_fnc_corner_break;
	_r set ["state", "over"];
	_unit setVariable ["bcombat_corner", nil];
	if ((_r get "fired") >= 0) then { _unit removeEventHandler ["Fired", _r get "fired"]; };
	if (bcombat_action_record > 0) then { [_r, _unit, _why] call bcombat_fnc_corner_count; };
	if (bcombat_action_record > 0 && { alive _unit }) then {
		if ((_r get "asks") == 0) then { [_unit, "corner offer", "not looked", _r get "why"] call bcombat_fnc_action_count; };
		if ((_r get "seats") > 0) then { [_unit, "corner end", ["no turn", "turns"] select ((_r get "turns") > 0), _why] call bcombat_fnc_action_count; };
	};
	if (local _unit && { alive _unit }) then {
		if ((_r get "seats") > 0) then {
			[_unit, "corner", "ended", "none", format ["%1, %2 turns", _why, _r get "turns"]] call bcombat_fnc_owner_log;
		};
		[_r, _unit] call bcombat_fnc_corner_unkneel;
	};
	// Last, because it can release the hold.
	[_unit, _r get "handle", false, _rejoin] call bcombat_fnc_task_self_clear;
};

// Everything the routine does runs in one frame handler for all its soldiers, its time limits included. If that has fallen silent, whoever
// looks after the soldier ends the routine here: its task while it moves him, else maintenance. He is given over where he is, and an
// order given meanwhile stands. The soldiers who are left get a new handler. True if it was silent.
bcombat_fnc_corner_silent = {
	params ["_r"];
	!("result" in _r) && {
		time - (_r get "tickAt") > bcombat_corner_silent_margin
			|| { time > ((_r get "hold") select 4) + bcombat_corner_home_seconds + bcombat_corner_silent_margin }
	}
};
bcombat_fnc_corner_rescue = {
	if (canSuspend) exitWith { [bcombat_fnc_corner_rescue, _this] call CBA_fnc_directCall };
	params ["_unit"];
	private _r = _unit getVariable "bcombat_corner";
	if (isNil "_r" || { !([_r] call bcombat_fnc_corner_silent) }) exitWith { false };
	// The end of a routine that never brought him to the corner is not in the log otherwise.
	if ((_r get "seats") == 0) then { [_unit, "corner", "ended", "none", "fell silent"] call bcombat_fnc_owner_log; };
	[_r, "fell silent"] call bcombat_fnc_corner_end;
	if (bcombat_corners isNotEqualTo []) then { call bcombat_fnc_corners_restart; };
	true
};
// A new handler for those who have a routine, with a fresh note for each.
bcombat_fnc_corners_restart = {
	[bcombat_corner_pfh] call CBA_fnc_removePerFrameHandler;
	{ _x set ["tickAt", time]; } forEach bcombat_corners;
	bcombat_corner_pfh = [bcombat_fnc_corners_tick, 0] call CBA_fnc_addPerFrameHandler;
};

// An order, a lock or a grenade came: he is given over where he is. The evasion of a grenade releases the hold as a rule
// (lib/grenade_evade.sqf), and the routine with it. Where the hold is still his afterwards he can be seated again.
bcombat_fnc_corner_give_way = {
	params ["_r", "_why"];
	if (_why != "grenade") exitWith { [_r, _why] call bcombat_fnc_corner_end; };
	[_r, _why] call bcombat_fnc_corner_break;
	[_r, "away", 1] call bcombat_fnc_corner_set;
};

// The soldier's hold is released, or he is lost to this machine (owner_release, on_unit_local).
bcombat_fnc_corner_release = {
	params ["_unit", ["_why", "hold over"]];
	private _r = _unit getVariable "bcombat_corner";
	if (!isNil "_r") then { [_r, _why, false] call bcombat_fnc_corner_end; };
};

// Another task takes him (bcombat_fnc_task_set, after the old task has gone and before the new one takes its snapshots).
// After fire or a throw he is seated again. Any other task leaves the place.
bcombat_fnc_corner_yield = {
	params ["_unit", "_task"];
	private _r = _unit getVariable "bcombat_corner";
	if (isNil "_r" || { _task == "bcombat_fnc_task_corner" }) exitWith {};
	if !(_task in ["bcombat_fnc_task_fire", "bcombat_fnc_task_throw"]) exitWith { [_r, "new task", false] call bcombat_fnc_corner_end; };
	[_r, "new task"] call bcombat_fnc_corner_break;
	if !((_r get "state") in ["ask", "watch"]) then { [_r, "away", 0.5] call bcombat_fnc_corner_set; };
};

// The spot and the place out, for as long as he is there: two men at one corner would step through each other.
bcombat_fnc_corner_reserve = {
	params ["_r", "_unit"];
	[_r] call bcombat_fnc_corner_unreserve;
	_r set ["squad", group _unit];
	private _ttl = (((_r get "hold") select 4) - time) max 0;
	_r set ["reserved", ["anchor", "out"] apply {
		private _all = [_unit, ASLToAGL ((_r get "offer") get _x), _ttl + 10, true] call bcombat_fnc_cover_blacklist_add;
		(_all param [(count _all) - 1, [[]]]) select 0
	}];
};

// Only the claims made here go. The hold's own can be on the same place. They lie with the squad he had when he made them, also once
// he has been deleted or has joined another.
bcombat_fnc_corner_unreserve = {
	params ["_r"];
	private _mine = _r get "reserved";
	private _group = _r getOrDefault ["squad", grpNull];
	if (_mine isEqualTo [] || { isNull _group }) exitWith {};
	_r set ["reserved", []];
	_group setVariable ["bcombat_cover_blacklist", (_group getVariable ["bcombat_cover_blacklist", []]) select {
		private _at = _x select 0;
		(_mine findIf { _x isEqualRef _at }) < 0
	}];
};

// --- Records (lib/action.sqf). Nothing here changes what he does ---

bcombat_fnc_corner_act_open = {
	params ["_r", "_trigger", "_goal", ["_score", "na"], ["_runner", ""], ["_runnerScore", "na"]];
	private _unit = _r get "unit";
	_r set ["act", [_unit, _trigger, _goal, _score, _runner, _runnerScore] call bcombat_fnc_action_open];
	[_unit] call bcombat_fnc_action_request;
};
bcombat_fnc_corner_act_close = {
	params ["_r", "_result", "_why"];
	private _act = _r deleteAt "act";
	private _open = (_r get "unit") getVariable "bcombat_action";
	// The record can have been closed already: by his death, a change of machine or the end of the recording.
	if (!isNil "_open" && { _open isEqualRef _act }) then { [_act, _result, _why] call bcombat_fnc_action_end; };
};
bcombat_fnc_corner_act_leg = {
	params ["_r", "_method", ["_note", ""]];
	if (bcombat_action_record > 0 && { "act" in _r }) then { [_r get "unit", _method, _note] call bcombat_fnc_action_leg; };
};

// How far a hold got with a corner, one count at its end: "not looked" for one, "no corner" found, "not seated" at the one found, "no turn"
// taken, or "turns". With it goes what was said most often at the last of these, or for "turns" the end itself.
// While action records are on, each answer is noted for that.
bcombat_fnc_corner_noted = {
	params ["_r", "_stage", "_why"];
	if (bcombat_action_record == 0) exitWith {};
	private _said = (_r getOrDefault ["said", createHashMap, true]) getOrDefault [_stage, createHashMap, true];
	_said set [_why, (_said getOrDefault [_why, 0]) + 1];
};
bcombat_fnc_corner_count = {
	params ["_r", "_unit", "_why"];
	private _all = _r getOrDefault ["said", createHashMap];
	private _stage = switch (true) do {
		case ((_r get "turns") > 0): { "turns" };
		case ((_r get "seats") > 0): { "no turn" };
		case (count (_r get "offer") > 0): { "not seated" };
		case ("no corner" in _all): { "no corner" };
		default { "not looked" };
	};
	private _said = _all getOrDefault [_stage, createHashMap];
	if (_stage != "turns" && { count _said > 0 }) then {
		private _most = selectMax (values _said);
		_why = (keys _said) select ((keys _said) findIf { (_said get _x) == _most });
	};
	[_unit, "corner hold", _stage, _why] call bcombat_fnc_action_count;
};

// Why he may not go there, or come out once seated, once for as long as it stays the same.
bcombat_fnc_corner_note_barred = {
	params ["_r", "_unit", "_barred", ["_trigger", "corner turn"]];
	[_r, ["no turn", "not seated"] select (_trigger == "corner seat"), _barred] call bcombat_fnc_corner_noted;
	if (_barred == (_r get "why")) exitWith {};
	_r set ["why", _barred];
	if (bcombat_action_record > 0) then { [_unit, _trigger, "not looked", _barred] call bcombat_fnc_action_count; };
};

// --- When to take a turn ---

// The options of a man seated behind a corner, on the scale of the voluntary look (bcombat_fnc_opening_choice): staying down
// against a lean or a step out. _seen is the age of his own sighting, -1 for a report. A pure function.
// Two things differ from a rise. A rise gives up the recovery for good, a turn only for the part of the time he is out. And he
// comes out to look over a sector, not to shoot at a point, so an old sighting loses a quarter of its worth and not all.
// _late: seconds he would be out before Arma looks for this enemy, for a step and a lean. He shows himself that much longer.
// Beyond bcombat_corner_look he goes back before that, and sees the enemy only if he moves or fires meanwhile, so what the turn
// is worth goes down to bcombat_corner_blind_share of it.
// _worth: of a turn's gain, 1 against an enemy, less for a look at a lane where nobody may be (lib/corner_watch.sqf).
bcombat_corner_out_share = 0.45;
bcombat_corner_age_share = 0.25;
bcombat_corner_look = 5;
bcombat_corner_blind_share = 0.6;
bcombat_fnc_corner_choice = {
	params ["_level", "_bold", "_seen", "_dry", "_side", "_lean", ["_late", [0, 0]], ["_worth", 1]];
	private _recover = _level * (0.4 - 0.2 * _bold);
	private _options = [["wait", 2 + _recover]];
	private _age = ([_seen, 15] select (_seen < 0)) min bcombat_initiative_memory_seconds;
	{
		(bcombat_corner_worth get (_x + " " + _side)) params ["", "_cells", "_share"];
		private _wait = _late select (_x == "lean");
		if (_wait > bcombat_corner_look) then { _share = _share * bcombat_corner_blind_share; _wait = 0; };
		_options pushBack [_x, _worth * bcombat_cover_fight_engage_bonus * _share * (1 - bcombat_corner_age_share * _age / bcombat_initiative_memory_seconds)
			- 3 - 0.2 * _cells * (1 + _wait / 3) - 2 * _dry + _recover * (1 - bcombat_corner_out_share)];
	} forEach (["step", "lean"] select [0, [1, 2] select _lean]);
	[([_options] call bcombat_fnc_utility_best) select 0, _options]
};

// Why he may not be seated or come out now, "" if he may. The permissions are those of every look from a hold. He may
// look at another enemy than the one Arma gave him while he does not see that one, as in a blind look.
bcombat_fnc_corner_barred = {
	params ["_r", "_unit", "_enemy"];
	private _given = [assignedTarget _unit, getAttackTarget _unit] select { !isNull _x && { _x != _enemy } };
	private _blind = bcombat_corner_ask_squad && { _given isNotEqualTo [] } && { !([_unit, _given] call bcombat_fnc_blind_in_view_of_his) };
	private _may = if (_r call bcombat_fnc_corner_is_watch) then { [_unit] call bcombat_fnc_corner_watch_permitted } else { [_unit, _enemy, _blind] call bcombat_fnc_may_look_at };
	if !([_unit] call bcombat_fnc_raise_in_cover_free && { _may }) exitWith { "not permitted" };
	if ((_unit getVariable ["bcombat_lean", []]) isNotEqualTo []) exitWith { "leaning" };
	// A hold without a leader has a speed limit and a review of its own, which would run beside the steps.
	if ([_unit] call bcombat_fnc_cover_locked) exitWith { "no leader" };
	if (([_unit] call bcombat_fnc_step_cap) >= 0) exitWith { "speed cap" };
	if (time < (_unit getVariable ["bcombat_lof_suppress_until", 0])) exitWith { "laying down fire" };
	if (bcombat_corner_pulse && { [_unit] call bcombat_fnc_in_engine_attack } && { !([_unit] call bcombat_fnc_corner_may_pulse) }) exitWith { "attack" };
	if !([_unit, _r get "offer"] call bcombat_fnc_corner_in_bounds) exitWith { "out of bounds" };
	[_unit, call bcombat_fnc_corner_commands] call bcombat_fnc_step_locked
};

bcombat_fnc_corner_turn_barred = {
	params ["_r", "_unit", "_threat", ["_seated", true]];
	_threat params ["_enemy", "_point"];
	private _offer = _r get "offer";
	private _walk = if (_seated) then { 0 } else { (_unit distance2D (_offer get "anchor")) call bcombat_fnc_corner_walk };
	private _barred = [_r, _unit, _enemy] call bcombat_fnc_corner_barred;
	switch (true) do {
		case (_barred != ""): { _barred };
		case (((_r get "hold") select 4) - time < bcombat_corner_time_left + _walk): { "hold nearly over" };
		case ((getSuppression _unit) > (bcombat_corner_suppressed select 1)): { "suppressed" };
		case ([_unit] call bcombat_fnc_fire_locked_by_mission || { _unit getVariable ["bcombat_lof_blocked", false] }): { "fire locked" };
		case (!canFire _unit || { (_unit ammo (currentWeapon _unit)) <= 0 }): { "no rounds" };
		case (_seated && { ([_unit] call bcombat_fnc_step_pose) != "Middle" }): { "pose" };
		case !([_offer get "out", _point, _unit] call bcombat_fnc_corner_line_open): { "no line" };
		case !([_unit, _point, false, _enemy, _offer get "out"] call bcombat_fnc_is_lof_clear): { "friend in the line" };
		case (_r call bcombat_fnc_corner_is_watch): { [_r, _unit] call bcombat_fnc_corner_watch_barred };
		default { "" };
	}
};

// --- The task ---
// A shell: it gives the routine the soldier's one task while it moves him. The work is done frame by frame below.
bcombat_fnc_task_corner = {
	params ["_unit"];
	private _handle = _thisScript;
	waitUntil {
		sleep 0.1;
		[_unit] call bcombat_fnc_corner_rescue || { !([_unit] call bcombat_fnc_corner_acting) } || { ((_unit getVariable ["bcombat_task", []]) param [0, scriptNull]) isNotEqualTo _handle }
	};
	[_unit, _handle] call bcombat_fnc_task_self_clear;
};

// Preempted or cleared while it moved him: he is given over where he stands.
bcombat_fnc_task_corner_cleanup = {
	params ["_unit", ["_task", []], ["_preempted", false], ["_reason", "interrupted"]];
	private _r = _unit getVariable "bcombat_corner";
	if (isNil "_r" || { !([_unit] call bcombat_fnc_corner_acting) }) exitWith {};
	[_r, _reason] call bcombat_fnc_corner_break;
	[_r, "away", 0.5] call bcombat_fnc_corner_set;
};
bcombat_task_registry set ["bcombat_fnc_task_corner", [bcombat_fnc_task_corner, bcombat_fnc_task_corner_cleanup]];

// Takes the task. False if something else has him.
bcombat_fnc_corner_take = {
	params ["_r", "_unit", "_what"];
	if !([_unit, "bcombat_fnc_task_corner", bcombat_task_prio_corner, [_what]] call bcombat_fnc_task_set) exitWith { false };
	_r set ["handle", (_unit getVariable "bcombat_task") select 0];
	true
};

// The work is done: the task goes at once, and with it the hold is judged by its own rules (bcombat_fnc_task_rejoin). Last
// in every branch, because that can end the routine.
bcombat_fnc_corner_give = {
	params ["_r", "_unit"];
	[_unit, _r get "handle"] call bcombat_fnc_task_self_clear;
};

// --- Frame by frame ---

bcombat_fnc_corners_tick = {
	{ _x call bcombat_fnc_corner_tick; } forEach ([] + bcombat_corners);
};

// Whether the routine may go on at all, asked in every frame before anything it does. True if that was the end of it, or of this
// turn. A man who is out by a word that no longer holds goes home first where that is still his own affair. That is his last turn:
// "last" says why, his fire is his own from then on, and the routine ends with the way home, however that goes.
// Where his waypoint lets him be is asked five times a second. If not at his place behind the corner any more, he stays where he is.
bcombat_corner_bounds_every = 0.2;
bcombat_fnc_corner_judge = {
	params ["_r", "_unit", "_state"];
	private _late = time - ((_r get "hold") select 4);
	// What is left of a hold past its cap belongs to the hold's own review, not to the routine.
	if (_late >= ([0, bcombat_corner_home_seconds] select (_state in ["out", "look", "fire", "back", "fix"]))) exitWith { [_r, "hold at its cap"] call bcombat_fnc_corner_end; true };
	if !([_unit] call bcombat_fnc_corner_seated) exitWith { false };
	private _why = [_unit, call bcombat_fnc_corner_commands] call bcombat_fnc_step_locked;
	private _checkKneel = false;
	if (_why == "") then {
		private _stance = toUpperANSI (unitPos _unit);
		_why = switch (true) do {
			case (!bcombat_allow_cover || { !bcombat_allow_initiative }): { "switched off" };
			case (!local group _unit): { "squad elsewhere" };
			case ([_unit] call bcombat_fnc_is_player_led && { !([_unit] call bcombat_fnc_player_hold_free)
				|| { !([_unit, _r get "enemy"] call bcombat_fnc_player_target_free) } }): { "player led" };
			case (behaviour _unit != "COMBAT"): { "not in combat" };
			case (!(_unit checkAIFeature "COVER")): { "COVER lock" };
			// Before his kneel a stance of bCombat's own may still stand.
			case (!(_stance in ["AUTO", "MIDDLE"]) && { _state != "wait" || { _stance != toUpperANSI (_unit getVariable ["bcombat_stance", ""]) } }): {
				if (!bcombat_dev_body) exitWith { "mission stance" };
				_checkKneel = true;
				""
			};
			default { "" };
		};
	};
	private _confined = false;
	if (_why == "" && { time >= (_r get "boundAt") }) then {
		_r set ["boundAt", time + bcombat_corner_bounds_every];
		private _offer = _r get "offer";
		if !([_unit, ASLToAGL (_offer get "anchor")] call bcombat_fnc_can_move_to_cover) then { _why = "out of bounds"; };
		_confined = _state in ["out", "look", "fire"] && { !([_unit, ASLToAGL (_offer get "out")] call bcombat_fnc_can_move_to_cover) };
	};
	if (_why == "" && { "foreign" in _r }) then { _why = "order under attack"; };
	// Only after the movement checks. The stance resolver itself asks for Middle while seated.
	if (_why == "" && { _checkKneel } && { !([_r, _unit] call bcombat_fnc_corner_kneel) }) then { _why = "mission stance"; };
	if (_why != "") exitWith { [_r, _why] call bcombat_fnc_corner_give_way; true };
	if ("last" in _r) exitWith { false };
	_why = switch (true) do {
		case (_confined): { "out of bounds" };
		case (!([_unit] call bcombat_fnc_may_open_fire) || { [_unit] call bcombat_fnc_fire_locked_by_mission }): { "hold fire" };
		case ([_unit, ["TARGET", "AUTOTARGET"]] call bcombat_fnc_feature_locked): { "target lock" };
		default { "" };
	};
	if (_why == "") exitWith { false };
	if !(_state in ["out", "look", "fire", "back", "fix"]) exitWith { [_r, _why] call bcombat_fnc_corner_end; true };
	_r set ["last", _why];
	if (_state in ["back", "fix"]) exitWith { [_r, false] call bcombat_fnc_corner_hush; false };
	[_r, _unit, _why] call bcombat_fnc_corner_back;
	true
};

bcombat_fnc_corner_tick = {
	private _r = _this;
	if ("result" in _r) exitWith {};
	_r set ["tickAt", time];
	private _unit = _r get "unit";
	if (isNull _unit || { !alive _unit } || { !local _unit }) exitWith { [_r, "lost"] call bcombat_fnc_corner_end; };
	// The step has a handler of its own.
	if ("step" in _r && { [_unit] call bcombat_fnc_step_active } && { [_r get "step"] call bcombat_fnc_step_silent }) then { [_unit] call bcombat_fnc_step_lost; };
	if !(call bcombat_fnc_corner_allowed) exitWith { [_r, "switched off"] call bcombat_fnc_corner_end; };
	private _state = _r get "state";
	if ([_r, _unit, _state] call bcombat_fnc_corner_judge) exitWith {};
	if (_r get "hide") then { [_r, _unit] call bcombat_fnc_corner_guard; };
	if (time < (_r get "next")) exitWith {};
	if !(([_unit] call bcombat_fnc_cover_hold) isEqualRef (_r get "hold")) exitWith { [_r, "hold over"] call bcombat_fnc_corner_end; };
	[_r, _unit] call bcombat_fnc_corner_sight;
	if ([_unit] call bcombat_fnc_step_active) then { [_r, _unit] call bcombat_fnc_corner_keep; };
	if (_state in ["wait", "seat", "hold", "out", "look", "fire", "back", "fix"] && { [_unit, _r get "before"] call bcombat_fnc_step_sent }) exitWith { [_r, "sent"] call bcombat_fnc_corner_give_way; };
	switch (_state) do {
		case "ask": { [_r, _unit] call bcombat_fnc_corner_tick_ask; };
		case "watch": { [_r, _unit] call bcombat_fnc_corner_tick_watch; };
		case "wait": { [_r, _unit] call bcombat_fnc_corner_tick_wait; };
		case "seat": { [_r, _unit] call bcombat_fnc_corner_tick_seat; };
		case "hold": { [_r, _unit] call bcombat_fnc_corner_tick_hold; };
		case "out"; case "fire": { [_r, _unit, _state == "fire"] call bcombat_fnc_corner_tick_out; };
		case "look": { [_r, _unit] call bcombat_fnc_corner_tick_look; };
		case "back": { [_r, _unit] call bcombat_fnc_corner_tick_back; };
		case "fix": { [_r, _unit] call bcombat_fnc_corner_tick_fix; };
		case "away": { [_r, _unit] call bcombat_fnc_corner_tick_away; };
	};
};

// A sweep has found none.
bcombat_fnc_corner_none = {
	params ["_r", "_unit", "_why"];
	[_r, "no corner", _why] call bcombat_fnc_corner_noted;
	_r set ["why", _why];
	_r set ["next", (_r get "askAt") + bcombat_corner_ask_every];
	if (bcombat_action_record > 0) then { [_unit, "corner offer", "nothing eligible", _why] call bcombat_fnc_action_count; };
};

bcombat_fnc_corner_tick_ask = {
	params ["_r", "_unit"];
	_r set ["next", time + 1];
	private _queue = _r get "queue";
	private _lanes = _r getOrDefault ["lanes", []];
	if ((_r get "asks") >= bcombat_corner_asks && { _queue isEqualTo [] } && { _lanes isEqualTo [] }) exitWith { [_r, "no corner"] call bcombat_fnc_corner_end; };
	if ([_unit] call bcombat_fnc_has_task || { !([_unit] call bcombat_fnc_cover_at_hold) }) exitWith {
		[_r, "not looked", "busy or not at his cover"] call bcombat_fnc_corner_noted;
		_r set ["next", time + 0.3];
	};
	// No search for a man who could not go there. A man on his last step to the cover may look round already.
	if (!([_unit, true] call bcombat_fnc_raise_in_cover_free) || { !([_unit] call bcombat_fnc_is_in_detail_range) }) exitWith {
		[_r, "not looked", "not permitted"] call bcombat_fnc_corner_noted;
		// The first look must not come late: Arma's ATTACK walks him off within a second or two.
		if ((_r get "asks") == 0) then { _r set ["why", "not permitted"]; _r set ["next", time + 0.2]; };
	};
	// After the first time only while he has nothing to shoot at.
	if ((_r get "asks") > 0 && { _queue isEqualTo [] } && { time - (_unit getVariable ["bcombat_fire_time", -1e6]) < 3 }) exitWith {};
	// One frame places the enemies and drops those no corner could show him, each of the next ones looks for a corner against one of
	// them, up to two hundred rays: one soldier a frame on a machine for either.
	if (bcombat_corner_frame == diag_frameNo) exitWith { _r set ["next", time]; };
	if (_queue isEqualTo [] && { _lanes isNotEqualTo [] }) exitWith {
		bcombat_corner_frame = diag_frameNo;
		[_r, _unit] call bcombat_fnc_corner_tick_lane;
	};
	if (_queue isEqualTo []) exitWith {
		bcombat_corner_frame = diag_frameNo;
		_queue = [_unit, _r get "hold"] call bcombat_fnc_corner_asks;
		if (_queue isEqualTo []) exitWith {
			[_r, "not looked", "no threat placed"] call bcombat_fnc_corner_noted;
			if ((_r get "asks") == 0) then { _r set ["why", "no threat placed"]; };
			[_r, _unit] call bcombat_fnc_corner_lanes_ask;
		};
		private _foot = getPosASL _unit;
		private _placed = count _queue;
		_queue = _queue select { [_unit, _foot, _x select 1] call bcombat_fnc_corner_hope };
		_r set ["lineless", count _queue < _placed];
		_queue = _queue select [0, bcombat_corner_ask_most];
		// A sweep without a look costs little: it does not count, and the next one comes sooner.
		if (_queue isEqualTo []) exitWith {
			[_r, _unit, "no line past the edge"] call bcombat_fnc_corner_none;
			_r set ["next", time + bcombat_corner_ask_again];
			[_r, _unit] call bcombat_fnc_corner_lanes_ask;
		};
		{ _r set _x; } forEach [["queue", _queue], ["asks", (_r get "asks") + 1], ["askAt", time], ["next", time]];
	};
	bcombat_corner_frame = diag_frameNo;
	private _threat = _queue deleteAt 0;
	([_unit, getPosASL _unit, _threat select 1] call bcombat_fnc_corner_offer) params ["_offer", "_why"];
	[{ format ["corner unit=%1 enemy=%2 offer=%3", _unit, _threat select 0, [_why, _offer] select (_why == "")] }, 30] call bcombat_fnc_debug;
	if (_why != "") exitWith {
		if (_why != "no line past the edge") then {
			private _bearing = _unit getDir (_threat select 1);
			_queue = _queue select { abs ([_unit getDir (_x select 1), _bearing] call bcombat_fnc_step_angle) >= bcombat_corner_ask_apart };
			_r set ["queue", _queue];
		} else {
			_r set ["lineless", true];
		};
		if (_queue isNotEqualTo []) exitWith { _r set ["next", time]; };
		[_r, _unit, _why] call bcombat_fnc_corner_none;
		// A house stands before them: perhaps there is a lane to watch.
		if (_r get "lineless") then { [_r, _unit] call bcombat_fnc_corner_lanes_ask; };
	};
	_r set ["queue", []];
	_r set ["kind", "fight"];
	_r deleteAt "laneAt";
	_r set ["for", _threat select 0];
	[_r, _unit, _threat select 0] call bcombat_fnc_corner_face;
	[_r] call bcombat_fnc_corner_unreserve;
	_r set ["offer", _offer];
	_r set ["why", ""];
	if (bcombat_action_record > 0) then { [_unit, "corner offer", "won"] call bcombat_fnc_action_count; };
	[_r, "watch"] call bcombat_fnc_corner_set;
};

// What the corner he knows is worth to him now, as an option beside others: [why not or "", lean or step, its score, the score of
// staying down], on the scale of the initiative (bcombat_fnc_initiative_try). Gives no command and claims nothing, so that another
// comparison can ask it, and commit to it with bcombat_fnc_corner_go. The score is that of a turn at once, the walk included.
// _threat: the enemy it is about, [enemy, ASL at aim height, seconds since he was seen or -1], if the caller knows better than he.
bcombat_fnc_corner_bid = {
	params ["_r", "_unit", ["_threat", []]];
	private _none = { [_this, "", 0, 0] };
	if (_threat isEqualTo []) then { _threat = ([_r, _unit] call bcombat_fnc_corner_about) param [0, []]; };
	if (_threat isEqualTo []) exitWith { "no threat placed" call _none };
	_threat params ["_enemy", "_point", "_seen"];
	private _offer = _r get "offer";
	[_r, _unit, _enemy] call bcombat_fnc_corner_face;
	if !([_offer get "anchor", _point, _unit] call bcombat_fnc_corner_covered) exitWith { "not covered" call _none };
	// He fights from where he is.
	if (time - (_unit getVariable ["bcombat_fire_time", -1e6]) < 3) exitWith { "firing" call _none };
	// A mission has sent him somewhere by a moveTo since his hold began, which leaves his STOP as it is.
	if ([_unit, _r get "arrival"] call bcombat_fnc_step_sent) exitWith { "sent" call _none };
	private _barred = [_r, _unit, _threat, false] call bcombat_fnc_corner_turn_barred;
	if (_barred != "") exitWith { _barred call _none };
	if !([_unit, _offer] call bcombat_fnc_corner_free) exitWith { "taken" call _none };
	([_r, _unit, _point, _seen] call bcombat_fnc_corner_weigh) params ["", "_options"];
	([_options select [1]] call bcombat_fnc_utility_best) params ["_method", "_score"];
	private _stay = _options select 0 select 1;
	if (_score > _stay && { [_unit, _offer get "anchor", getPosASL _unit, _enemy] call bcombat_fnc_corner_opens }) exitWith { "in view of another" call _none };
	["", _method, _score, _stay]
};

// May he be sent to his corner now, whatever it is worth?
bcombat_fnc_corner_watching = {
	params ["_r", "_unit"];
	(_r get "state") == "watch" && { (_r get "seats") < 6 } && { time < ((_r get "hold") select 4) }
		&& { !([_unit] call bcombat_fnc_has_task) } && { !([_unit] call bcombat_fnc_grenade_evading) }
		&& { [_unit] call bcombat_fnc_cover_at_hold } && { [_unit] call bcombat_fnc_cover_owns_stop }
		&& { [_unit] call bcombat_fnc_is_in_detail_range }
};

// He knows a corner a few steps off. He goes there when he would come out at once, by the same comparison as when seated. A holder
// without a view has one comparison for all that he can do (lib/blind_hold.sqf). Then the corner is
// an option of it, and is not taken here: once it is worth the going, the comparison is asked for without waiting for the next sweep.
bcombat_fnc_corner_tick_watch = {
	params ["_r", "_unit"];
	_r set ["next", time + 0.5];
	if ((_r get "seats") >= 6) exitWith { [_r, "seated often enough"] call bcombat_fnc_corner_end; };
	if !([_r, _unit] call bcombat_fnc_corner_watching) exitWith { [_r, "not seated", "busy or not at his cover"] call bcombat_fnc_corner_noted; };
	([_r, _unit] call bcombat_fnc_corner_bid) params ["_why", "", "_score", "_stay"];
	if (_why != "") exitWith {
		[_r, _unit, _why, "corner seat"] call bcombat_fnc_corner_note_barred;
		if (_why == "in view of another") then { _r set ["next", time + 2]; };
		if (_why == "no threat placed" && { _r call bcombat_fnc_corner_is_watch }) exitWith { [_r, _unit, "sighting too old"] call bcombat_fnc_corner_watch_over; };
		if (_why == "not covered") then { [_r, "ask", 0 max ((_r get "askAt") + bcombat_corner_ask_every - time)] call bcombat_fnc_corner_set; };
	};
	if (_score <= _stay) exitWith {
		[_r, "not seated", "waiting is better"] call bcombat_fnc_corner_noted;
		_r set ["next", time + 1];
		if (bcombat_action_record > 0) then { [_unit, "corner seat", "lost", "wait"] call bcombat_fnc_action_count; };
	};
	if (call bcombat_fnc_blind_allowed && { count ([_unit] call bcombat_fnc_blind_situation) > 0 }) exitWith {
		[_r, "not seated", "compared with the rest"] call bcombat_fnc_corner_noted;
		_r set ["next", time + 2];
		[_unit, _unit findNearestEnemy _unit, true, false, true] call bcombat_fnc_initiative_try;
	};
	[_r, _unit] call bcombat_fnc_corner_go;
};

// The corner as an option in the comparison of a blind holder (bcombat_blind_offers), at the score of a turn there.
bcombat_fnc_corner_blind_offer = {
	params ["_s", "_blind"];
	private _unit = _s get "unit";
	private _r = _unit getVariable "bcombat_corner";
	if (isNil "_r" || { !([_r, _unit] call bcombat_fnc_corner_watching) }) exitWith {};
	([_r, _unit] call bcombat_fnc_corner_bid) params ["_why", "", "_score", "_stay"];
	if (_why != "" || { _score <= _stay }) exitWith {};
	// The score counts what is left of his recovery while he is out. Once he is calm enough to leave, the comparison pays
	// nothing for that ("recover" is 0), so it must not pay the corner for it either.
	if (bcombat_dev_body && { [_unit, _blind get "hold"] call bcombat_fnc_blind_may_leave }) then {
		_score = _score - (_unit getVariable ["bcombat_suppression_level", 0]) * (0.4 - 0.2 * ([_unit] call bcombat_fnc_initiative_disposition)) * (1 - bcombat_corner_out_share);
	};
	(_s get "options") pushBack ["corner", _score, _r, bcombat_fnc_corner_blind_commit];
};
bcombat_fnc_corner_blind_commit = {
	params ["_s", "_chosen"];
	[_chosen select 2, _s get "unit"] call bcombat_fnc_corner_go;
	"corner"
};
bcombat_blind_offers pushBack bcombat_fnc_corner_blind_offer;

bcombat_fnc_corner_go = {
	params ["_r", "_unit"];
	if (bcombat_action_record > 0) then { [_unit, "corner seat", "won"] call bcombat_fnc_action_count; };
	[_r, _unit] call bcombat_fnc_corner_reserve;
	_r set ["why", ""];
	_r set ["since", time];
	_r set ["before", expectedDestination _unit];
	[_r, "wait"] call bcombat_fnc_corner_set;
};

// The comparison for him as he is: [method or "wait", options].
bcombat_fnc_corner_weigh = {
	params ["_r", "_unit", "_point", "_seen"];
	private _offer = _r get "offer";
	// For a lane an old sighting is worth nearly as much as a new one: it loses a twelfth at 30 s, where a turn loses a quarter.
	private _watch = _r call bcombat_fnc_corner_is_watch;
	if (_watch) then { _seen = _seen / 3; };
	[_unit getVariable ["bcombat_suppression_level", 0], [_unit] call bcombat_fnc_initiative_disposition, _seen, _r get "dry", _offer get "side", _offer get "lean",
		["step", "lean"] apply { [_r, _unit, _point, _x] call bcombat_fnc_corner_due }, [1, bcombat_corner_look_worth] select _watch] call bcombat_fnc_corner_choice
};

bcombat_fnc_corner_tick_wait = {
	params ["_r", "_unit"];
	_r set ["next", time + 0.1];
	if (time - (_r get "since") > 5) exitWith {
		[_r] call bcombat_fnc_corner_unreserve;
		[_r, "watch", 2] call bcombat_fnc_corner_set;
	};
	if ([_unit] call bcombat_fnc_has_task || { [_unit] call bcombat_fnc_grenade_evading }) exitWith {};
	if !([_r, _unit] call bcombat_fnc_corner_kneel) exitWith { [_r, "mission stance"] call bcombat_fnc_corner_end; };
	private _threat = ([_r, _unit] call bcombat_fnc_corner_about) param [0, []];
	private _barred = if (_threat isEqualTo []) then { "no threat placed" } else { [_r, _unit, _threat select 0] call bcombat_fnc_corner_barred };
	if (_barred == "" && { (getSuppression _unit) > (bcombat_corner_suppressed select 0) }) then { _barred = "suppressed"; };
	if (_barred == "" && { ([_unit] call bcombat_fnc_step_pose) != "Middle" }) then { _barred = "pose"; };
	if (_barred != "") exitWith {
		[_r, "not seated", _barred] call bcombat_fnc_corner_noted;
		_r set ["why", _barred];
	};
	if !([_r, _unit, "seat"] call bcombat_fnc_corner_take) exitWith {};
	private _offer = _r get "offer";
	_r set ["seats", (_r get "seats") + 1];
	if (bcombat_action_record > 0) then { [_r, "corner seat", _offer get "anchor"] call bcombat_fnc_corner_act_open; };
	if ((_r get "fired") < 0) then {
		_r set ["fired", _unit addEventHandler ["Fired", {
			private _r = (_this select 0) getVariable "bcombat_corner";
			if (isNil "_r" || { !((_r get "state") in ["out", "look", "fire", "back"]) }) exitWith {};
			_r set ["rounds", (_r get "rounds") + 1];
			if ((_r get "rounds") == 1) then { [_r, "first round"] call bcombat_fnc_corner_act_leg; };
		}]];
	};
	_r set ["step", [_r, _unit, _offer get "anchor", _offer] call bcombat_fnc_corner_step];
	[_r, "step"] call bcombat_fnc_corner_act_leg;
	[_r, "seat"] call bcombat_fnc_corner_set;
	[_r, true] call bcombat_fnc_corner_hush;
};

bcombat_fnc_corner_tick_seat = {
	params ["_r", "_unit"];
	private _result = (_r get "step") get "result";
	if (_result == "") exitWith {};
	if !(_result in ["arrived", "there"]) exitWith {
		[_r, "not seated: " + _result] call bcombat_fnc_corner_break;
		_r set ["why", _result];
		[_r, "ask", bcombat_corner_ask_every] call bcombat_fnc_corner_set;
		[_r, _unit] call bcombat_fnc_corner_give;
	};
	private _offer = _r get "offer";
	private _off = _unit distance2D (_offer get "anchor");
	if (bcombat_action_record > 0 && { "act" in _r }) then { [_r, "arrived", format ["%1 m off", _off toFixed 2]] call bcombat_fnc_corner_act_close; };
	if ((_r get "seats") == 1) then {
		[_unit, "corner", "seated", "none", format ["%1, open to the %2", ["step only", "lean or step"] select (_offer get "lean"), ["left", "right"] select ((_offer get "side") == "R")]] call bcombat_fnc_owner_log;
	};
	_r set ["backAt", time];
	_r set ["checkAt", time];
	// He came to take a turn.
	_r set ["turnAt", time];
	[_r, "hold"] call bcombat_fnc_corner_set;
	[_r, _unit] call bcombat_fnc_corner_give;
};

// Seconds he stays down before the next turn. Never quite the same, so that nobody can count on it.
bcombat_fnc_corner_pause = {
	params ["_unit"];
	bcombat_corner_rest params ["_bold", "_cautious"];
	(linearConversion [0, 1, [_unit] call bcombat_fnc_initiative_disposition, _cautious, _bold]) * (0.7 + random 0.6)
};

// May an engine ATTACK be taken off him? By the rules under which a cover move may (bcombat_fnc_can_interrupt_attack), but for what
// that move has borrowed.
bcombat_fnc_corner_may_pulse = {
	params ["_unit"];
	private _leader = leader _unit;
	private _waypoint = group _unit call bcombat_fnc_group_get_waypoint;
	local group _unit && { [_unit] call bcombat_fnc_is_ai_unit } && { !([_unit] call bcombat_fnc_is_player_led) }
		&& { alive _leader && { local _leader } && { [_leader] call bcombat_fnc_cover_duty_ai } }
		&& { _unit == _leader || { bcombat_cover_mode == 1 } }
		&& { bcombat_allow_cover } && { behaviour _unit == "COMBAT" } && { [_unit] call bcombat_fnc_may_open_fire }
		&& { _waypoint select 3 || { (_waypoint select 2) in ["MOVE", "SAD", "DESTROY"] } }
		&& { !([_unit, ["COVER", "AUTOCOMBAT", "SUPPRESSION", "FIREWEAPON", "TARGET", "AUTOTARGET"]] call bcombat_fnc_feature_locked) }
		&& { ([_unit] call bcombat_fnc_step_cap) < 0 }
		&& { [_unit] call bcombat_fnc_is_in_detail_range } && { !([_unit] call bcombat_fnc_grenade_evading) }
};

// Takes an engine ATTACK off his STOP, twice a second at most, as long as the STOP is the hold's own. If something else than that STOP
// comes up from under the ATTACK it is somebody's order, and the routine gives way to it ("foreign").
bcombat_fnc_corner_keep = {
	params ["_r", "_unit"];
	if (!bcombat_corner_pulse || { !([_unit] call bcombat_fnc_in_engine_attack) } || { time - (_r get "pulseAt") < 0.5 }
		|| { !([_unit] call bcombat_fnc_cover_owns_stop) } || { !([_unit] call bcombat_fnc_cover_at_hold) } || { time >= ((_r get "hold") select 4) }
		|| { !([_unit] call bcombat_fnc_corner_may_pulse) }) exitWith {};
	_r set ["pulseAt", time];
	_r set ["pulses", (_r getOrDefault ["pulses", 0]) + 1];
	private _below = [_unit] call bcombat_fnc_attack_pulse;
	if !(_below in (call bcombat_fnc_corner_commands)) then { _r set ["foreign", _below]; };
};

bcombat_fnc_corner_tick_hold = {
	params ["_r", "_unit"];
	_r set ["next", time + 0.2];
	if !([_unit] call bcombat_fnc_cover_at_hold && { [_unit] call bcombat_fnc_cover_owns_stop }) exitWith { [_r, "left position"] call bcombat_fnc_corner_end; };
	if !([_unit] call bcombat_fnc_is_in_detail_range) exitWith { [_r, "far from players"] call bcombat_fnc_corner_end; };
	[_r, _unit] call bcombat_fnc_corner_keep;
	if ("foreign" in _r) exitWith {};
	if !([_r, _unit] call bcombat_fnc_corner_kneel) exitWith { [_r, "mission stance"] call bcombat_fnc_corner_end; };
	if ([_unit] call bcombat_fnc_has_task) exitWith {};
	private _threat = ([_r, _unit] call bcombat_fnc_corner_about) param [0, []];
	_r set ["against", _threat];
	if (_threat isEqualTo [] && { _r call bcombat_fnc_corner_is_watch }) exitWith { [_r, _unit, "sighting too old"] call bcombat_fnc_corner_watch_over; };
	if (_threat isEqualTo []) exitWith {
		if (time >= (_r get "turnAt")) then { [_r, _unit, "no threat placed"] call bcombat_fnc_corner_note_barred; };
	};
	_threat params ["_enemy", "_point", "_seen"];
	private _offer = _r get "offer";
	[_r, _unit, _enemy] call bcombat_fnc_corner_face;
	// The enemy has come round, or the soldier fights another: he looks for a corner anew. That he counts as seeing the enemy is
	// no sign of it.
	if (time >= (_r get "checkAt")) then {
		_r set ["checkAt", time + 1];
		if !([_offer get "anchor", _point, _unit] call bcombat_fnc_corner_covered) then {
			_r set ["why", "not covered"];
			[_r, false] call bcombat_fnc_corner_hush;
			[_r, "ask", 0 max ((_r get "askAt") + bcombat_corner_ask_every - time)] call bcombat_fnc_corner_set;
		};
	};
	if ((_r get "state") != "hold" || { time < (_r get "turnAt") }) exitWith {};
	if (_r get "open" && { time - (_unit getVariable ["bcombat_fire_time", -1e6]) < 3 }) exitWith {
		_r set ["turnAt", time + 0.5];
		[_r, _unit, "firing"] call bcombat_fnc_corner_note_barred;
	};
	private _barred = [_r, _unit, _threat] call bcombat_fnc_corner_turn_barred;
	// Nothing to be reached from here of the first: perhaps of another.
	if (_barred == "no line") then {
		private _others = ([_r, _unit, 3] call bcombat_fnc_corner_about) select { (_x select 0) != _enemy };
		private _index = _others findIf { [_r, _unit, _x] call bcombat_fnc_corner_turn_barred == "" };
		if (_index < 0) exitWith {};
		_barred = "";
		(_others select _index) params ["_other", "_at", "_since"];
		_point = _at;
		_seen = _since;
		_r set ["against", _others select _index];
		[_r, _unit, _other] call bcombat_fnc_corner_face;
	};
	// The man who came down his lane has gone from it.
	if (_barred == "no line" && { bcombat_dev_body } && { "laneAt" in _r } && { !(_r call bcombat_fnc_corner_is_watch) }) then {
		{ _r set _x; } forEach [["kind", "watch"], ["cueAt", time + 1], ["cue", [_enemy, _point, time - (_seen max 0)]]];
	};
	if (_barred != "") exitWith {
		_r set ["turnAt", time + 0.5];
		[_r, _unit, _barred] call bcombat_fnc_corner_note_barred;
	};
	([_r, _unit, _point, _seen] call bcombat_fnc_corner_weigh) params ["_method", "_options"];
	// What stood free when the corner was found need not now. Then the others are compared without the lean.
	if (_method == "lean" && { !([_r, _unit, _point] call bcombat_fnc_corner_lean_free_now) }) then {
		_options = _options select { _x select 0 != "lean" };
		_method = ([_options] call bcombat_fnc_utility_best) select 0;
	};
	if (_method == "wait") exitWith {
		[_r, "no turn", "waiting is better"] call bcombat_fnc_corner_noted;
		_r set ["turnAt", time + 1];
		if (bcombat_action_record > 0) then { [_unit, "corner turn", "lost", "wait"] call bcombat_fnc_action_count; };
	};
	[_r, _unit, _method, _point, _options] call bcombat_fnc_corner_turn;
};

// Has a lean its room at his spot, with nobody in it? The men are looked for from where he is, the things from the spot itself: he
// stands a hand's breadth beside it, and from there the same wall can come out a little too near.
bcombat_fnc_corner_lean_free_now = {
	params ["_r", "_unit", "_point"];
	private _at = (_r get "offer") get "anchor";
	private _fwd = vectorNormalized [(_point select 0) - (_at select 0), (_point select 1) - (_at select 1), 0];
	private _right = [_fwd select 1, -(_fwd select 0), 0];
	private _side = [-1, 1] select (((_r get "offer") get "side") == "R");
	([_at, _fwd, _right, _unit] call bcombat_fnc_corner_ahead) >= bcombat_corner_lean_free
		&& { !([_unit, getPosASL _unit, (getPosASL _unit) vectorAdd (_right vectorMultiply (0.6 * _side)), 0.5] call bcombat_fnc_hop_man_in_lane) }
};

// One turn: out, fire, back.
bcombat_fnc_corner_turn = {
	params ["_r", "_unit", "_method", "_point", "_options"];
	if !([_r, _unit, "turn"] call bcombat_fnc_corner_take) exitWith { _r set ["turnAt", time + 0.5]; };
	private _offer = _r get "offer";
	_offer set ["facing", (_offer get "anchor") getDir _point];
	if (bcombat_action_record > 0) then {
		private _score = { private _kind = _this; private _i = _options findIf { _x select 0 == _kind }; (_options select _i) select 1 };
		[_unit, "corner turn", "won", _method] call bcombat_fnc_action_count;
		[_r, "corner turn", _offer get "out", _method call _score, "wait", "wait" call _score] call bcombat_fnc_corner_act_open;
	};
	{ _r set _x; } forEach [["method", _method], ["rounds", 0], ["outAt", time], ["fireAt", -1], ["outFrom", getPosASL _unit], ["point", _point], ["why", ""], ["lineAt", 0]];
	if (_method == "lean") then {
		_unit playMoveNow ((bcombat_corner_leans get (_offer get "side")) select 0);
		_r set ["lean", time];
	} else {
		_r set ["step", [_r, _unit, _offer get "out", _offer] call bcombat_fnc_corner_step];
	};
	[_r, _method] call bcombat_fnc_corner_act_leg;
	[_r, "out"] call bcombat_fnc_corner_set;
};

// Coming out, and out. What ends the turn.
bcombat_fnc_corner_tick_out = {
	params ["_r", "_unit", "_firing"];
	private _lean = (_r get "method") == "lean";
	private _step = if (_lean) then { "" } else { (_r get "step") get "result" };
	private _walking = !_lean && { _step == "" };
	private _since = time - (_r get (["outAt", "fireAt"] select _firing));
	private _rounds = _r get "rounds";
	private _why = switch (true) do {
		case (time >= ((_r get "hold") select 4)): { "hold at its cap" };
		case ((_unit getVariable ["bcombat_last_hit", -1]) >= (_r get "outAt")): { "hit" };
		case ((getSuppression _unit) > (bcombat_corner_suppressed select 0)): { "suppressed" };
		case (!_walking && { !_lean } && { !(_step in ["arrived", "there"]) }): { "step: " + _step };
		case (!_firing && { _since > 4 }): { "never out" };
		case (_firing && { _since > bcombat_corner_window }): { "window" };
		case (_firing && { _rounds >= bcombat_corner_burst } && { _since > 1 }): { "burst" };
		case (_firing && { _rounds == 0 } && { _since > (_r get "patience") }): { "no round" };
		case (_firing && { time >= (_r get "lineAt") }): {
			_r set ["lineAt", time + 0.3];
			["friend in the line", ""] select ([_unit, _r get "point", false, objNull] call bcombat_fnc_is_lof_clear)
		};
		default { "" };
	};
	if (_why != "") exitWith { [_r, _unit, _why] call bcombat_fnc_corner_back; };
	if (_firing) exitWith {};
	private _out = if (_lean) then { toLowerANSI (animationState _unit) == ((bcombat_corner_leans get ((_r get "offer") get "side")) select 1) } else { !_walking };
	if (!_out) exitWith {};
	// Something in front kept his body where it was and only his head came over. He sees nothing so: steps from now on.
	if (_lean && { _unit distance2D (_r get "outFrom") < 0.1 }) exitWith {
		(_r get "offer") set ["lean", false];
		[_r, _unit, "lean blocked"] call bcombat_fnc_corner_back;
	};
	[_r, false] call bcombat_fnc_corner_hush;
	[_r, "out"] call bcombat_fnc_corner_act_leg;
	_r set ["fireAt", time];
	private _due = [_r, _unit, _r get "point"] call bcombat_fnc_corner_due;
	_r set ["patience", if (_due > bcombat_corner_look) then { bcombat_corner_patience } else { bcombat_corner_patience max (_due + 1) }];
	[_r, ["fire", "look"] select (_r call bcombat_fnc_corner_is_watch)] call bcombat_fnc_corner_set;
};

bcombat_fnc_corner_back = {
	params ["_r", "_unit", "_why"];
	_r set ["backAt", time];
	_r set ["backWhy", _why];
	[_r, "back", format ["%1, %2 rounds", _why, _r get "rounds"]] call bcombat_fnc_corner_act_leg;
	private _cut = [_unit] call bcombat_fnc_step_active;
	if (_cut) then { [_unit, "back"] call bcombat_fnc_step_stop; };
	// The step back leaves the lean by itself. Where the lean did not carry him off his spot there is no step to take.
	if ("lean" in _r && { _unit distance2D ((_r get "offer") get "anchor") <= 0.16 || { toLowerANSI (animationState _unit) find "aadj" != 0 } }) then { [_r, _unit] call bcombat_fnc_corner_unlean; };
	[_r, "back", [0, 0.3] select _cut] call bcombat_fnc_corner_set;
	[_r, !("last" in _r)] call bcombat_fnc_corner_hush;
};

// Incoming fire has him run for better cover (bcombat_fnc_cover_dispatch). While he is out of his corner, and the corner covers
// him from that fire, his cover is a step away: he goes back to it instead. True if he does.
bcombat_fnc_corner_duck = {
	params ["_unit", "_placed", "_point"];
	if !(([_unit] call bcombat_fnc_corner_state) in ["out", "look", "fire"]) exitWith { false };
	private _r = _unit getVariable "bcombat_corner";
	if (!_placed || { !([(_r get "offer") get "anchor", _point, _unit] call bcombat_fnc_corner_covered) }) exitWith { false };
	[_r, _unit, "incoming fire"] call bcombat_fnc_corner_back;
	true
};

bcombat_fnc_corner_tick_back = {
	params ["_r", "_unit"];
	if (([_unit] call bcombat_fnc_corner_pose) != "Middle") exitWith {
		if (time - (_r get "backAt") > 5) then { [_r, "not back"] call bcombat_fnc_corner_end; };
	};
	private _offer = _r get "offer";
	if !([_unit, ASLToAGL (_offer get "anchor")] call bcombat_fnc_can_move_to_cover) exitWith { [_r, "out of bounds"] call bcombat_fnc_corner_end; };
	_r set ["step", [_r, _unit, _offer get "anchor", _offer] call bcombat_fnc_corner_step];
	[_r, "fix"] call bcombat_fnc_corner_set;
};

bcombat_fnc_corner_tick_fix = {
	params ["_r", "_unit"];
	private _result = (_r get "step") get "result";
	if (_result == "") exitWith {};
	private _home = _result in ["arrived", "there"];
	// The step took him out of the lean, or never began.
	if (_home && { (toLowerANSI (animationState _unit)) find "aadj" != 0 }) then { _r deleteAt "lean"; } else { [_r, _unit] call bcombat_fnc_corner_hand_lean; };
	private _why = _r get "backWhy";
	private _rounds = _r get "rounds";
	private _off = _unit distance2D ((_r get "offer") get "anchor");
	_r set ["turns", (_r get "turns") + 1];
	[_r, "home", format ["%1 m off, %2", _off toFixed 2, _result]] call bcombat_fnc_corner_act_leg;
	if (bcombat_action_record > 0 && { "act" in _r }) then {
		[_r, ["called off", "up"] select ((_r get "fireAt") >= 0), format ["%1, %2 rounds", _why, _rounds]] call bcombat_fnc_corner_act_close;
	};
	[{ format ["corner turn unit=%1 method=%2 why=%3 rounds=%4 off=%5", _unit, _r get "method", _why, _rounds, _off] }, 30] call bcombat_fnc_debug;
	// A lean that brought nobody is followed by steps. Turns that find nobody come more and more seldom.
	// One in which Arma never looked for the enemy says nothing about where he is.
	private _blind = _why == "no round" && { (_r get "testAt") < (_r get "fireAt") } && { _unit distance2D (_r get "point") >= (bcombat_corner_retest select 2) };
	if (_why == "no round" && { !_blind }) then {
		if ((_r get "method") == "lean") then { (_r get "offer") set ["lean", false]; };
		_r set ["dry", (_r get "dry") + 1];
	};
	// A look that showed nobody. One that brought him under fire is no better.
	private _watch = _r call bcombat_fnc_corner_is_watch;
	if (_watch && { _rounds == 0 } && { _why in ["nobody", "hit", "suppressed", "incoming fire"] }) then {
		if (_why == "nobody" && { (_r get "method") == "lean" }) then { (_r get "offer") set ["lean", false]; };
		_r set ["dry", (_r get "dry") + 1];
	};
	if (_rounds > 0) then { _r set ["dry", 0]; };
	_r set ["backAt", time];
	_r set ["checkAt", time + 1];
	private _pause = (1 + (_r get "dry")) * ([_unit] call bcombat_fnc_corner_pause);
	// He has not been out: a step takes the place of the lean.
	if (_why == "lean blocked") then { _pause = 0.3; };
	// He comes out again when Arma is about to look, if his hold lasts until then.
	if (_blind) then {
		private _due = [_r, _unit, _r get "point", "step"] call bcombat_fnc_corner_due;
		if (time + _due + bcombat_corner_time_left < ((_r get "hold") select 4)) then { _pause = _pause max (_due - 1); };
	};
	_r set ["turnAt", time + _pause];
	if ("last" in _r) exitWith { [_r, _r get "last"] call bcombat_fnc_corner_end; };
	if (_home) then { [_r, "hold"] call bcombat_fnc_corner_set; } else {
		[_r, false] call bcombat_fnc_corner_hush;
		[_r, "away", 0.5] call bcombat_fnc_corner_set;
	};
	if (_watch && { (_r get "dry") >= bcombat_corner_looks_empty }) then { [_r, _unit, "nobody came"] call bcombat_fnc_corner_watch_over; };
	if ((_r get "dry") >= 3) then { [_r, "nobody found"] call bcombat_fnc_corner_end; };
	[_r, _unit] call bcombat_fnc_corner_give;
};

bcombat_fnc_corner_tick_away = {
	params ["_r", "_unit"];
	if ("last" in _r) exitWith { [_r, _r get "last"] call bcombat_fnc_corner_end; };
	_r set ["next", time + 0.5];
	if ([_unit] call bcombat_fnc_has_task || { [_unit] call bcombat_fnc_grenade_evading } || { time - (_unit getVariable ["bcombat_task_end_time", -1e6]) < 1 }) exitWith {};
	if !([_unit] call bcombat_fnc_cover_at_hold) exitWith { [_r, "left position"] call bcombat_fnc_corner_end; };
	_r set ["why", ""];
	if ("anchor" in (_r get "offer") && { _unit distance2D ((_r get "offer") get "anchor") <= bcombat_corner_catchment }) exitWith { [_r, "watch"] call bcombat_fnc_corner_set; };
	[_r, "ask", 0 max ((_r get "askAt") + bcombat_corner_ask_every - time)] call bcombat_fnc_corner_set;
};

// For the overlay (bcombat_fnc_routine_register): the state he is in and the two places of his corner. A soldier who still
// looks for a corner, or whom another task has, is in no routine.
["corner", {
	params ["_unit"];
	private _r = _unit getVariable "bcombat_corner";
	if (isNil "_r") exitWith { [] };
	private _state = _r get "state";
	if (_state in ["ask", "away"]) exitWith { [] };
	private _offer = _r get "offer";
	private _places = [];
	{
		if (_x in _offer) then { _places pushBack [ASLToAGL (_offer get _x), ["corner", "out"] select _forEachIndex]; };
	} forEach ["anchor", "out"];
	[_state, _places]
}] call bcombat_fnc_routine_register;
