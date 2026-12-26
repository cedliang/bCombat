// ----------------------------------------
// bCombat Library: corner_watch.sqf
// ----------------------------------------
// Watching from a corner (docs/plans/watching_corner.md). Work in progress behind bcombat_dev_body: with it off nothing here runs.
//
// In a town another house stands before the place where a soldier takes his enemy to be, so no corner beside him looks at that place
// and the corner routine (lib/corner.sqf) has nothing for him. Here he uses the corner all the same, to see who comes. He looks
// down a lane: a bearing within 30 degrees of where an enemy was seen in the last 30 s, by himself or his squad, that is open for
// 20 m from past the edge and that he does not see from behind it. He never watches a wall, and never without a sighting.
//
// The routine stays as it is. A point in the lane takes the place of the enemy: the corner is found, reached and left by the same
// rules. Its record gets
//   "kind"    "watch" while it is about a lane and not about an enemy
//   "laneAt"  the point in the lane, ASL, "cue" the sighting that gave it: [enemy, place, time]
// and one state more, "look": out, facing the lane, free to fire. When he sees an enemy from there the corner becomes one against that
// enemy, in place, and goes on as "fire". The enemy of the cue is the name of a memory. He is asked nothing and given to no command.
//
// With bcombat_look_corner a sighting gives a lane for as long as it is remembered (docs/plans/look_on_memory.md), at the worth of a look
// on memory (bcombat_fnc_memory_worth). And in a hold that lasts he may look for a corner again (bcombat_fnc_corner_return).
if (isNil "bcombat_look_corner") then { bcombat_look_corner = true; };
bcombat_fnc_look_corner_on = { bcombat_look_corner && { call bcombat_fnc_look_memory_on } };
// Seconds from one time he looked for a corner to the next in the same hold, and the least a memory must be worth for it.
bcombat_corner_return_every = 60;
bcombat_corner_return_worth = 0.5;

bcombat_corner_look_seconds = 4;
// Of what a turn against an enemy gains: ten points of fifteen. One more look after an empty one is worth it to a calm man, a third is not.
bcombat_corner_look_worth = 0.67;
// How far a lane must be open, and how far from the sighting it may lie. Beyond that Arma lays his weapon on the enemy he
// knows of and not where he looks.
bcombat_corner_lane_open = 20;
bcombat_corner_lane_offs = [0, 5, -5, 10, -10, 15, -15, 20, -20, 25, -25, 30, -30];
bcombat_corner_lane_within = 30;
// The latest sightings he asks, and the lanes he tries for one.
bcombat_corner_lane_cues = 2;
bcombat_corner_lane_most = 3;
// Two men of a squad so near each other (m), at the same side of their cover, with less than so many degrees between them, watch the same.
bcombat_corner_lane_same = [10, 20];
// A sighting is new to him if it is of another enemy, or so many metres from the last.
bcombat_corner_cue_moved = 10;
// Looks that showed nobody, until he looks for something else.
bcombat_corner_looks_empty = 2;

bcombat_fnc_corner_is_watch = { bcombat_dev_body && { (_this getOrDefault ["kind", ""]) == "watch" } };

// The latest sightings that are still a place, seen from _from (ASL): [enemy, ASL at aim height, time of the sighting].
bcombat_fnc_corner_cues = {
	params ["_unit", "_from"];
	private _cues = [];
	{
		_x params ["_enemy", "_age", "", "_place"];
		if (_place isEqualTo [] || { _from distance2D _place < bcombat_corner_nearest }) then { continue };
		_place set [2, (_place select 2) max ((getTerrainHeightASL _place) + 1.2)];
		_cues pushBack [_enemy, _place, time - _age];
	} forEach ([_unit, _from, call bcombat_fnc_look_corner_on] call bcombat_fnc_memory_known);
	_cues
};
// Is the sighting his lane is about older than a report lasts?
bcombat_fnc_corner_cue_old = {
	params ["_r"];
	private _cue = _r getOrDefault ["cue", []];
	call bcombat_fnc_look_corner_on && { _cue isNotEqualTo [] } && { time - (_cue select 2) >= bcombat_initiative_memory_seconds }
};

// A hold that lasts outlives the routine, which gives up after a few tries. Once a minute, while he has nothing to do, he looks for a
// corner again: for a sighting his squad has had since the last time, or because a look at an old one has become worth taking.
bcombat_fnc_corner_return = {
	params ["_unit"];
	if (!(call bcombat_fnc_look_corner_on) || { time - ([_unit, "cornerAt", 1e9] call bcombat_fnc_cover_field) < bcombat_corner_return_every }) exitWith {};
	if ([_unit] call bcombat_fnc_has_task || { !([_unit] call bcombat_fnc_cover_at_hold) } || { !([_unit] call bcombat_fnc_cover_owns_stop) }) exitWith {};
	private _r = _unit getVariable "bcombat_corner";
	if (!isNil "_r" && { (_r get "state") != "ask" || { (_r get "queue") isNotEqualTo [] } || { (_r getOrDefault ["lanes", []]) isNotEqualTo [] } }) exitWith {};
	private _asked = [_unit, "cornerAt", 1e9] call bcombat_fnc_cover_field;
	private _cues = ([_unit, getPosASL _unit] call bcombat_fnc_corner_cues) select [0, bcombat_corner_lane_cues];
	private _worth = _cues findIf {
		_x params ["_enemy", "", "_at"];
		_at > _asked || {
			time - _at >= bcombat_initiative_memory_seconds && { [_unit, time - _at] call bcombat_fnc_memory_worth >= bcombat_corner_return_worth }
				&& { !([_unit, _enemy, _at, true] call bcombat_fnc_look_spent) }
		}
	};
	if (_worth >= 0) then { [_unit] call bcombat_fnc_corner_consider; };
};
// Has he looked for a lane towards this one during this hold?
bcombat_fnc_corner_cue_key = { params ["_enemy", "_place"]; [_enemy, round ((_place select 0) / 5), round ((_place select 1) / 5)] };

// He was refused a corner for its line, or places nobody: the latest sightings he has not asked yet come next.
bcombat_fnc_corner_lanes_ask = {
	params ["_r", "_unit"];
	if (!bcombat_dev_body) exitWith {};
	private _tried = _r getOrDefault ["tried", [], true];
	private _cues = (([_unit, getPosASL _unit] call bcombat_fnc_corner_cues) select [0, bcombat_corner_lane_cues]) select { !((_x call bcombat_fnc_corner_cue_key) in _tried) };
	if (_cues isEqualTo []) exitWith {};
	{ _tried pushBack (_x call bcombat_fnc_corner_cue_key); } forEach _cues;
	_r set ["lanes", _cues apply { [_x] }];
	_r set ["lanesNext", _r get "next"];
	_r set ["next", time];
};

// Does an eye at _eye (ASL) see down a bearing for the length of a lane, over the ground as it runs?
bcombat_fnc_corner_lane_clear = {
	params ["_eye", "_bearing", "_unit"];
	private _to = _eye getPos [bcombat_corner_lane_open, _bearing];
	_to set [2, (getTerrainHeightASL _to) + ((bcombat_stance_heights get "Middle") select 1)];
	([_eye, _to, _unit] call bcombat_fnc_corner_ray) isEqualTo []
};

// The lanes past the ends of cover beside _foot (ASL) towards _place, the nearest to it first, each as the point he would face.
// That he does not see down it from behind the edge is for the corner that is looked for against that point.
bcombat_fnc_corner_lanes = {
	params ["_unit", "_foot", "_place"];
	private _cue = _foot getDir _place;
	private _right = [cos _cue, -(sin _cue), 0];
	private _found = [];
	{
		if (!((_x get "why") in ["", "no line past the edge"]) || { (_x get "reach") > bcombat_corner_catchment }) then { continue };
		private _name = _x get "side";
		private _side = [-1, 1] select (_name == "R");
		private _anchor = _x get "anchor";
		(bcombat_corner_spots get _name) params ["_inside", "_past"];
		private _out = _anchor vectorAdd (_right vectorMultiply (_side * (_inside + _past)));
		_out set [2, getTerrainHeightASL _out];
		if ([_anchor, _out, _unit] call bcombat_fnc_corner_shut) then { continue };
		private _aside = (_right vectorMultiply bcombat_corner_eye_right) vectorAdd [0, 0, (bcombat_stance_heights get "Middle") select 1];
		private _last = -99;
		{
			private _bearing = _cue + _side * _x;
			// Next to one that was no use another as good as the same will not do either.
			if (abs (_x - _last) < 10 || { !([_out vectorAdd _aside, _bearing, _unit] call bcombat_fnc_corner_lane_clear) }) then { continue };
			_last = _x;
			private _at = _out getPos [bcombat_corner_lane_open + 1, _bearing];
			_at set [2, (getTerrainHeightASL _at) + 1.2];
			_found pushBack [abs _x, count _found, _at];
		} forEach bcombat_corner_lane_offs;
	} forEach ([_unit, _foot, _place, 0.3] call bcombat_fnc_corner_find);
	_found sort true;
	(_found select [0, bcombat_corner_lane_most]) apply { _x select 2 }
};

// Is a man of his squad at a corner beside this one already, with an eye down the same lane? Seen among those of this machine.
bcombat_fnc_corner_lane_taken = {
	params ["_unit", "_offer", "_at"];
	private _anchor = _offer get "anchor";
	private _bearing = _anchor getDir _at;
	bcombat_corner_lane_same params ["_metres", "_degrees"];
	(bcombat_corners findIf {
		private _mate = _x get "unit";
		_mate != _unit && { "laneAt" in _x } && { group _mate == group _unit } && { [_mate] call bcombat_fnc_corner_seated } && {
			private _his = _x get "offer";
			(_his get "side") == (_offer get "side") && { (_his get "anchor") distance2D _anchor <= _metres }
				&& { abs ([(_his get "anchor") getDir (_x get "laneAt"), _bearing] call bcombat_fnc_step_angle) < _degrees }
		}
	}) >= 0
};

// One sighting or one lane a frame ("ask", after a sweep that brought no corner).
bcombat_fnc_corner_tick_lane = {
	params ["_r", "_unit"];
	private _lanes = _r get "lanes";
	(_lanes deleteAt 0) params ["_cue", ["_at", []]];
	private _foot = getPosASL _unit;
	_r set ["next", [time, _r get "lanesNext"] select (_lanes isEqualTo [])];
	if (_at isEqualTo []) exitWith {
		if (abs ((_foot select 2) - (getTerrainHeightASL _foot)) > 0.35) exitWith {};
		_lanes = (([_unit, _foot, _cue select 1] call bcombat_fnc_corner_lanes) apply { [_cue, _x] }) + _lanes;
		_r set ["lanes", _lanes];
		if (_lanes isNotEqualTo []) then { _r set ["next", time]; };
	};
	([_unit, _foot, _at] call bcombat_fnc_corner_offer) params ["_offer", "_why"];
	// Behind the edge he is hidden from the place of the sighting as well.
	if (_why == "" && { !([_offer get "anchor", _cue select 1, _unit] call bcombat_fnc_corner_covered) }) then { _why = "not covered"; };
	if (_why == "" && { [_unit, _offer, _at] call bcombat_fnc_corner_lane_taken }) then { _why = "lane watched by another"; };
	[{ format ["corner lane unit=%1 cue=%2 offer=%3", _unit, _cue select 0, [_why, _offer] select (_why == "")] }, 30] call bcombat_fnc_debug;
	if (_why != "") exitWith {
		if (bcombat_action_record > 0) then { [_unit, "corner lane", "nothing eligible", _why] call bcombat_fnc_action_count; };
	};
	[_r] call bcombat_fnc_corner_unreserve;
	{ _r set _x; } forEach [["queue", []], ["lanes", []], ["kind", "watch"], ["laneAt", _at], ["cue", _cue], ["cueAt", 0], ["for", objNull], ["offer", _offer], ["dry", 0], ["why", ""]];
	if (bcombat_action_record > 0) then { [_unit, "corner lane", "won"] call bcombat_fnc_action_count; };
	[_r, "watch"] call bcombat_fnc_corner_set;
};

// What his lane is about, in the form of bcombat_fnc_corner_about: [[objNull, the point in it, seconds since the sighting]]. Once a second
// he asks whether an enemy has come to where this corner looks: then it is a corner against him. And whether there is a later
// sighting that way. [] if none is left that is still a place.
bcombat_fnc_corner_watch_about = {
	params ["_r", "_unit", ["_most", 1]];
	private _at = _r get "laneAt";
	if (time >= (_r get "cueAt")) then {
		_r set ["cueAt", time + 1];
		private _offer = _r get "offer";
		private _anchor = _offer get "anchor";
		private _enemies = ([_unit, _r get "hold"] call bcombat_fnc_corner_enemies) + (([_unit, _anchor] call bcombat_fnc_corner_cues select [0, bcombat_corner_lane_cues]) select { time - (_x select 2) < bcombat_initiative_memory_seconds } apply { _x select 0 });
		private _threats = [_unit, _enemies, 3] call bcombat_fnc_corner_threats;
		private _index = _threats findIf { [_anchor, _x select 1, _unit] call bcombat_fnc_corner_covered && { [_offer get "out", _x select 1, _unit] call bcombat_fnc_corner_line_open } };
		if (_index >= 0) exitWith { [_r, _threats select _index select 0] call bcombat_fnc_corner_watch_fight; };
		private _bearing = _anchor getDir _at;
		private _cues = ([_unit, _anchor] call bcombat_fnc_corner_cues) select { abs ([_anchor getDir (_x select 1), _bearing] call bcombat_fnc_step_angle) <= bcombat_corner_lane_within };
		private _old = _r get "cue";
		private _new = _cues param [0, []];
		if (_new isNotEqualTo [] && { _old isNotEqualTo [] }) then {
			// The same man in the same place is no reason for another look.
			if ((_new select 0) == (_old select 0) && { (_new select 1) distance2D (_old select 1) < bcombat_corner_cue_moved }) then { _new set [1, _old select 1]; } else { _r set ["dry", 0]; };
		};
		_r set ["cue", _new];
	};
	if !(_r call bcombat_fnc_corner_is_watch) exitWith { [_r, _unit, _most] call bcombat_fnc_corner_about };
	private _cue = _r get "cue";
	if (_cue isEqualTo []) exitWith { [] };
	[[objNull, _at, time - (_cue select 2)]]
};

// The corner is one against _enemy from here on. If the line to him closes it is the lane's again (bcombat_fnc_corner_tick_hold).
bcombat_fnc_corner_watch_fight = {
	params ["_r", "_enemy"];
	_r set ["kind", "fight"];
	_r set ["for", _enemy];
	_r set ["dry", 0];
};

// Nothing more to watch for here: he looks for a corner anew, and his hold is judged as before.
bcombat_fnc_corner_watch_over = {
	params ["_r", "_unit", "_why"];
	[_r, "no turn", _why] call bcombat_fnc_corner_noted;
	_r set ["why", _why];
	_r set ["kind", ""];
	_r deleteAt "laneAt";
	_r set ["dry", 0];
	[_r, false] call bcombat_fnc_corner_hush;
	[_r, "ask", 1 max ((_r get "askAt") + bcombat_corner_ask_every - time)] call bcombat_fnc_corner_set;
};

// May he look away from the enemies Arma gave him? While he sees one of them he may not.
bcombat_fnc_corner_watch_permitted = {
	params ["_unit"];
	// A player's target stands also while it is out of sight.
	if ([_unit] call bcombat_fnc_is_player_led && { !([_unit, objNull] call bcombat_fnc_player_target_free) }) exitWith { false };
	private _given = [assignedTarget _unit, getAttackTarget _unit] select { !isNull _x };
	_given isEqualTo [] || { bcombat_corner_ask_squad && { !([_unit, _given] call bcombat_fnc_blind_in_view_of_his) } }
};

// Why he may not look down his lane now, beside what bars every turn, "" if he may: a squadmate watches it, a friend stands in it, or an
// enemy he can place would see him out there from the side.
bcombat_corner_lane_friend = [15, 0.8];
bcombat_fnc_corner_watch_barred = {
	params ["_r", "_unit"];
	private _offer = _r get "offer";
	private _at = _r get "laneAt";
	private _cue = _r getOrDefault ["cue", []];
	if ([_r] call bcombat_fnc_corner_cue_old && { [_unit, _cue select 0, _cue select 2, true] call bcombat_fnc_look_spent }) exitWith { "looked lately" };
	if ([_unit, _offer, _at] call bcombat_fnc_corner_lane_taken) exitWith { "lane watched by another" };
	private _out = _offer get "out";
	private _bearing = _out getDir _at;
	bcombat_corner_lane_friend params ["_near", "_half"];
	private _middle = _out getPos [_near / 2, _bearing];
	_middle set [2, getTerrainHeightASL _middle];
	private _friend = ((ASLToAGL _middle) nearEntities ["CAManBase", _near / 2 + 1]) findIf {
		_x != _unit && { alive _x } && { (side group _unit) getFriend (side group _x) >= 0.6 } && {
			private _off = _bearing - (_out getDir _x);
			private _far = _out distance2D _x;
			_far * cos _off > 0.5 && { _far * cos _off < _near } && { abs (_far * sin _off) < _half }
		}
	};
	if (_friend >= 0) exitWith { "friend in the line" };
	private _aside = ([_unit, _out] call bcombat_fnc_corner_viewers) findIf { abs ([_out getDir (_x select 1), _bearing] call bcombat_fnc_step_angle) > bcombat_corner_lane_within };
	["", "in view of another"] select (_aside >= 0)
};

// An enemy on foot whom he has seen himself since _since, or objNull. Arma dates that sight a second or more before it lets him fire.
// It also goes on dating an old one behind a wall until its next test, which beyond 50 m can take twenty seconds: so the line of his eye
// to that place must be open as well.
bcombat_fnc_corner_watch_sees = {
	params ["_unit", "_since"];
	private _men = (_unit targets [true, 0, [], 5]) select {
		_x isKindOf "CAManBase" && { ((_unit targetKnowledge _x) select 2) > _since } && { alive _x } && { !captive _x }
			&& { [_unit, _x] call bcombat_fnc_is_enemy } && { !([_unit, _x] call bcombat_fnc_is_target_ignored) }
			&& { ([_unit, "VIEW", _x] checkVisibility [eyePos _unit, (_unit targetKnowledge _x) select 6]) > bcombat_visibility_threshold }
	};
	_men param [0, objNull]
};

// Out, and looking. What ends it.
bcombat_fnc_corner_tick_look = {
	params ["_r", "_unit"];
	private _why = switch (true) do {
		case (time >= ((_r get "hold") select 4)): { "hold at its cap" };
		case ((_unit getVariable ["bcombat_last_hit", -1]) >= (_r get "outAt")): { "hit" };
		case ((getSuppression _unit) > (bcombat_corner_suppressed select 0)): { "suppressed" };
		case (time >= (_r get "lineAt")): {
			_r set ["lineAt", time + 0.3];
			["friend in the line", ""] select ([_unit, _r get "point", false, objNull] call bcombat_fnc_is_lof_clear)
		};
		default { "" };
	};
	if (_why != "") exitWith { [_r, _unit, _why] call bcombat_fnc_corner_back; };
	private _enemy = objNull;
	if (time >= (_r getOrDefault ["seeAt", 0])) then {
		_r set ["seeAt", time + 0.2];
		_enemy = [_unit, _r get "outAt"] call bcombat_fnc_corner_watch_sees;
	};
	if (!isNull _enemy) exitWith {
		[_unit, true] call bcombat_fnc_cover_note_seen;
		[_r, _enemy] call bcombat_fnc_corner_watch_fight;
		[_r, _unit, _enemy] call bcombat_fnc_corner_face;
		_r set ["point", (_unit targetKnowledge _enemy) select 6];
		[_r, _unit] call bcombat_fnc_corner_watch_fire;
	};
	// He fires at something: that is a turn as any other.
	if ((_r get "rounds") > 0) exitWith { [_r, _unit] call bcombat_fnc_corner_watch_fire; };
	if (time - (_r get "fireAt") > bcombat_corner_look_seconds) then {
		[_unit, false] call bcombat_fnc_cover_note_seen;
		[_r, _unit, "nobody"] call bcombat_fnc_corner_back;
	};
};
bcombat_fnc_corner_watch_fire = {
	params ["_r", "_unit"];
	[_r, "sees"] call bcombat_fnc_corner_act_leg;
	_r set ["fireAt", time];
	_r set ["lineAt", time + 0.3];
	_r set ["patience", bcombat_corner_patience];
	[_r, "fire"] call bcombat_fnc_corner_set;
};
