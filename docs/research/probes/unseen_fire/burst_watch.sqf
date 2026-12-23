// Follows every suppressive burst bCombat lays (bcombat_fnc_suppress) and logs what it fired. Executed once per
// machine before the fight or the lanes; run.py packs it with the lane probe, burst_fight.sh puts it into a benchmark.
//
// It only looks: the three wrapped functions run the originals with the same arguments and return their result, no
// soldier gets a command or a variable, and no random number is drawn. Its own state lives in the BW_ globals.
//
// [BW] burst   one row a burst, written 3 s after its time is up:
//   from      return (bcombat_fnc_react_return_fire), task (bcombat_fnc_task_fire_engage) or direct
//   prio      the running task's priority (-1: none)            vol    the voluntary comparison chose this burst
//   view      bcombat_fnc_visibility of the enemy at the call; the function counts him seen above 0.5
//   age err   the soldier's own knowledge: seconds since he last saw the enemy, and the engine's position error
//   off       how far the remembered place lies from the enemy (for the reader only)       range   to that place
//   dur held  the burst's length and how long its record lived
//   before in after    his rounds in the dur seconds before it, while it was held, and in the 3 s after dur
//   shots     time:degrees off the aim:closest line to a friendly within 10 m (-1: none), a round each, held or after
//   seen      seconds until he had the enemy in view (-1: never while it ran)
//   hard eye  what the line to the place meets first, for rounds and for the eye: metres from the shooter, metres
//             short of the place, or open
//   turn      degrees from where the rifle points to the place  asg    assigned target: none, enemy or other
//   blocked   the line-of-fire safety held his fire at some time while it ran
// [BW] refused   a call that laid nothing, with the first rule that refused it
// [BW] total     every 10 s: all rounds of the primary weapon, by side, since the start
BW_id = 0;
BW_live = [];
BW_last = createHashMap;
BW_total = createHashMap;
BW_tick = 0;
BW_orig = createHashMapFromArray [
	["suppress", bcombat_fnc_suppress], ["return", bcombat_fnc_react_return_fire], ["engage", bcombat_fnc_task_fire_engage]
];
BW_first = {
	params ["_unit", "_enemy", "_to", "_lod"];
	private _eye = eyePos _unit;
	private _h = lineIntersectsSurfaces [_eye, _to, _unit, _enemy, true, 1, _lod, "NONE"];
	if (_h isEqualTo []) exitWith { "open" };
	format ["%1:%2", (_eye distance (_h select 0 select 0)) toFixed 1, (_to distance (_h select 0 select 0)) toFixed 1]
};
BW_emit = {
	params ["_b"];
	private _dur = _b get "dur";
	private _held = _b get "held";
	private _shots = _b get "shots";
	diag_log text format ["[BW] burst %1", ((_b get "row") + [
		["held", _held toFixed 2], ["in", { (_x select 0) <= _held + 0.05 } count _shots], ["after", { (_x select 0) > _held + 0.05 } count _shots],
		["seen", (_b get "seen") toFixed 1], ["blocked", _b get "blocked"], ["stance", _b get "stance"], ["endCmd", [currentCommand (_b get "unit"), "-"] select (currentCommand (_b get "unit") == "")],
		["shots", (_shots apply { format ["%1:%2:%3", (_x select 0) toFixed 2, (_x select 1) toFixed 1, (_x select 2) toFixed 2] }) joinString ";"]
	] apply { format ["%1=%2", _x select 0, _x select 1] }) joinString " "];
};
bcombat_fnc_react_return_fire = { private _BW_from = "return"; _this call (BW_orig get "return") };
bcombat_fnc_task_fire_engage = { private _BW_from = "task"; _this call (BW_orig get "engage") };
bcombat_fnc_suppress = {
	params [["_unit", objNull], ["_enemy", objNull], ["_duration", -1]];
	private _tk = _unit targetKnowledge _enemy;
	private _view = [_unit, _enemy] call bcombat_fnc_visibility;
	private _asg = assignedTarget _unit;
	private _ok = _this call (BW_orig get "suppress");
	private _from = if (isNil "_BW_from") then { "direct" } else { _BW_from };
	private _seen = _view > bcombat_visibility_threshold;
	private _age = if ((_tk select 2) < 0) then { -1 } else { time - (_tk select 2) };
	if !(_ok isEqualTo true) exitWith {
		private _why = switch (true) do {
			case (!isNull _asg && { _asg != _enemy }): { "assigned_elsewhere" };
			case (_age < 0 || { _age >= bcombat_target_memory_seconds }): { "knowledge_too_old" };
			case !([_unit] call bcombat_fnc_may_open_fire): { "may_not_fire" };
			default { "line_or_other" };
		};
		diag_log text format ["[BW] refused t=%1 who=%2 from=%3 view=%4 age=%5 why=%6", time toFixed 1, netId _unit, _from, _view toFixed 2, _age toFixed 1, _why];
		_ok
	};
	private _mem = _tk select 6;
	private _place = [_mem select 0, _mem select 1, (_mem select 2) max ((getTerrainHeightASL _mem) + 1.0)];
	private _aim = if (_seen) then { aimPos _enemy } else { _place };
	private _dur = (_unit getVariable ["bcombat_lof_suppress_until", time]) - time;
	private _state = _unit getVariable ["bcombat_fire_state", createHashMap];
	private _to = vectorNormalized (_aim vectorDiff (eyePos _unit));
	private _was = BW_last getOrDefault [netId _unit, []];
	BW_id = BW_id + 1;
	// A burst laid over one still followed closes the older one's books.
	{ if ((_x get "unit") == _unit) then { if ((_x get "held") < 0) then { _x set ["held", time - (_x get "t0")]; }; _x set ["last", time]; }; } forEach BW_live;
	BW_live pushBack createHashMapFromArray [
		["unit", _unit], ["enemy", _enemy], ["t0", time], ["dur", _dur], ["last", time + _dur + 3], ["until", time + _dur], ["aim", _aim],
		["shots", []], ["held", -1], ["seen", [-1, 0] select _seen], ["blocked", false], ["stance", (stance _unit) select [0, 2]],
		["row", [["id", BW_id], ["t", time toFixed 1], ["who", netId _unit], ["side", side group _unit], ["mg", [currentWeapon _unit] call bcombat_fnc_is_mgun], ["from", _from],
			["prio", if ([_unit] call bcombat_fnc_has_task) then { (_unit getVariable ["bcombat_task", []]) param [2, -1] } else { -1 }],
			["vol", _from == "task" && { "voluntaryBurst" in _state }], ["view", _view toFixed 2], ["age", _age toFixed 1], ["err", (_tk select 5) toFixed 1],
			["off", (_enemy distance2D _mem) toFixed 1], ["range", round (_unit distance2D _aim)], ["dur", _dur toFixed 2],
			["before", { _x > time - _dur } count _was], ["hard", [_unit, _enemy, _place, "FIRE"] call BW_first], ["eye", [_unit, _enemy, _place, "VIEW"] call BW_first],
			["turn", round acos ((((_unit weaponDirection currentWeapon _unit) vectorDotProduct _to) max -1) min 1)],
			["asg", ["other", "enemy", "none"] select (if (isNull _asg) then { 2 } else { [0, 1] select (_asg == _enemy) })],
			["cmd", [currentCommand _unit, "-"] select (currentCommand _unit == "")], ["speed", (vectorMagnitude velocity _unit) toFixed 1],
			["level", _unit getVariable ["bcombat_suppression_level", 0]], ["ammo", _unit ammo currentWeapon _unit]]]
	];
	_ok
};
["CAManBase", "FiredMan", {
	params ["_who", "_weapon", "", "", "", "", "_projectile"];
	if (_weapon != primaryWeapon _who || { isNull _projectile } || { !local _who }) exitWith {};
	private _side = str side group _who;
	BW_total set [_side, (BW_total getOrDefault [_side, 0]) + 1];
	private _was = BW_last getOrDefault [netId _who, []];
	_was pushBack time;
	if (count _was > 40) then { _was deleteAt 0; };
	BW_last set [netId _who, _was];
	private _b = BW_live select { (_x get "unit") == _who && { time <= (_x get "last") } };
	if (_b isEqualTo []) exitWith {};
	_b = _b select (count _b - 1);
	private _from = getPosASL _projectile;
	private _dir = vectorNormalized velocity _projectile;
	private _off = acos (((_dir vectorDotProduct vectorNormalized ((_b get "aim") vectorDiff _from)) max -1) min 1);
	private _min = 1e9;
	{
		if (_x != _who && { alive _x } && { side group _x == side group _who }) then {
			private _rel = ((getPosASL _x) vectorAdd [0, 0, [1.0, 0.35] select (stance _x == "PRONE")]) vectorDiff _from;
			private _along = _rel vectorDotProduct _dir;
			if (_along > 0 && { _along < 400 }) then { _min = _min min vectorMagnitude (_rel vectorDiff (_dir vectorMultiply _along)); };
		};
	} forEach allUnits;
	(_b get "shots") pushBack [time - (_b get "t0"), _off, [-1, _min] select (_min < 10)];
}] call CBA_fnc_addClassEventHandler;
BW_pfh = [{
	if (time - BW_tick >= 10) then {
		BW_tick = time;
		diag_log text format ["[BW] total t=%1 %2", time toFixed 0, ((keys BW_total) apply { format ["%1=%2", _x, BW_total get _x] }) joinString " "];
	};
	if (BW_live isEqualTo []) exitWith {};
	{
		private _b = _x;
		private _unit = _b get "unit";
		private _since = time - (_b get "t0");
		if ((_b get "held") < 0) then {
			private _rec = _unit getVariable "bcombat_suppress_burst";
			if (isNil "_rec" || { !alive _unit } || { time >= (_b get "until") } || { abs ((_rec select 1) - (_b get "until")) > 0.01 }) then {
				_b set ["held", _since min (_b get "dur")];
			} else {
				if ((_b get "seen") < 0 && { [_unit, _b get "enemy"] call bcombat_fnc_is_visible }) then { _b set ["seen", _since]; };
				if (_unit getVariable ["bcombat_lof_blocked", false]) then { _b set ["blocked", true]; };
			};
		};
	} forEach BW_live;
	{ [_x] call BW_emit; } forEach (BW_live select { time > (_x get "last") });
	BW_live = BW_live select { time <= (_x get "last") };
}, 0.05] call CBA_fnc_addPerFrameHandler;
diag_log text format ["[BW] start burst lengths rifle, machine gun=%1 range=%2 memory=%3", bcombat_suppressive_fire_duration, bcombat_suppressive_fire_distance, bcombat_target_memory_seconds];
