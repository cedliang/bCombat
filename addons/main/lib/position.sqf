// Fighting from successive positions. These limits are also the controls
// for the one-trip and no-memory comparisons on this experimental branch.
bcombat_position_limit = 2;
bcombat_position_memory = true;

// A projected view buys less than one the rifleman already has. Include
// the exposed part of the crossing even on a short trip in either direction.
bcombat_fnc_position_value = {
	params ["_age", "_metres", "_exposed", "_posture", "_short", "_reverse"];
	bcombat_cover_fight_engage_bonus * (1 - _age / bcombat_initiative_memory_seconds)
		- 2 - 0.35 * _metres - 0.32 * _exposed - (parseNumber (_posture == "Up"))
		- ([3,0] select _short) - ([0,14] select _reverse)
};

// Use the outdoor solver without the ordinary close-cover veto. Examine
// only hard local screens. The last metre often matters more than the
// nominal point, so price a short landing independently.
bcombat_fnc_position_moves = {
	params ["_unit", "_target", "_point", "_age", "_episode", "_options"];
	private _area = _episode get "area";
	private _from = getPosASL _unit;
	private _range = (bcombat_cover_radius select 0) min bcombat_halt_max_travel;
	if (_range < bcombat_halt_min_travel) exitWith {};
	private _anchor = [true, _point];
	private _pool = [_unit, _target, _range + 4, 0, _area, [_anchor, _range], [_from, _anchor], true] call bcombat_fnc_cover_collect;
	_pool params ["", "", "", "_reservations", "_candidates"];
	if (_candidates isEqualTo []) exitWith {};
	private _stances = [_unit] call bcombat_fnc_cover_peek_stances;
	private _blockers = [_unit, _range + bcombat_cover_fight_lane_length, _reservations] call bcombat_fnc_cover_lane_blockers;
	private _checked = 0;
	{
		(_x select 1) params ["_pos", "", "", "_meta"];
		private _distance = _unit distance2D _pos;
		if (_distance < bcombat_halt_min_travel || { _distance > _range }
			|| { _meta get "class" != "hard" || { _meta get "height" != "low" } }) then { continue };
		private _to = AGLToASL _pos;
		if ([_to, _point, _blockers] call bcombat_fnc_cover_lane_blocked) then { continue };
		_checked = _checked + 1;
		if (_checked > bcombat_cover_fight_finalists) then { break };
		private _pose = [_unit, _to, _point, _target, _stances, -1] call bcombat_fnc_cover_spot_engage_stance;
		if (_pose == "") then { continue };
		private _near = _to vectorAdd ((vectorNormalized (_from vectorDiff _to)) vectorMultiply 0.9);
		private _short = ([_near, 0.60, _point, _unit, _target] call bcombat_fnc_close_cover_probe) select 0
			&& { ([_unit, _near, _point, _target, _stances, -1] call bcombat_fnc_cover_spot_engage_stance) != "" };
		private _exposed = ([_from, _to, _point, _unit, _target] call bcombat_fnc_cover_path_term) select 1;
		private _reverse = bcombat_position_memory && { (_episode get "history") findIf {
			time - (_x select 2) < 25 && { _pos distance2D (_x select 0) < 2.5 || { _pos distance2D (_x select 1) < 2.5 } }
		} >= 0 };
		private _score = [_age, _distance, _exposed, _pose, _short, _reverse] call bcombat_fnc_position_value;
		_meta set ["engage", _pose];
		_meta set ["intent", "position"];
		_meta set ["score", _score];
		_options pushBack ["position", _score, _x select 1];
	} forEach _candidates;
};

// Add to the same marginal scores as a rise or edge. The pressure term
// favours recovering, while an old blocked sight on a live route makes
// progress worth more. An ordinary release still takes precedence.
bcombat_fnc_position_compare = {
	params ["_unit", "_target", "_point", "_age", "_level", "_bold", "_options", "_episode"];
	private _hold = [_unit] call bcombat_fnc_cover_hold;
	private _duty = _episode get "duty";
	private _route = !((_duty select 6) select 3);
	private _gap = if ((_hold select 7) < 0) then { 0 } else { (_unit distance2D (_hold select 0)) - (_hold select 7) };
	if (time >= (_hold select 3) && { _level <= 25 } && { _route || { _gap > 2 } }) then {
		_options pushBack ["resume", 2 + ((_gap max 0) min 5) + (_age min 12) * 0.3];
	};
	if (bcombat_position_memory && { "view" in _episode }) then {
		(_episode get "view") params ["_enemy", "_where", "_pose", "_when", "_angle"];
		if (_target == _enemy && { _unit distance2D _where < 1 } && { _angle distance2D _point < 2 }
			&& { ([_unit] call bcombat_fnc_stance_get) == _pose } && { time - _when < 5 }) then {
			_options pushBack ["continue", 10 - (time - _when)];
		};
	};
	private _best = ([_options] call bcombat_fnc_utility_best) select 1;
	private _search = (_episode get "legs") < bcombat_position_limit && { time + 5 < (_hold select 4) }
		&& { _level <= 25 && { _age < 20 } }
		&& { _best < ([_age, bcombat_halt_min_travel, 0, "Middle", true, false] call bcombat_fnc_position_value) };
	if (_search) then {
		[_unit, _target, _point, _age, _episode, _options] call bcombat_fnc_position_moves;
	};
	private _winner = [_options] call bcombat_fnc_utility_best;
	_episode set ["last", [time, _age, _level, _search, _options apply { _x select [0,2] }, _winner select 0]];
	_episode set ["next", time + 2.5 + (1 - _bold)];
	[{ format ["position unit=%1 target=%2 decision=%3", _unit, _target, _episode get "last"] }, 30] call bcombat_fnc_debug;
	_winner
};

// Recheck the moving parts at first issue. A replacement, renewed fire or
// a changed bearing leaves the earlier STOP with its original owner.
bcombat_fnc_position_launch = {
	params ["_unit", "_target", "_cover"];
	private _episode = [_unit, "episode", createHashMap] call bcombat_fnc_cover_field;
	if (!([_unit, _target, _episode, _cover select 0] call bcombat_fnc_position_permitted)
		|| { time + 4 >= ((_episode get "limits") select 1) }
		|| { (_unit getVariable ["bcombat_suppression_level", 0]) > 25 }
		|| { time - (_unit getVariable ["bcombat_suppression_time", -1e6]) < 2 }
		|| { ([_unit, _target] call bcombat_fnc_is_target_ignored) }) exitWith { false };
	private _raw = _unit targetKnowledge _target;
	private _age = [_unit, _raw] call bcombat_fnc_opening_age;
	_age >= 0 && { _age < 20 && { (_raw select 6) distance2D ((_cover select 3) get "threatASL") < 2 } }
};


// Give the selected opening a prompt chance before the next maintenance
// sweep. This wake-up carries no authority past its exact local landing.
bcombat_fnc_position_landing = {
	params ["_unit", "_hold", "_target"];
	if (!local _unit || { !([_unit] call bcombat_fnc_is_ai_unit) } || { [_unit] call bcombat_fnc_has_task }
		|| { !(([_unit] call bcombat_fnc_cover_hold) isEqualRef _hold) }) exitWith {};
	[_unit] call bcombat_fnc_task_rejoin;
	if (([_unit] call bcombat_fnc_cover_hold) isEqualRef _hold) then {
		[_unit, _target, true] call bcombat_fnc_initiative_try;
	};
};
