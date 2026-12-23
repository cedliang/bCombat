// How often covering fire acts in a whole fight, and whether it endangers a friendly. fight.sh runs bench_teamfight
// with this file executed first. Rows, one [CW] line each:
//   cue     a cover move of 12 m or more was admitted in an AI-led squad: the runner, his side, living squadmates in reach
//   round   a round fired during a covering burst: the shooter, whether at a remembered place, and the closest its
//           initial line passes to another man of his side within 400 m (walls ignored; -1 when none is near 10 m)
//   look    one squadmate's look at a run: the first thing that kept him from covering it, or "weighs a threat"
//   line    the line to a remembered place: metres from the shooter to the first thing that stops a round and to the
//           first that stops the eye, how far each lies short of the place, what stops the round, and the range
// The decisions themselves are in the debug log at level 40.
bcombat_debug_enable = true;
bcombat_debug_levels = [40];
CW_cue = bcombat_fnc_covering_cue;
bcombat_fnc_covering_cue = {
	params ["_runner", "_dest"];
	if (_runner distance2D _dest >= bcombat_covering_min_run && { !([_runner] call bcombat_fnc_is_player_led) }) then {
		diag_log text format ["[CW] cue t=%1 runner=%2 side=%3 mates=%4 run=%5", time toFixed 1, netId _runner, side group _runner,
			{ _x != _runner && { alive _x } && { _x distance2D _runner <= bcombat_covering_range } } count units group _runner, round (_runner distance2D _dest)];
	};
	_this call CW_cue
};
["CAManBase", "FiredMan", {
	params ["_who", "", "", "", "", "", "_projectile"];
	private _c = (_who getVariable ["bcombat_fire_state", createHashMap]) getOrDefault ["covering", []];
	if (count _c < 2 || { (_c select 1) <= 0 } || { isNil { _who getVariable "bcombat_suppress_burst" } } || { isNull _projectile }) exitWith {};
	private _from = getPosASL _projectile;
	private _dir = vectorNormalized velocity _projectile;
	private _min = 1e9;
	{
		if (_x != _who && { alive _x } && { side group _x == side group _who }) then {
			private _rel = ((getPosASL _x) vectorAdd [0, 0, [1.0, 0.35] select (stance _x == "PRONE")]) vectorDiff _from;
			private _along = _rel vectorDotProduct _dir;
			if (_along > 0 && { _along < 400 }) then { _min = _min min vectorMagnitude (_rel vectorDiff (_dir vectorMultiply _along)); };
		};
	} forEach allUnits;
	diag_log text format ["[CW] round t=%1 who=%2 place=%3 miss=%4", time toFixed 1, netId _who, !isNil { _who getVariable "bcombat_covering_point" }, ([-1, _min] select (_min < 10)) toFixed 2];
}] call CBA_fnc_addClassEventHandler;
CW_offer = bcombat_fnc_covering_offer;
bcombat_fnc_covering_offer = {
	params ["_s", "_runner"];
	private _u = _s get "unit";
	private _cmd = currentCommand _u;
	private _why = switch (true) do {
		case (!([_u] call bcombat_fnc_may_give_covering_fire)): { "not permitted" };
		case (!([_u] call bcombat_fnc_covering_ammo)): { "ammunition" };
		case (time < (_u getVariable ["bcombat_covering_next", -1])): { "resting" };
		case (_s get "level" > 30 + 30 * (_s get "bold")): { "suppressed" };
		case (vectorMagnitude velocity _u >= 0.5): { "moving" };
		case ([_u] call bcombat_fnc_is_stopped || { [_u, true] call bcombat_fnc_is_command_busy }): { "ordered" };
		case !(_cmd in ["", "ATTACK"] || { _cmd == "STOP" && { _s get "held" } }): { "command " + _cmd };
		case ([_u] call bcombat_fnc_scout_active || { !([_u] call bcombat_fnc_is_in_detail_range) }): { "scouting or far" };
		case (!alive _runner || { vectorMagnitude velocity _runner < 1.5 } || { !([_u, _runner] call bcombat_fnc_covering_perceives) }): { "does not see the run" };
		default { "weighs a threat" };
	};
	diag_log text format ["[CW] look t=%1 who=%2 why=%3", time toFixed 1, netId _u, _why];
	_this call CW_offer
};
CW_open = bcombat_fnc_covering_point_open;
bcombat_fnc_covering_point_open = {
	params ["_unit", "_aimASL", "_threat"];
	private _eye = eyePos _unit;
	private _show = {
		params ["_lod"];
		private _h = lineIntersectsSurfaces [_eye, _aimASL, _unit, _threat, true, 1, _lod, "NONE"];
		if (_h isEqualTo []) exitWith { ["open", "", ""] };
		private _p = _h select 0 select 0;
		private _o = _h select 0 select 2;
		[(_eye distance _p) toFixed 1, (_aimASL distance _p) toFixed 1, if (isNull _o) then { "ground" } else { typeOf _o }]
	};
	private _open = _this call CW_open;
	diag_log text format ["[CW] line t=%1 who=%2 open=%3 round=%4 eye=%5 range=%6 stance=%7", time toFixed 1, netId _unit, _open,
		["FIRE"] call _show, ["VIEW"] call _show, round (_eye distance _aimASL), stance _unit];
	_open
};
