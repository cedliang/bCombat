// What lies ahead of a soldier who travels under a move order. Stands at the end of lib/places.sqf in a scratch build (README.md).
// Orders nothing. Every 4 s each living member of an AI-led squad with a live MOVE waypoint more than 15 m off is looked at, if he
// was shot at in the last 3 s or his squad knows an enemy. One soldier a frame.
// One line a look: [RRL] [second, number, block, state, enemies, way, spots, milliseconds, mission time]
//   block    why he is not free to choose, "" when he is
//   state    [in COMBAT, leader, shot at (1), in a fire pause, holds his cover, runs a task, speed, seconds since he fired (at most 99),
//             enemies who have him open on one knee, standing]
//   enemies  how many his squad has a place for
//   way      where he stands and the waypoint [x, y, x, y]
//   spots    those within 30 m and at least 4 m on, screened from the enemy known best, the nearest first:
//             [progress, metres beside the line, distance, others who have him open there, metres of the way in view (-1 not asked), bends, metres from
//              the nearest known enemy, can fire from it, step to its side that shows an enemy]. The last two only when nobody has him open.
RRL_radii = [16, 30];
RRL_round = { (round (10 * _this)) / 10 };
RRL_block = {
	params ["_unit"];
	private _command = currentCommand _unit;
	switch (true) do {
		case ([_unit] call bcombat_fnc_in_engine_attack): { "attack order" };
		case (!alive leader _unit): { "no leader" };
		case (_command == "STOP" && { !([_unit] call bcombat_fnc_cover_owns_stop) }): { "ordered to stop" };
		case !(_command in ["", "STOP", "MOVE"]): { "other command" };
		case ([_unit] call bcombat_fnc_cover_moving): { "running to cover" };
		// A task of the mod's own borrows these for its time.
		case (!([_unit] call bcombat_fnc_has_task) && { ["PATH", "MOVE", "COVER", "AUTOCOMBAT", "SUPPRESSION"] findIf { !(_unit checkAIFeature _x) } >= 0 }): { "lock" };
		default { "" };
	}
};
// The spots ahead, from the mod's own search at two radii.
RRL_spots = {
	params ["_unit", "_known", "_goal"];
	private _from = getPosASL _unit;
	private _first = _known select 0;
	private _anchor = [true, _first select 1];
	private _all = [];
	{
		private _slots = [];
		[_unit, _first select 0, _x, 0, [getPosATL _unit, _x, _x, 0, false], [_anchor, _x, [], _slots], [_from, _anchor], true] call bcombat_fnc_cover_collect;
		{
			private _to = _x select 0;
			if (_all findIf { (_x select 0) distance2D _to < 1 } < 0) then { _all pushBack _x; };
		} forEach _slots;
	} forEach RRL_radii;
	private _axis = _from getDir _goal;
	private _mates = (units _unit) select { _x != _unit && { alive _x } };
	private _stances = [_unit] call bcombat_fnc_cover_peek_stances;
	private _range = [_unit] call bcombat_fnc_weapon_max_range;
	private _ranked = [];
	{
		private _to = _x select 0;
		private _metres = _from distance2D _to;
		private _angle = (_from getDir _to) - _axis;
		private _progress = _metres * cos _angle;
		private _beside = _metres * sin _angle;
		if (_progress < 4 || { _metres > 30 } || { abs _beside > (0.6 * _progress) max 4 }) then { continue };
		if (_mates findIf { _x distance2D _to < 3 } >= 0) then { continue };
		_ranked pushBack [_metres, _forEachIndex, _to, _progress, _beside, _x select 2];
	} forEach _all;
	_ranked sort true;
	private _said = [];
	{
		_x params ["_metres", "", "_to", "_progress", "_beside", "_type"];
		private _open = _known apply { !([_x select 1, _to vectorAdd [0, 0, 0.6], _unit, _x select 0] call bcombat_fnc_is_hard_occluded) };
		if (_open select 0) then { continue };
		if (_type == 2 && { !([_to, _unit] call bcombat_fnc_cover_pos_clear) }) then { continue };
		private _others = { _x } count _open;
		// The straight way, a sample a metre: in view of any of them? Not asked beyond the length of a rush.
		private _n = [0, (ceil _metres) max 1] select (_metres <= 16);
		private _run = _to vectorDiff _from;
		private _seen = [-1, 0] select (_n > 0);
		for "_i" from 0 to (_n - 1) do {
			private _at = _from vectorAdd (_run vectorMultiply ((_i + 0.5) / _n));
			_at set [2, ((_at select 2) max getTerrainHeightASL _at) + bcombat_cover_path_height];
			if (_known findIf { !([_x select 1, _at, _unit, _x select 0] call bcombat_fnc_is_hard_occluded) } >= 0) then { _seen = _seen + _metres / _n; };
		};
		private _fire = 0;
		private _step = 0;
		if (_others == 0 && { _metres <= 16 }) then {
			_fire = parseNumber (([_unit, _to, _known select [0, 3], _stances, [], _range] call bcombat_fnc_place_ask) findIf { _x in [1, 2, 3] } >= 0);
			_step = ([_unit, _to, _known] call bcombat_fnc_place_ask_step) select 0;
		};
		_said pushBack [_progress call RRL_round, _beside call RRL_round, _metres call RRL_round, _others, _seen call RRL_round,
			parseNumber (lineIntersects [_from vectorAdd [0, 0, 0.85], _to vectorAdd [0, 0, 0.85], _unit]),
			round selectMin (_known apply { (_x select 1) distance2D _to }), _fire, _step];
		if (count _said >= 14) then { break };
	} forEach _ranked;
	_said
};
RRL_look = {
	params ["_unit"];
	if (!alive _unit || { !local _unit } || { isPlayer leader _unit } || { !isNull objectParent _unit } || { !([_unit] call bcombat_fnc_is_ai_unit) }) exitWith {};
	(group _unit call bcombat_fnc_group_get_waypoint) params ["_goal", "", "_type", "_none"];
	if (_none || { _type != "MOVE" } || { _unit distance2D _goal <= 15 }) exitWith {};
	private _shot = time - (_unit getVariable ["bcombat_suppression_time", -1e6]) < 3 || { time - (_unit getVariable ["bcombat_last_hit", -1e6]) < 3 };
	private _clock = diag_tickTime;
	private _known = +([_unit] call bcombat_fnc_place_known);
	{
		private _who = _x select 0;
		if (_known findIf { _x select 0 == _who } < 0) then { _known pushBack _x; };
	} forEach ([_unit] call bcombat_fnc_place_against);
	if (!_shot && { _known isEqualTo [] }) exitWith {};
	private _here = getPosASL _unit;
	private _open = [0.6, 1.5] apply { private _high = _x; { !([_x select 1, _here vectorAdd [0, 0, _high], _unit, _x select 0] call bcombat_fnc_is_hard_occluded) } count _known };
	private _block = [_unit] call RRL_block;
	private _spots = if (_known isEqualTo []) then { [] } else { [_unit, _known, _goal] call RRL_spots };
	diag_log text format ["[RRL] %1", str [
		(time - BTF_t0) call RRL_round, _unit getVariable ["BTF_uid", -1], _block,
		[parseNumber (behaviour _unit == "COMBAT"), parseNumber (_unit == leader _unit), parseNumber _shot,
			parseNumber (_unit getVariable ["bcombat_fire_stopped", false] && { [_unit] call bcombat_fnc_has_task }),
			parseNumber ([_unit, "move"] call bcombat_fnc_owner_holds), parseNumber ([_unit] call bcombat_fnc_has_task), vectorMagnitude velocity _unit call RRL_round,
			round ((time - (_unit getVariable ["bcombat_fire_time", -1e6])) min 99), _open select 0, _open select 1],
		count _known, [round (_here select 0), round (_here select 1), round (_goal select 0), round (_goal select 1)], _spots,
		(1000 * (diag_tickTime - _clock)) call RRL_round, time call RRL_round
	]];
};
RRL_queue = [];
RRL_next = 0;
[{
	if (isNil "BTF_t0" || { BTF_t0 < 0 }) exitWith {};
	if (RRL_queue isEqualTo []) then {
		if (time < RRL_next) exitWith {};
		RRL_next = time + 4;
		RRL_queue = allUnits select { local _x && { !((group _x call bcombat_fnc_group_get_waypoint) select 3) } };
	};
	if (RRL_queue isNotEqualTo []) then { [RRL_queue deleteAt 0] call RRL_look; };
}, 0] call CBA_fnc_addPerFrameHandler;
