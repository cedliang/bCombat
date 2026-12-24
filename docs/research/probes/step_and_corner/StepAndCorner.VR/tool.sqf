// The prototype's tools: a driven step that ends where it was asked to, and the lean. Research code, used by the lanes and
// by the mission to watch. It needs neither bCombat nor CBA, and takes nothing from either.
//
// What the engine does, as survey.sqf and fire.sqf measured it (Arma 3 2.22, B_Soldier_F):
// - A soldier on a server is moved on every 0.1 s within about 100 m of a client and every 0.2 s beyond, whatever the
//   frame rate. Between two such updates his place does not change. A stride therefore advances in jumps of its speed
//   times that interval: 0.09 or 0.18 m for the kneeling walk sideways.
// - A stride asked for with playMoveNow shows as his animation at his next update and moves him from the one after.
// - A stop asked for in the frame of an update takes hold at the next update: he makes one more jump and then stands. There
//   is no slide. Asked for later between two updates it can take one update more.
// - A stop asked for before the stride shows cancels the stride, or lets it make its first jump only.
// - He does not fire while a stride plays that was asked for by script, in any gait. He fires again about 0.7 s after the
//   stop was asked for.
// - A stop given with switchMove takes hold in the same frame and he goes no further. The other machines see it. His pose
//   changes without a passage, which is for an eye to judge: the option "stopBy" chooses.
// - One playMoveNow plays one cycle of the stride and then stops by itself: 1.6 m for the kneeling walk sideways, 2.9 m
//   for the standing one, 0.6 m for the crawl.
//
// SCT_step_start [unit, mark ASL, facing afterwards or -1, options] starts a step and returns its record, a HashMap whose
// "result" is "" while it runs. One handler moves every running step on, once a frame.

SCT_stops = createHashMapFromArray [
	["stand", "amovpercmstpsraswrfldnon"],
	["kneel", "amovpknlmstpsraswrfldnon"],
	["prone", "amovppnemstpsraswrfldnon"]
];
// Strides by stance and gait: [bearing of travel from the way he faces (to his right is positive), animation, m/s].
// Bearings and speeds are measured, not read from the names.
SCT_strides = createHashMapFromArray [
	["stand", createHashMapFromArray [
		["walk", [[-90, "AmovPercMwlkSrasWrflDl", 1.10], [90, "AmovPercMwlkSrasWrflDr", 1.10], [180, "AmovPercMwlkSrasWrflDb", 0.96],
			[-134, "AmovPercMwlkSrasWrflDbl", 0.96], [135, "AmovPercMwlkSrasWrflDbr", 0.96], [0, "AmovPercMwlkSrasWrflDf", 1.38],
			[-43, "AmovPercMwlkSrasWrflDfl", 1.38], [42, "AmovPercMwlkSrasWrflDfr", 1.38]]],
		["tac", [[-90, "AmovPercMtacSrasWrflDl", 2.43], [90, "AmovPercMtacSrasWrflDr", 2.43], [180, "AmovPercMtacSrasWrflDb", 2.12],
			[-136, "AmovPercMtacSrasWrflDbl", 2.13], [135, "AmovPercMtacSrasWrflDbr", 2.13], [0, "AmovPercMtacSrasWrflDf", 3.04],
			[-45, "AmovPercMtacSrasWrflDfl", 3.04], [43, "AmovPercMtacSrasWrflDfr", 3.04]]]
	]],
	["kneel", createHashMapFromArray [
		["walk", [[-90, "AmovPknlMwlkSrasWrflDl", 0.91], [90, "AmovPknlMwlkSrasWrflDr", 0.91], [180, "AmovPknlMwlkSrasWrflDb", 0.80],
			[-135, "AmovPknlMwlkSrasWrflDbl", 0.80], [134, "AmovPknlMwlkSrasWrflDbr", 0.80], [0, "AmovPknlMwlkSrasWrflDf", 1.08],
			[-46, "AmovPknlMwlkSrasWrflDfl", 1.08], [45, "AmovPknlMwlkSrasWrflDfr", 1.08]]],
		["tac", [[-90, "AmovPknlMtacSrasWrflDl", 2.03], [90, "AmovPknlMtacSrasWrflDr", 1.99], [180, "AmovPknlMtacSrasWrflDb", 1.78],
			[-134, "AmovPknlMtacSrasWrflDbl", 1.78], [135, "AmovPknlMtacSrasWrflDbr", 1.78], [0, "AmovPknlMtacSrasWrflDf", 2.28],
			[-45, "AmovPknlMtacSrasWrflDfl", 2.28], [44, "AmovPknlMtacSrasWrflDfr", 2.27]]]
	]],
	["prone", createHashMapFromArray [
		["walk", [[-90, "AmovPpneMrunSlowWrflDl", 0.36], [90, "AmovPpneMrunSlowWrflDr", 0.46], [180, "AmovPpneMrunSlowWrflDb", 0.42],
			[-135, "AmovPpneMrunSlowWrflDbl", 0.55], [139, "AmovPpneMrunSlowWrflDbr", 0.46], [0, "AmovPpneMrunSlowWrflDf", 0.62],
			[-45, "AmovPpneMrunSlowWrflDfl", 0.44], [40, "AmovPpneMrunSlowWrflDfr", 0.76]]]
	]]
];
// How fast a soldier at rest is turned, in degrees a second: the shipped hop's rate for a man who stands.
SCT_turn_rate = 300;
// A mark nearer than this is where he stands already.
SCT_step_min = 0.06;

SCT_angle = { params ["_a", "_b"]; ((_a - _b + 540) mod 360) - 180 };

// How long the engine lets pass between two moves of this soldier, in seconds. What his last step showed is believed for
// a minute. Otherwise it is a guess from what the lanes measured on a server: 0.1 s within 100 m of a client's own
// soldier, 0.2 s beyond. On a machine with a screen the lanes could measure nothing; the guess there is every frame, and
// the first jump of a step corrects it.
SCT_gap = {
	params ["_unit"];
	(_unit getVariable ["SCT_gap", [0, -1e9]]) params ["_gap", "_at"];
	if (time - _at < 60) exitWith { _gap };
	if (hasInterface) exitWith { 0.02 };
	[0.2, 0.1] select (((allPlayers + (entities "HeadlessClient_F")) findIf { _x != _unit && { (_x distance2D _unit) < 100 } }) >= 0)
};
// How long a stride goes on after its stop was asked for in the frame of a move, in seconds, by stance and by the
// interval's class. It starts as what the lanes found (about 0.2 s on his feet whatever the interval, twice that on his
// belly) and follows what the steps on this machine show.
SCT_runOn = createHashMapFromArray [["stand frame", 0.2], ["stand near", 0.19], ["stand far", 0.22], ["kneel frame", 0.2], ["kneel near", 0.19], ["kneel far", 0.22],
	["prone frame", 0.4], ["prone near", 0.4], ["prone far", 0.4]];
SCT_gap_class = { params ["_gap", "_stance"]; _stance + " " + (if (_gap < 0.06) then { "frame" } else { ["far", "near"] select (_gap < 0.15) }) };

// The stance his animation shows, if it is the rifle stop of one: "stand", "kneel", "prone", else "". With _leaned a settled lean
// counts as its stance: a stride can be asked for straight out of it.
SCT_stance = {
	params ["_unit", ["_leaned", false]];
	private _a = toLowerANSI (animationState _unit);
	private _found = "";
	{ if (_y == _a) exitWith { _found = _x; }; } forEach SCT_stops;
	if (_leaned && { _found == "" }) then { { if ((_y get "R") select 1 == _a || { (_y get "L") select 1 == _a }) exitWith { _found = _x; }; } forEach SCT_leans; };
	_found
};

// Why this soldier may not be driven now, "" if he may. A played animation ignores every lock a mission can set, so the
// tool reads them itself. _command is the order he must be under, or an array of those he may be under: the caller's own,
// a hold's STOP as a rule. "" asks for none. A feature the caller has switched off itself stands in the soldier's variable
// "SCT_own" and does not count.
SCT_order_ok = {
	params ["_unit", "_command"];
	_command isEqualTo "" || { if (_command isEqualType []) then { currentCommand _unit in _command } else { currentCommand _unit == _command } }
};
SCT_locked = {
	params ["_unit", ["_command", "STOP"]];
	if (isNull _unit || { !alive _unit } || { !local _unit }) exitWith { "not ours" };
	if (isPlayer _unit || { !isNull (remoteControlled _unit) }) exitWith { "player" };
	if (!isNull objectParent _unit) exitWith { "vehicle" };
	if !(lifeState _unit in ["HEALTHY", "INJURED"]) exitWith { "incapacitated" };
	if (captive _unit) exitWith { "captive" };
	private _why = "";
	private _own = _unit getVariable ["SCT_own", []];
	{ if !(_unit checkAIFeature _x || { _x in _own }) exitWith { _why = _x + " locked"; }; } forEach ["MOVE", "PATH", "ANIM"];
	if (_why != "") exitWith { _why };
	if ((getForcedSpeed _unit) == 0) exitWith { "speed zero" };
	if !([_unit, _command] call SCT_order_ok) exitWith { "order " + currentCommand _unit };
	if (currentWeapon _unit == "" || { currentWeapon _unit != primaryWeapon _unit }) exitWith { "weapon" };
	if ((_unit getHitPointDamage "hitLegs") >= 0.5 || { !canMove _unit }) exitWith { "legs" };
	""
};

// --- the ground a step uses ---------------------------------------------------------------------------------------------
// A played animation runs through walls and men. So before a step: nothing solid in a lane a body wide from where he
// stands to one jump past the mark, no man in it, no ledge and no water, and both ends on the terrain itself.

SCT_ray_blocked = {
	params ["_a", "_b", "_unit"];
	([[_a, _b], [_b, _a]] findIf {
		((lineIntersectsSurfaces (_x + [_unit, objNull, true, 4, "GEOM", "NONE"])) findIf { !((_x select 2) isKindOf "CAManBase") }) >= 0
	}) >= 0
};
// Rays alone miss some walls (bCombat's hop found the long faces of a concrete wall open to them), so the boxes of the
// things nearby are asked as well: does the lane, widened by _half, cross a box at body height?
SCT_box_blocked = {
	params ["_unit", "_fromASL", "_toASL", "_half"];
	private _mid = ASLToAGL ((_fromASL vectorAdd _toASL) vectorMultiply 0.5);
	private _z = (getTerrainHeightASL _fromASL) min (getTerrainHeightASL _toASL);
	private _a0 = ASLToAGL _fromASL;
	private _b0 = ASLToAGL _toASL;
	((nearestObjects [_mid, [], (_fromASL distance2D _toASL) / 2 + 8, true]) findIf {
		private _o = _x;
		if (_o == _unit || { _o isKindOf "CAManBase" } || { !isNull objectParent _o }) then { false } else {
			(boundingBoxReal [_o, "Geometry"]) params ["_mn", "_mx", "_r"];
			if (_r < 0.05) then { false } else {
				private _top = (_o modelToWorldWorld [0, 0, _mx select 2]) select 2;
				private _bot = (_o modelToWorldWorld [0, 0, _mn select 2]) select 2;
				if ((_top max _bot) < _z + 0.35 || { (_top min _bot) > _z + 1.8 }) then { false } else {
					private _a = _o worldToModel _a0;
					private _b = _o worldToModel _b0;
					private _dx = (_b select 0) - (_a select 0);
					private _dy = (_b select 1) - (_a select 1);
					private _t0 = 0;
					private _t1 = 1;
					private _hit = true;
					{
						_x params ["_p", "_q"];
						if (_p == 0) then { if (_q < 0) then { _hit = false; }; } else {
							private _t = _q / _p;
							if (_p < 0) then { _t0 = _t0 max _t; } else { _t1 = _t1 min _t; };
							if (_t0 > _t1) then { _hit = false; };
						};
						if (!_hit) exitWith {};
					} forEach [
						[-_dx, (_a select 0) - ((_mn select 0) - _half)], [_dx, ((_mx select 0) + _half) - (_a select 0)],
						[-_dy, (_a select 1) - ((_mn select 1) - _half)], [_dy, ((_mx select 1) + _half) - (_a select 1)]
					];
					_hit
				};
			};
		};
	}) >= 0
};
// "" if the lane from _fromASL to _toASL is free for a body of _heights, else what is in it. _boxes false leaves the box
// test out: beside the very wall he hides behind, its box widened by a body's half width would always refuse him.
SCT_lane = {
	params ["_unit", "_fromASL", "_toASL", "_heights", ["_half", 0.3], ["_boxes", true]];
	private _len = _fromASL distance2D _toASL;
	if (_len < 0.02) exitWith { "" };
	if (surfaceIsWater _fromASL || { surfaceIsWater _toASL }) exitWith { "water" };
	private _fz = getTerrainHeightASL _fromASL;
	private _tz = getTerrainHeightASL _toASL;
	if (abs ((_fromASL select 2) - _fz) > 0.35) exitWith { "off terrain" };
	if (abs (_tz - _fz) > 0.3 * (_len max 1)) exitWith { "ledge" };
	private _fwd = [((_toASL select 0) - (_fromASL select 0)) / _len, ((_toASL select 1) - (_fromASL select 1)) / _len, 0];
	private _right = [_fwd select 1, -(_fwd select 0), 0];
	private _mid = [((_fromASL select 0) + (_toASL select 0)) / 2, ((_fromASL select 1) + (_toASL select 1)) / 2];
	private _man = (_mid nearEntities [["CAManBase"], _len / 2 + _half + 0.6]) findIf {
		if (_x == _unit || { !alive _x }) then { false } else {
			private _rel = (getPosASL _x) vectorDiff _fromASL;
			private _along = _rel vectorDotProduct _fwd;
			_along > -(_half + 0.3) && { _along < _len + _half + 0.3 } && { abs (_rel vectorDotProduct _right) < _half + 0.35 }
		}
	};
	if (_man >= 0) exitWith { "man" };
	if (_boxes && { [_unit, _fromASL, _toASL, _half] call SCT_box_blocked }) exitWith { "box" };
	private _blocked = false;
	{
		private _lat = _right vectorMultiply _x;
		private _a = [(_fromASL select 0) + (_lat select 0), (_fromASL select 1) + (_lat select 1), _fz];
		private _b = [(_toASL select 0) + (_lat select 0), (_toASL select 1) + (_lat select 1), _tz];
		{ if ([_a vectorAdd [0, 0, _x], _b vectorAdd [0, 0, _x], _unit] call SCT_ray_blocked) exitWith { _blocked = true; }; } forEach _heights;
		if (_blocked) exitWith {};
	} forEach [0, -_half / 2, _half / 2, -_half, _half];
	["", "solid"] select _blocked
};
SCT_heights = createHashMapFromArray [["stand", [0.3, 0.8, 1.3, 1.7]], ["kneel", [0.3, 0.8, 1.2]], ["prone", [0.15, 0.35]]];

// --- the step ------------------------------------------------------------------------------------------------------------

// A dry run: which stride would take him from where he stands to _markASL, and is its ground free? Changes nothing.
// _facing is the way he should face while he steps, -1 for the way he faces now. The stride whose bearing lies nearest to
// that of the mark is chosen, and he is turned by the rest, at most 22.5 degrees with eight strides, 45 where a stance has
// fewer. Returns a HashMap: "why" is "" if he may step.
SCT_step_plan = {
	params ["_unit", "_markASL", ["_facing", -1], ["_gait", "walk"], ["_command", "STOP"], ["_boxes", true]];
	private _plan = createHashMapFromArray [["why", ""], ["mark", _markASL], ["at", time]];
	private _why = [_unit, _command] call SCT_locked;
	if (_why != "") exitWith { _plan set ["why", _why]; _plan };
	private _stance = [_unit, true] call SCT_stance;
	if (_stance == "") exitWith { _plan set ["why", "pose"]; _plan };
	private _missionStance = toLowerANSI (unitPos _unit);
	if !(_missionStance in ["auto", ["up", "middle", "down"] select (["stand", "kneel", "prone"] find _stance)]) exitWith { _plan set ["why", "mission stance"]; _plan };
	private _from = getPosASL _unit;
	private _dist = _from distance2D _markASL;
	_plan set ["from", _from];
	_plan set ["dist", _dist];
	_plan set ["stance", _stance];
	if (_facing < 0) then { _facing = getDir _unit; };
	private _bearing = [_from getDir _markASL, _facing] call SCT_angle;
	private _strides = (SCT_strides get _stance) getOrDefault [_gait, (SCT_strides get _stance) get "walk"];
	private _best = [];
	private _least = 1e9;
	{ private _off = abs ([_bearing, _x select 0] call SCT_angle); if (_off < _least) then { _least = _off; _best = _x; }; } forEach _strides;
	_best params ["_offset", "_anim", "_speed"];
	_plan set ["anim", _anim];
	_plan set ["animL", toLowerANSI _anim];
	_plan set ["offset", _offset];
	_plan set ["speed", _speed];
	_plan set ["heading", ((_from getDir _markASL) - _offset + 360) mod 360];
	_plan set ["facing", _facing];
	_plan set ["stop", SCT_stops get _stance];
	// A mark nearer than half a jump is where he stands already: a step could only carry him past it.
	private _gap = [_unit] call SCT_gap;
	_plan set ["gap", _gap];
	if (_dist < (SCT_step_min max (0.5 * _gap * _speed))) exitWith { _plan set ["why", "there"]; _plan };
	// One jump more than asked is the most he overruns: 0.2 s of the stride.
	private _fwd = (_markASL vectorDiff _from) vectorMultiply (1 / _dist);
	_fwd set [2, 0];
	private _end = _markASL vectorAdd (_fwd vectorMultiply (0.2 * _speed + 0.05));
	_end set [2, getTerrainHeightASL _end];
	_plan set ["end", _end];
	_plan set ["why", [_unit, _from, _end, SCT_heights get _stance, 0.3, _boxes] call SCT_lane];
	_plan
};

SCT_steps = [];
SCT_step_eh = -1;

// Starts the step of a plan and returns its record. The plan is made again if it is older than half a second or he has
// moved. _options: "command" (the order he must stay under, default "STOP"), "gait", "boxes", "turnBack" (face _facing
// again afterwards, default true), "again" (how often a step that missed its mark is taken once more, default 1), "stopBy"
// ("move" for playMoveNow of the stop, "switch" for switchMove of it, default SCT_stop_by).
if (isNil "SCT_stop_by") then { SCT_stop_by = "move"; };
SCT_ask_stop = {
	params ["_unit", "_rec"];
	private _stop = (_rec get "plan") get "stop";
	if ((_rec get "stopBy") == "switch") then { _unit switchMove _stop; } else { _unit playMoveNow _stop; };
};
SCT_step_start = {
	params ["_unit", "_markASL", ["_facing", -1], ["_options", createHashMap]];
	private _command = _options getOrDefault ["command", "STOP"];
	private _plan = [_unit, _markASL, _facing, _options getOrDefault ["gait", "walk"], _command, _options getOrDefault ["boxes", true]] call SCT_step_plan;
	private _rec = createHashMapFromArray [["unit", _unit], ["plan", _plan], ["result", _plan get "why"], ["state", "turn"], ["start", time],
		["command", _command], ["turnBack", _options getOrDefault ["turnBack", true]], ["mark", _markASL], ["from", getPosASL _unit],
		["pos", getPosASL _unit], ["jump", 0], ["jumps", 0], ["jumpAt", -1], ["stops", 0], ["stopAt", -1], ["orderAt", -1], ["shownAt", -1],
		["firstAt", -1], ["restAt", -1], ["orders", 0], ["stillAt", time], ["turnAt", time], ["moveOff", false], ["gap", _plan getOrDefault ["gap", 0.2]],
		["stopPos", []], ["stopOnJump", false], ["stopShown", -1], ["again", _options getOrDefault ["again", 1]], ["gait", _options getOrDefault ["gait", "walk"]],
		["boxes", _options getOrDefault ["boxes", true]], ["stopBy", _options getOrDefault ["stopBy", SCT_stop_by]]];
	if ((_plan get "why") != "") exitWith { _rec set ["end", time]; _rec };
	_unit setVariable ["SCT_step", _rec];
	SCT_steps pushBack _rec;
	if (SCT_step_eh < 0) then { SCT_step_eh = addMissionEventHandler ["EachFrame", { call SCT_steps_tick; }]; };
	_rec
};

// Ends a running step now: the stop is asked for, and the record closes with _why once he stands. He is back at rest
// within two of the engine's updates, 0.2 to 0.4 s.
SCT_step_stop = {
	params ["_unit", ["_why", "stopped"]];
	private _rec = _unit getVariable "SCT_step";
	if (isNil "_rec" || { (_rec get "result") != "" }) exitWith {};
	_rec set ["abort", _why];
};

SCT_step_end = {
	params ["_rec", "_result"];
	private _unit = _rec get "unit";
	_rec set ["result", _result];
	_rec set ["end", time];
	if (!isNull _unit) then {
		// MOVE goes back only if this step took it, and only where the soldier still is ours.
		if ((_rec get "moveOff") && { local _unit }) then { _unit enableAI "MOVE"; };
		_unit setVariable ["SCT_step", nil];
		private _at = getPosASL _unit;
		private _mark = _rec get "mark";
		_rec set ["error", _at distance2D _mark];
		_rec set ["moved", _at distance2D (_rec get "from")];
		// What this step showed is kept for the next: the interval between his moves, and how far the stride ran on.
		if ((_rec get "jumps") >= 2 && { (_rec get "stopOnJump") }) then { _unit setVariable ["SCT_gap", [_rec get "gap", time]]; };
		if ((_rec get "stopOnJump") && { _result == "arrived" } && { (_rec get "stopBy") != "switch" }) then {
			private _class = [_rec get "gap", (_rec get "plan") get "stance"] call SCT_gap_class;
			private _ran = ((_at distance2D (_rec get "stopPos")) / ((_rec get "plan") get "speed")) min 0.8;
			_rec set ["ranOn", _ran];
			// One stop in twenty-five takes an interval longer than the others. It is not to move the measure much.
			SCT_runOn set [_class, 0.85 * (SCT_runOn get _class) + 0.15 * _ran];
		};
	};
};

SCT_turn_toward = {
	params ["_unit", "_rec", "_want"];
	private _dir = getDir _unit;
	private _diff = [_want, _dir] call SCT_angle;
	private _step = (SCT_turn_rate * ((time - (_rec get "turnAt")) min 0.05)) min 15;
	_rec set ["turnAt", time];
	if (abs _diff <= 0.5) exitWith { true };
	_dir = _dir + ((_diff min _step) max -_step);
	_unit setVectorDir [sin _dir, cos _dir, 0];
	abs _diff <= _step
};

SCT_steps_tick = {
	{
		private _rec = _x;
		private _unit = _rec get "unit";
		private _plan = _rec get "plan";
		private _now = time;
		if (isNull _unit || { !alive _unit } || { !local _unit }) then { [_rec, "lost"] call SCT_step_end; continue; };
		private _pos = getPosASL _unit;
		private _moved = _pos distance2D (_rec get "pos");
		private _jumped = _moved > 0.0005;
		if (_jumped) then {
			// The length of a jump is the stride's speed times the engine's interval, so a jump tells the interval.
			if ((_rec get "stopAt") < 0) then { _rec set ["gap", _moved / (_plan get "speed")]; };
			_rec set ["jump", _moved];
			_rec set ["jumps", (_rec get "jumps") + 1];
			_rec set ["jumpAt", _now];
			_rec set ["pos", _pos];
			_rec set ["stillAt", _now];
			if ((_rec get "firstAt") < 0) then { _rec set ["firstAt", _now]; };
		};
		private _anim = toLowerANSI (animationState _unit);
		private _state = _rec get "state";
		// A lock or an order that came while he steps ends the step at once.
		if (_state in ["wait", "go"] && { (_rec get "stopAt") < 0 } && { isNil { _rec get "abort" } }) then {
			private _why = "";
			{ if !(_unit checkAIFeature _x || { _x in (_unit getVariable ["SCT_own", []]) }) exitWith { _why = _x + " locked"; }; } forEach ["PATH", "ANIM"];
			if (_why == "" && { !([_unit, _rec get "command"] call SCT_order_ok) }) then { _why = "order " + currentCommand _unit; };
			if (_why == "" && { captive _unit || { !(lifeState _unit in ["HEALTHY", "INJURED"]) } || { isPlayer _unit } }) then { _why = "not ours"; };
			if (_why != "") then { _rec set ["abort", _why]; };
		};
		switch (_state) do {
			// Turned at rest until the stride points at the mark, then the stride is asked for.
			case "turn": {
				if !(isNil { _rec get "abort" }) exitWith { _rec set ["state", "face"]; };
				if ([_unit, _rec, _plan get "heading"] call SCT_turn_toward) then {
					if (_unit checkAIFeature "MOVE") then { _unit disableAI "MOVE"; _rec set ["moveOff", true]; };
					_unit playMoveNow (_plan get "anim");
					// One request is one cycle. A longer way gets a second one behind it.
					private _cycle = (_plan get "speed") * 1.5;
					if ((_plan get "dist") > _cycle) then { for "_i" from 1 to (ceil ((_plan get "dist") / _cycle)) do { _unit playMove (_plan get "anim"); }; };
					_rec set ["orderAt", _now];
					_rec set ["orders", (_rec get "orders") + 1];
					_rec set ["state", "wait"];
				};
			};
			// Asked for, not yet his animation.
			case "wait": {
				if (_anim == (_plan get "animL")) exitWith {
					_rec set ["shownAt", _now];
					_rec set ["state", "go"];
					// A mark one jump away or nearer: the stop now lets him make the first jump only.
					private _left = _pos distance2D (_rec get "mark");
					if (!isNil { _rec get "abort" } || { (_rec get "stopBy") != "switch" && { _left <= 1.5 * (_plan get "gap") * (_plan get "speed") } }) then {
						[_unit, _rec] call SCT_ask_stop;
						_rec set ["stopAt", _now];
						_rec set ["stopPos", _pos];
						_rec set ["stops", 1];
					};
				};
				if (_now - (_rec get "orderAt") > 0.8) then {
					// Whatever ends a step, he is turned back to the way he faced before it is handed back.
					if ((_rec get "orders") >= 2 || { !isNil { _rec get "abort" } }) exitWith {
						if (isNil { _rec get "abort" }) then { _rec set ["abort", "no start"]; };
						[_unit, _rec] call SCT_ask_stop;
						_rec set ["state", "face"];
						_rec set ["turnAt", _now];
					};
					_unit playMoveNow (_plan get "anim");
					_rec set ["orderAt", _now];
					_rec set ["orders", (_rec get "orders") + 1];
				};
			};
			case "go": {
				private _mark = _rec get "mark";
				private _stopAt = _rec get "stopAt";
				if (_stopAt < 0) then {
					// How far the mark still lies along the way he travels. The jump he has just made is the measure of the next.
					private _travel = (getDir _unit) + (_plan get "offset");
					private _left = ((_mark select 0) - (_pos select 0)) * sin _travel + ((_mark select 1) - (_pos select 1)) * cos _travel;
					private _jump = _rec get "jump";
					if (_jump <= 0) then { _jump = (_plan get "gap") * (_plan get "speed"); };
					private _ask = !isNil { _rec get "abort" };
					// Asked for in the frame of a jump, when what the stride still runs on would carry him to within half a
					// jump of the mark.
					private _ranOn = if ((_rec get "stopBy") == "switch") then { 0 } else { (SCT_runOn get ([_rec get "gap", _plan get "stance"] call SCT_gap_class)) * (_plan get "speed") };
					if (_jumped && { _left <= _ranOn + 0.5 * _jump }) then { _ask = true; _rec set ["stopOnJump", true]; };
					// Between two updates only when he is past the mark already, or the stride has run for too long.
					if (_left <= 0 || { _now - (_rec get "orderAt") > 2 + (_plan get "dist") / (_plan get "speed") * 1.5 }) then { _ask = true; };
					if (_ask) then {
						[_unit, _rec] call SCT_ask_stop;
						_rec set ["stopAt", _now];
						_rec set ["stopPos", _pos];
						_rec set ["stops", 1];
					} else {
						// Steered right after each jump, so that the stride goes on pointing at the mark.
						if (_jumped && { _left > 0.3 }) then {
							private _want = (_pos getDir _mark) - (_plan get "offset");
							private _diff = [_want, getDir _unit] call SCT_angle;
							if (abs _diff > 0.5) then {
								private _dir = (getDir _unit) + ((_diff min 17) max -17);
								_unit setVectorDir [sin _dir, cos _dir, 0];
							};
						};
					};
				} else {
					// The stop is asked for. It shows within two updates; if it does not, it is asked for once more.
					if (_anim != (_plan get "stop") && { _now - _stopAt > 0.45 * (_rec get "stops") } && { (_rec get "stops") < 4 }) then {
						[_unit, _rec] call SCT_ask_stop;
						_rec set ["stops", (_rec get "stops") + 1];
					};
					// His place follows his animation by one of the engine's moves: the last jump can come after the stop
					// shows. He is at rest when the stop has shown and he has stood still for more than one interval since.
					if (_anim == (_plan get "stop") && { (_rec get "stopShown") < 0 }) then { _rec set ["stopShown", _now]; };
					// After a switchMove nothing more comes.
					private _wait = if ((_rec get "stopBy") == "switch") then { 0 } else { 1.3 * (_rec get "gap") + 0.04 };
					if ((_rec get "stopShown") >= 0 && { _now - ((_rec get "stillAt") max (_rec get "stopShown")) >= _wait }) then {
						_rec set ["restAt", (_rec get "stillAt") max (_rec get "stopShown")];
						_rec set ["state", "face"];
						_rec set ["turnAt", _now];
					};
					if (_now - _stopAt > 3) then { _rec set ["abort", "no stop"]; _rec set ["state", "face"]; _rec set ["turnAt", _now]; };
				};
			};
			// At rest: turned to the way he is to face, and handed back. A step that ended more than six tenths of a jump
			// from its mark has made a jump too many or too few (one in ten of the single jumps does); it is taken once more
			// from where he stands.
			case "face": {
				private _far = (_pos distance2D (_rec get "mark")) > 0.62 * (_rec get "gap") * (_plan get "speed") + 0.02;
				if (_far && { isNil { _rec get "abort" } } && { (_rec get "again") > 0 }) exitWith {
					_rec set ["again", (_rec get "again") - 1];
					// The plan reads the locks, and MOVE is off by this step's own hand.
					if (_rec get "moveOff") then { _unit enableAI "MOVE"; _rec set ["moveOff", false]; };
					private _next = [_unit, _rec get "mark", _plan get "facing", _rec get "gait", _rec get "command", _rec get "boxes"] call SCT_step_plan;
					if ((_next get "why") != "") exitWith {};
					_rec set ["plan", _next];
					_rec set ["retried", (_rec getOrDefault ["retried", 0]) + 1];
					{ _rec set _x; } forEach [["state", "turn"], ["stopAt", -1], ["stopShown", -1], ["stops", 0], ["orders", 0], ["jump", 0], ["stopOnJump", false], ["turnAt", _now]];
				};
				private _done = !(_rec get "turnBack") || { [_unit, _rec, _plan get "facing"] call SCT_turn_toward };
				if (_done) then { [_rec, _rec getOrDefault ["abort", "arrived"]] call SCT_step_end; };
			};
		};
	} forEach SCT_steps;
	SCT_steps = SCT_steps select { (_x get "result") == "" };
	if (SCT_steps isEqualTo [] && { SCT_step_eh >= 0 }) then { removeMissionEventHandler ["EachFrame", SCT_step_eh]; SCT_step_eh = -1; };
};

// --- the lean -------------------------------------------------------------------------------------------------------------
// The game's own sideways adjustment, entered and left by its transitions: asked for as the settled state or by the
// AdjustR and AdjustL actions it holds his fire for seven seconds (docs/research/native_lateral_adjustment.md).
SCT_leans = createHashMapFromArray [
	["kneel", createHashMapFromArray [
		["R", ["AmovPknlMstpSrasWrflDnon_AadjPknlMstpSrasWrflDright", "aadjpknlmstpsraswrfldright", "AadjPknlMstpSrasWrflDright_AmovPknlMstpSrasWrflDnon"]],
		["L", ["AmovPknlMstpSrasWrflDnon_AadjPknlMstpSrasWrflDleft", "aadjpknlmstpsraswrfldleft", "AadjPknlMstpSrasWrflDleft_AmovPknlMstpSrasWrflDnon"]]
	]],
	["stand", createHashMapFromArray [
		["R", ["AmovPercMstpSrasWrflDnon_AadjPercMstpSrasWrflDright", "aadjpercmstpsraswrfldright", "AadjPercMstpSrasWrflDright_AmovPercMstpSrasWrflDnon"]],
		["L", ["AmovPercMstpSrasWrflDnon_AadjPercMstpSrasWrflDleft", "aadjpercmstpsraswrfldleft", "AadjPercMstpSrasWrflDleft_AmovPercMstpSrasWrflDnon"]]
	]]
];
// True for the leaned states and the transitions into and out of them.
SCT_leaned = { params ["_unit"]; private _a = toLowerANSI (animationState _unit); _a find "aadj" == 0 || { _a find "_aadj" >= 0 } };

// Leans him to _side ("R" or "L") from the rifle stop of his stance. Returns whether it was asked for.
SCT_lean_in = {
	params ["_unit", "_side", ["_command", "STOP"]];
	private _stance = [_unit] call SCT_stance;
	if !(_stance in SCT_leans) exitWith { false };
	if (([_unit, _command] call SCT_locked) != "") exitWith { false };
	_unit playMoveNow (((SCT_leans get _stance) get _side) select 0);
	_unit setVariable ["SCT_lean", [_stance, _side, time]];
	true
};
// Brings him back to the rifle stop he leaned from. _how: "action" is the stance's own action, "move" the exit transition.
SCT_lean_out = {
	params ["_unit", ["_how", "action"]];
	private _lean = _unit getVariable ["SCT_lean", []];
	if (_lean isEqualTo [] || { !alive _unit } || { !local _unit }) exitWith { false };
	_lean params ["_stance", "_side"];
	if (_how == "move") then { _unit playMoveNow (((SCT_leans get _stance) get _side) select 2); } else {
		_unit playActionNow (["PlayerCrouch", "PlayerStand"] select (_stance == "stand"));
	};
	_unit setVariable ["SCT_lean", nil];
	true
};
