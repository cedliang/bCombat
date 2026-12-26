// ----------------------------------------
// bCombat Library: step.sqf
// ----------------------------------------
// A step: one short walk, up to about two metres, that ends within a hand's breadth of a mark, with the soldier facing
// the way he was asked to. Arma's planner cannot do that. It answers in seconds, takes him past the mark or not all the
// way, and turns him as it likes. So the walk's own animation is played and stopped, at the speed it has.
//
// What Arma does, as measured on 2.22 (docs/research/step_and_corner.md):
// - A soldier on a server is moved on every 0.1 s within about 100 m of a client and every 0.2 s beyond, whatever the
//   frame rate. A stride therefore advances in jumps of its speed times that interval: 0.09 or 0.18 m on his knee.
// - A stride shows as his animation at his next update and moves him from the one after.
// - A stop asked for in the frame of an update takes hold at the next one. Asked for later it can take one more.
// - One playMoveNow is one cycle and then ends by itself: 1.6 m kneeling, 2.9 m standing.
// - He does not fire while the stride plays, and again about 0.7 s after the stop was asked for.
// - The stride ignores every lock and order, and runs through walls and men. So this reads all of them itself.
//
// [unit, mark ASL, facing or -1, options] call bcombat_fnc_step_start returns the step's record, a HashMap whose
// "result" is "" while it runs, "arrived" or "there" when he stands at the mark, else why not. No step runs without end: each
// has a time by which it is over whatever became of it. That time is asked in the frame handler of all steps, so whoever waits
// for a step also asks bcombat_fnc_step_silent, and ends it himself with bcombat_fnc_step_lost. The caller owns the
// soldier: a step claims nothing and asks no admission. It switches nothing off either: a path to the mark does what taking
// Arma's MOVE off would do, and a lock found on him while he steps is always the mission's. Only the engine's ATTACK, once it
// has begun to walk him, can keep a stride from starting. The caller takes it off first (bcombat_fnc_attack_pulse).
// With Driven Movement off (bcombat_allow_driven_movement) no step starts. One that is under way is the caller's to end.

// How a stride is stopped: "move" lets the walk play out into the stop, "switch" ends it in the same frame, 0.4 s
// sooner and with a visible snap of the pose.
if (isNil "bcombat_step_stop_by") then { bcombat_step_stop_by = "move"; };

bcombat_step_stops = createHashMapFromArray [
	["Up", "amovpercmstpsraswrfldnon"],
	["Middle", "amovpknlmstpsraswrfldnon"]
];
// The strides by stance: [bearing of travel from the way he faces, to his right positive; animation; m/s]. Bearings and
// speeds are measured. The names do not say them.
bcombat_step_strides = createHashMapFromArray [
	["Up", [
		[-90, "AmovPercMwlkSrasWrflDl", 1.10], [90, "AmovPercMwlkSrasWrflDr", 1.10], [180, "AmovPercMwlkSrasWrflDb", 0.96],
		[-134, "AmovPercMwlkSrasWrflDbl", 0.96], [135, "AmovPercMwlkSrasWrflDbr", 0.96], [0, "AmovPercMwlkSrasWrflDf", 1.38],
		[-43, "AmovPercMwlkSrasWrflDfl", 1.38], [42, "AmovPercMwlkSrasWrflDfr", 1.38]
	]],
	["Middle", [
		[-90, "AmovPknlMwlkSrasWrflDl", 0.91], [90, "AmovPknlMwlkSrasWrflDr", 0.91], [180, "AmovPknlMwlkSrasWrflDb", 0.80],
		[-135, "AmovPknlMwlkSrasWrflDbl", 0.80], [134, "AmovPknlMwlkSrasWrflDbr", 0.80], [0, "AmovPknlMwlkSrasWrflDf", 1.08],
		[-46, "AmovPknlMwlkSrasWrflDfl", 1.08], [45, "AmovPknlMwlkSrasWrflDfr", 1.08]
	]]
];
// The heights at which a body of each stance is asked for room.
bcombat_step_heights = createHashMapFromArray [["Up", [0.3, 0.8, 1.3, 1.7]], ["Middle", [0.3, 0.8, 1.2]]];
// Degrees a second for a soldier at rest, the rate at which a hop turns a man who stands.
bcombat_step_turn_rate = 300;
// A mark nearer than this is where he stands already.
bcombat_step_min = 0.06;
// He has arrived when he stands within this of the mark. Farther off the step says why he does not.
bcombat_step_near = 0.4;
// Degrees a second for a man in his stride, the rate of a hop, and no more than so many at one jump. With a screen a man is
// moved on in every frame, and an angle for each jump would have no bound in time.
bcombat_step_steer = [170, 17];
// No step takes longer than these seconds and twice its way: something keeps him from it.
bcombat_step_patience = 5;
bcombat_step_max = 3;
// How long a stride goes on after its stop was asked for in the frame of a jump, by the length of Arma's interval. It
// begins as measured and follows what the steps on this machine show.
bcombat_step_run_on = createHashMapFromArray [["frame", 0.2], ["near", 0.19], ["far", 0.22]];

// The handler notes the time in the record of each step it plays (tickAt). A step without a note for so many seconds, or this long
// past its own end, has lost it. A second is ten frames at the least: mission time gains no more than 0.1 s in one.
bcombat_step_silent_margin = 1;

bcombat_steps = [];
bcombat_step_pfh = -1;

bcombat_fnc_step_active = {
	params [["_unit", objNull, [objNull]]];
	!isNull _unit && { !isNil { _unit getVariable "bcombat_step" } }
};

bcombat_fnc_step_angle = { params ["_a", "_b"]; ((_a - _b + 540) mod 360) - 180 };

// "Up" or "Middle" when his animation is the rifle stop of that stance, else "".
bcombat_fnc_step_pose = {
	params ["_unit"];
	private _anim = toLowerANSI (animationState _unit);
	private _pose = "";
	{ if (_y == _anim) exitWith { _pose = _x; }; } forEach bcombat_step_stops;
	_pose
};

// Why this soldier may not be walked now, "" if he may. _commands are the orders he may be under: for a cover hold its
// STOP, and an engine ATTACK over it.
bcombat_fnc_step_locked = {
	params ["_unit", "_commands"];
	if !([_unit] call bcombat_fnc_is_ai_unit && { [_unit] call bcombat_fnc_can_reposition }) exitWith {
		private _why = [_unit] call bcombat_fnc_describe_ineligibility;
		["not eligible", _why] select (_why != "")
	};
	if ([_unit] call bcombat_fnc_body_claimed) exitWith { "ANIM lock" };
	if ([_unit] call bcombat_fnc_grenade_evading) exitWith { "grenade" };
	if ([_unit] call bcombat_fnc_hop_active) exitWith { "hop" };
	if !(currentCommand _unit in _commands) exitWith { "order " + currentCommand _unit };
	if (currentWeapon _unit == "" || { currentWeapon _unit != primaryWeapon _unit }) exitWith { "weapon" };
	if (!isNull attachedTo _unit) exitWith { "attached" };
	if ([_unit] call bcombat_fnc_hop_wounded) exitWith { "wounded" };
	""
};

// False when his stance is set to another than the one he steps in. Not even bCombat's own tag excuses one: a mission can have
// ordered the same.
bcombat_fnc_step_stance_free = {
	params ["_unit", "_pose"];
	toUpperANSI (unitPos _unit) in ["AUTO", toUpperANSI _pose]
};

// The speed cap a mission has set him, -1 for none: what lies beneath bCombat's own caps and its pause in cover. A played stride
// does not heed it.
bcombat_fnc_step_cap = {
	params ["_unit"];
	if (getForcedSpeed _unit < 0) exitWith { -1 };
	private _cap = ([_unit] call bcombat_fnc_speed_beneath) select 0;
	private _pause = _unit getVariable ["bcombat_cover_pause", []];
	if (_pause isNotEqualTo [] && { _cap == bcombat_cover_pause_speed }) then { _cap = _pause param [1, -1]; };
	_cap
};
bcombat_fnc_step_capped = {
	params ["_unit", "_speed"];
	private _cap = [_unit] call bcombat_fnc_step_cap;
	_cap >= 0 && { _cap < _speed }
};

// Seconds Arma lets pass between two moves of this soldier. What his last step showed holds for a minute. Otherwise it
// is what a server was measured to do. With a screen it is taken to be every frame, and his first jump corrects it.
bcombat_fnc_step_interval = {
	params ["_unit"];
	(_unit getVariable ["bcombat_step_interval", [0, -1e6]]) params ["_interval", "_at"];
	if (time - _at < 60) exitWith { _interval };
	if (hasInterface) exitWith { 0.02 };
	[0.2, 0.1] select (((allPlayers + (entities "HeadlessClient_F")) findIf { _x != _unit && { (_x distance2D _unit) < 100 } }) >= 0)
};
bcombat_fnc_step_interval_class = { if (_this < 0.06) exitWith { "frame" }; ["far", "near"] select (_this < 0.15) };

// "" when a body can walk from _fromASL to _toASL, else what is in the way. _boxes false leaves out the footprints of
// the things nearby: beside the wall he hides behind, a footprint as wide as a man would always refuse him. _men false leaves out men,
// for a look at a place that nobody walks to yet.
bcombat_fnc_step_lane = {
	params ["_unit", "_fromASL", "_toASL", "_heights", ["_half", 0.3], ["_boxes", true], ["_men", true]];
	private _len = _fromASL distance2D _toASL;
	if (_len < 0.02) exitWith { "" };
	private _midASL = (_fromASL vectorAdd _toASL) vectorMultiply 0.5;
	if ([_fromASL, _midASL, _toASL] findIf { surfaceIsWater _x } >= 0) exitWith { "water" };
	private _fromZ = getTerrainHeightASL _fromASL;
	private _toZ = getTerrainHeightASL _toASL;
	if (abs ((_fromASL select 2) - _fromZ) > 0.35) exitWith { "off terrain" };
	// Neither its end nor its middle may lie far above or below: a ditch across the way.
	if (abs (_toZ - _fromZ) > 0.3 * (_len max 1) || { abs ((getTerrainHeightASL _midASL) - (_fromZ + _toZ) / 2) > 0.3 }) exitWith { "ledge" };
	if (_men && { [_unit, _fromASL, _toASL, _half + 0.35] call bcombat_fnc_hop_man_in_lane }) exitWith { "man" };
	if (_boxes && { !([_unit, _fromASL, _toASL, _half] call bcombat_fnc_hop_boxes_clear) }) exitWith { "box" };
	private _right = [((_toASL select 1) - (_fromASL select 1)) / _len, ((_fromASL select 0) - (_toASL select 0)) / _len, 0];
	private _blocked = false;
	{
		private _aside = _right vectorMultiply _x;
		private _a = [(_fromASL select 0) + (_aside select 0), (_fromASL select 1) + (_aside select 1), _fromZ];
		private _b = [(_toASL select 0) + (_aside select 0), (_toASL select 1) + (_aside select 1), _toZ];
		if (_heights findIf { [_a vectorAdd [0, 0, _x], _b vectorAdd [0, 0, _x], _unit, false] call bcombat_fnc_hop_ray_blocked } >= 0) exitWith { _blocked = true; };
	} forEach [0, -_half / 2, _half / 2, -_half, _half];
	["", "solid"] select _blocked
};

// A dry run: which stride takes him to the mark, and is the ground free? Changes nothing. "why" is "" if he may step.
// The stride whose bearing lies nearest is taken and he is turned by the rest, at most 23 degrees. _pose is the stance
// to step from when his animation does not say it, as in a lean.
bcombat_fnc_step_plan = {
	params ["_unit", "_mark", "_facing", "_commands", ["_boxes", true], ["_pose", ""]];
	private _plan = createHashMapFromArray [["why", if (bcombat_allow_driven_movement) then { [_unit, _commands] call bcombat_fnc_step_locked } else { "switched off" }]];
	if ((_plan get "why") != "") exitWith { _plan };
	if (_pose == "") then { _pose = [_unit] call bcombat_fnc_step_pose; };
	if (_pose == "") exitWith { _plan set ["why", "pose"]; _plan };
	if !([_unit, _pose] call bcombat_fnc_step_stance_free) exitWith { _plan set ["why", "mission stance"]; _plan };
	private _from = getPosASL _unit;
	private _dist = _from distance2D _mark;
	if (_facing < 0) then { _facing = getDir _unit; };
	private _bearing = [_from getDir _mark, _facing] call bcombat_fnc_step_angle;
	private _stride = [];
	private _least = 1e6;
	{
		private _off = abs ([_bearing, _x select 0] call bcombat_fnc_step_angle);
		if (_off < _least) then { _least = _off; _stride = _x; };
	} forEach (bcombat_step_strides get _pose);
	_stride params ["_offset", "_anim", "_speed"];
	private _interval = [_unit] call bcombat_fnc_step_interval;
	{ _plan set _x; } forEach [
		["pose", _pose], ["facing", _facing], ["anim", _anim], ["animL", toLowerANSI _anim], ["offset", _offset], ["speed", _speed],
		["dist", _dist], ["heading", ((_from getDir _mark) - _offset + 360) mod 360], ["stop", bcombat_step_stops get _pose], ["interval", _interval]
	];
	// Nearer than half a jump a step could only carry him past it.
	if (_dist < (bcombat_step_min max (0.5 * _interval * _speed)) min bcombat_step_near) exitWith { _plan set ["why", "there"]; _plan };
	if (_dist > bcombat_step_max) exitWith { _plan set ["why", "too far"]; _plan };
	if ([_unit, _speed] call bcombat_fnc_step_capped) exitWith { _plan set ["why", "speed cap"]; _plan };
	// He can run on by one jump.
	private _end = _mark vectorAdd (((_mark vectorDiff _from) vectorMultiply ((0.2 * _speed + 0.05) / _dist)));
	_end set [2, getTerrainHeightASL _end];
	_plan set ["end", _end];
	_plan set ["why", [_unit, _from, _end, bcombat_step_heights get _pose, 0.3, _boxes] call bcombat_fnc_step_lane];
	_plan
};

// What has come into his way since it was last looked at, "" for nothing: asked again right before a stride, which walks through a door
// that has closed while he turned.
bcombat_fnc_step_shut = {
	params ["_unit", "_step", "_pos"];
	if (time - (_step get "laneAt") < 0.05) exitWith { "" };
	_step set ["laneAt", time];
	private _plan = _step get "plan";
	[_unit, _pos, _plan get "end", bcombat_step_heights get (_plan get "pose"), 0.3, _step get "boxes"] call bcombat_fnc_step_lane
};

// _options: "commands" (default ["STOP"]), "boxes" (default true), "pose" and "stopBy" as above, and "before": his expectedDestination
// at a moment since which nobody is to have sent him anywhere (default now).
bcombat_fnc_step_start = {
	if (canSuspend) exitWith { [bcombat_fnc_step_start, _this] call CBA_fnc_directCall };
	params ["_unit", "_mark", ["_facing", -1], ["_options", createHashMap]];
	private _commands = _options getOrDefault ["commands", ["STOP"]];
	private _boxes = _options getOrDefault ["boxes", true];
	if ([_unit] call bcombat_fnc_step_active) then { [_unit, "another step"] call bcombat_fnc_step_stop; };
	private _plan = [_unit, _mark, _facing, _commands, _boxes, _options getOrDefault ["pose", ""]] call bcombat_fnc_step_plan;
	private _pos = getPosASL _unit;
	private _step = createHashMapFromArray [
		["unit", _unit], ["mark", _mark], ["plan", _plan], ["commands", _commands], ["boxes", _boxes], ["stopBy", _options getOrDefault ["stopBy", bcombat_step_stop_by]],
		["result", _plan get "why"], ["abort", ""], ["state", "turn"], ["start", time], ["tickAt", time], ["from", _pos], ["pos", _pos], ["stillAt", time],
		["until", time + bcombat_step_patience + 2 * (_plan getOrDefault ["dist", 0]) / (_plan getOrDefault ["speed", 1])],
		["turnAt", time], ["steerAt", time], ["interval", _plan getOrDefault ["interval", 0.2]], ["jump", 0], ["jumps", 0], ["again", true],
		["orderAt", -1], ["orders", 0], ["stopAt", -1], ["stops", 0], ["stopPos", []], ["onJump", false], ["shownAt", -1], ["before", _options getOrDefault ["before", expectedDestination _unit]], ["pathed", false], ["laneAt", time]
	];
	if ((_step get "result") == "" && { [_unit, _step get "before"] call bcombat_fnc_step_sent }) then { _step set ["result", "sent"]; };
	if ((_step get "result") != "") exitWith { _step };
	_unit setVariable ["bcombat_step", _step];
	// The step of a soldier who was deleted while the handler was silent, as in bcombat_fnc_corner_consider.
	if (bcombat_steps findIf { [_x] call bcombat_fnc_step_silent } >= 0) then { call bcombat_fnc_steps_restart; };
	bcombat_steps pushBack _step;
	if (bcombat_step_pfh < 0) then { bcombat_step_pfh = [bcombat_fnc_steps_tick, 0] call CBA_fnc_addPerFrameHandler; };
	_step
};

bcombat_fnc_step_silent = {
	params ["_step"];
	(_step get "result") == "" && { time - (_step get "tickAt") > bcombat_step_silent_margin || { time > (_step get "until") + bcombat_step_silent_margin } }
};
// The frame handler has fallen silent under his step: it ends where he is, and the steps of others get a new handler.
bcombat_fnc_step_lost = {
	params ["_unit"];
	[_unit, "fell silent"] call bcombat_fnc_step_stop;
	if (bcombat_steps isNotEqualTo []) then { call bcombat_fnc_steps_restart; };
};
bcombat_fnc_steps_restart = {
	[bcombat_step_pfh] call CBA_fnc_removePerFrameHandler;
	{ _x set ["tickAt", time]; } forEach bcombat_steps;
	bcombat_step_pfh = [bcombat_fnc_steps_tick, 0] call CBA_fnc_addPerFrameHandler;
};

// One of Arma's own animations for a man with a rifle who stands, walks or leans, and not one that a mission plays on him.
bcombat_fnc_step_own_anim = { "wrfl" in _this && { _this find "amov" == 0 || { _this find "aadj" == 0 } } };

// Ends his running step now, wherever he is. He goes on for one or two of Arma's intervals.
bcombat_fnc_step_stop = {
	if (canSuspend) exitWith { [bcombat_fnc_step_stop, _this] call CBA_fnc_directCall };
	params ["_unit", ["_why", "stopped"]];
	private _step = _unit getVariable "bcombat_step";
	if (isNil "_step") exitWith {};
	if ((_step get "orderAt") >= 0 && { (_step get "shownAt") < 0 || { (_step get "stopAt") < 0 } } && { local _unit } && { alive _unit }) then {
		private _plan = _step get "plan";
		// A body that the mission, a carrier or a remote-control module has just taken is not touched. If nothing else starts on it, the
		// stride is ended half a second later: he would walk on for 5 m once he is let go (VR probe). One that a player or a wound has
		// taken over is left to them.
		if ([_unit] call bcombat_fnc_body_claimed || { [_unit] call bcombat_fnc_body_taken }) then {
			[_unit, createHashMapFromArray [["moveL", _plan get "animL"], ["stop", _plan get "stop"]]] call bcombat_fnc_hop_let_go;
		} else {
			if ([_unit] call bcombat_fnc_hop_may_brake && { (toLowerANSI (animationState _unit)) call bcombat_fnc_step_own_anim }) then { _unit playMoveNow (_plan get "stop"); };
		};
	};
	[_step, _why] call bcombat_fnc_step_end;
};

bcombat_fnc_step_end = {
	params ["_step", "_result"];
	private _unit = _step get "unit";
	_step set ["result", _result];
	_step set ["end", time];
	private _index = bcombat_steps findIf { _x isEqualRef _step };
	if (_index >= 0) then { bcombat_steps deleteAt _index; };
	if (bcombat_steps isEqualTo [] && { bcombat_step_pfh >= 0 }) then {
		[bcombat_step_pfh] call CBA_fnc_removePerFrameHandler;
		bcombat_step_pfh = -1;
	};
	if (isNull _unit) exitWith {};
	_unit setVariable ["bcombat_step", nil];
	private _pos = getPosASL _unit;
	if (local _unit && { alive _unit }) then { [_unit, _step] call bcombat_fnc_step_path_end; };
	_step set ["error", _pos distance2D (_step get "mark")];
	_step set ["faced", getDir _unit];
	if ((_step get "jumps") < 2 || { !(_step get "onJump") }) exitWith {};
	private _interval = _step get "interval";
	_unit setVariable ["bcombat_step_interval", [_interval, time]];
	if (_result == "arrived" && { (_step get "stopBy") != "switch" }) then {
		// One stop in twenty-five takes an interval longer than the others. It may not move the measure much.
		private _class = _interval call bcombat_fnc_step_interval_class;
		private _ran = ((_pos distance2D (_step get "stopPos")) / ((_step get "plan") get "speed")) min 0.6;
		bcombat_step_run_on set [_class, 0.85 * (bcombat_step_run_on get _class) + 0.15 * _ran];
	};
};

// Turns a soldier at rest towards _want by no more than a man's rate. True once he faces it.
bcombat_fnc_step_turn = {
	params ["_unit", "_step", "_want"];
	private _diff = [_want, getDir _unit] call bcombat_fnc_step_angle;
	private _most = bcombat_step_turn_rate * ((time - (_step get "turnAt")) min 0.05);
	_step set ["turnAt", time];
	if (abs _diff <= 0.5) exitWith { true };
	private _dir = (getDir _unit) + ((_diff min _most) max -_most);
	_unit setVectorDir [sin _dir, cos _dir, 0];
	abs _diff <= _most
};

bcombat_fnc_step_ask_stop = {
	params ["_unit", "_step", "_pos"];
	private _stop = (_step get "plan") get "stop";
	if ((_step get "stopBy") == "switch") then { _unit switchMove _stop; } else { _unit playMoveNow _stop; };
	if ((_step get "stopAt") < 0) then {
		_step set ["stopAt", time];
		_step set ["stopPos", _pos];
	};
	_step set ["stops", (_step get "stops") + 1];
};

// A path to the mark, set again in every frame until the stop. Without it Arma often lets the stride play and does not let it
// move him: in fights in a third of the steps of men who had walked to their cover (docs/plans/corner_routine.md). A path
// that Arma has finished holds him just as well, which is why once is not enough, and one that it has to plan anew in every
// frame does too, so no replanning is asked for.
bcombat_fnc_step_path = {
	params ["_unit", "_step"];
	_step set ["pathed", true];
	_unit setDestination [ASLToATL (_step get "mark"), "LEADER DIRECT", false];
};
// Arma would walk him the rest of a step that was broken off, even under his STOP. This is the destination its own doStop
// leaves behind. Somebody else's order or destination is left as it is. It moves nothing on his body, so it is done for a captive, an
// unconscious man and one whom Zeus has just taken too: they would walk to the mark once they are let go.
bcombat_fnc_step_path_end = {
	params ["_unit", "_step"];
	if (!(_step get "pathed") || { isPlayer _unit } || { !isNull objectParent _unit } || { !(currentCommand _unit in (_step get "commands")) } || { [_unit, _step get "before"] call bcombat_fnc_step_sent }) exitWith {};
	_unit setDestination [getPosATL _unit, "DoNotPlan", true];
};
// True when somebody has sent him somewhere by a moveTo since _before, his expectedDestination then. That leaves his STOP as it
// is. The path above does not show there.
bcombat_fnc_step_sent = {
	params ["_unit", "_before"];
	if (currentCommand _unit != "STOP") exitWith { false };
	private _now = expectedDestination _unit;
	(_now param [1, ""]) in ["LEADER PLANNED", "LEADER DIRECT"] && { (_now select [0, 2]) isNotEqualTo (_before select [0, 2]) }
};

bcombat_fnc_step_ask_stride = {
	params ["_unit", "_step"];
	private _plan = _step get "plan";
	private _anim = _plan get "anim";
	_unit playMoveNow _anim;
	[_unit, _step] call bcombat_fnc_step_path;
	// One request is one cycle of a second and a half. A longer way gets the next behind it.
	if ((_step get "orders") == 0) then {
		private _cycle = 1.5 * (_plan get "speed");
		if ((_plan get "dist") > _cycle) then { for "_i" from 1 to (ceil ((_plan get "dist") / _cycle)) do { _unit playMove _anim; }; };
	};
	_step set ["orderAt", time];
	_step set ["orders", (_step get "orders") + 1];
};

bcombat_fnc_steps_tick = {
	{ _x call bcombat_fnc_step_tick; } forEach ([] + bcombat_steps);
};

// His place can follow the stop animation by one jump. Always wait the full interval and margin for it.
// On the way to a corner or out, a single last shift of a centimetre or two need not start that wait again.
bcombat_fnc_step_rested = {
	params ["_step", "_speed"];
	private _interval = _step get "interval";
	private _wait = [1.3 * _interval + 0.04, 0] select ((_step get "stopBy") == "switch");
	private _rest = _step get "restAt";
	private _last = _step get "stillAt";
	if (time - (_last max _rest) >= _wait) exitWith { true };
	bcombat_dev_body && { time - _rest >= _wait } && { time - _last >= 0.04 }
		&& { "restJumps" in _step } && { (_step get "jumps") == (_step get "restJumps") + 1 }
		&& { (_step get "jump") <= (0.02 min (0.1 * _interval * _speed)) }
};

// One frame of one step: turn at rest, wait for the stride to show, walk, stop, turn back.
bcombat_fnc_step_tick = {
	private _step = _this;
	_step set ["tickAt", time];
	private _unit = _step get "unit";
	if ((_step get "result") != "") exitWith {};
	if (isNull _unit) exitWith { [_step, "deleted"] call bcombat_fnc_step_end; };
	if (!alive _unit || { !local _unit }) exitWith { [_step, ["remote", "dead"] select (local _unit)] call bcombat_fnc_step_end; };
	// An order, a lock or a grenade that came while he steps ends it where he is.
	private _lock = [_unit, _step get "commands"] call bcombat_fnc_step_locked;
	if (_lock != "") exitWith { [_unit, _lock] call bcombat_fnc_step_stop; };
	if ([_unit, _step get "before"] call bcombat_fnc_step_sent) exitWith { [_unit, "sent"] call bcombat_fnc_step_stop; };

	private _plan = _step get "plan";
	if !([_unit, _plan get "pose"] call bcombat_fnc_step_stance_free) exitWith { [_unit, "mission stance"] call bcombat_fnc_step_stop; };
	private _speed = _plan get "speed";
	if ([_unit, _speed] call bcombat_fnc_step_capped) exitWith { [_unit, "speed cap"] call bcombat_fnc_step_stop; };
	// The parts of a step have their own limits, but for the two in which he is turned and the wait until he rests.
	if (time > (_step get "until")) exitWith { [_unit, "too long"] call bcombat_fnc_step_stop; };
	private _mark = _step get "mark";
	private _pos = getPosASL _unit;
	private _moved = _pos distance2D (_step get "pos");
	// No stride goes this far at once, not even at five frames a second: a mission has put him somewhere else.
	if (_moved > 1) exitWith { [_unit, "moved"] call bcombat_fnc_step_stop; };
	private _jumped = _moved > 0.0005;
	if (_jumped) then {
		// A jump is the stride's speed times Arma's interval, so it tells the interval.
		if ((_step get "stopAt") < 0) then { _step set ["interval", _moved / _speed]; };
		_step set ["jump", _moved];
		_step set ["jumps", (_step get "jumps") + 1];
		_step set ["pos", _pos];
		_step set ["stillAt", time];
	};
	private _anim = toLowerANSI (animationState _unit);
	// A mission plays an animation on him. It is left alone.
	if !(_anim call bcombat_fnc_step_own_anim) exitWith { [_unit, "animation"] call bcombat_fnc_step_stop; };

	if ((_step get "orderAt") >= 0 && { (_step get "stopAt") < 0 }) then { [_unit, _step] call bcombat_fnc_step_path; };

	switch (_step get "state") do {
		case "turn": {
			if !([_unit, _step, _plan get "heading"] call bcombat_fnc_step_turn) exitWith {};
			private _shut = [_unit, _step, _pos] call bcombat_fnc_step_shut;
			if (_shut != "") exitWith { [_unit, _shut] call bcombat_fnc_step_stop; };
			[_unit, _step] call bcombat_fnc_step_ask_stride;
			_step set ["state", "wait"];
		};
		case "wait": {
			if (_anim == (_plan get "animL")) exitWith {
				_step set ["shownAt", time];
				_step set ["steerAt", time];
				_step set ["state", "go"];
				// A mark one jump away: the stop asked for now lets him make the first jump only.
				if ((_step get "stopBy") != "switch" && { _pos distance2D _mark <= 1.5 * (_plan get "interval") * _speed }) then {
					[_unit, _step, _pos] call bcombat_fnc_step_ask_stop;
				};
			};
			if (time - (_step get "orderAt") <= 0.8) exitWith {};
			if ((_step get "orders") >= 2) exitWith { [_unit, "no start"] call bcombat_fnc_step_stop; };
			private _shut = [_unit, _step, _pos] call bcombat_fnc_step_shut;
			if (_shut != "") exitWith { [_unit, _shut] call bcombat_fnc_step_stop; };
			[_unit, _step] call bcombat_fnc_step_ask_stride;
		};
		case "go": {
			private _stopAt = _step get "stopAt";
			if (_stopAt < 0) exitWith {
				// How far the mark still lies along his way. His last jump is the measure of the next.
				private _travel = (getDir _unit) + (_plan get "offset");
				private _left = ((_mark select 0) - (_pos select 0)) * sin _travel + ((_mark select 1) - (_pos select 1)) * cos _travel;
				private _jump = _step get "jump";
				if (_jump <= 0) then { _jump = (_plan get "interval") * _speed; };
				private _runOn = if ((_step get "stopBy") == "switch") then { 0 } else {
					(bcombat_step_run_on get ((_step get "interval") call bcombat_fnc_step_interval_class)) * _speed
				};
				// In the frame of a jump, when what he still runs on brings him to within half a jump of the mark.
				private _stop = _jumped && { _left <= _runOn + 0.5 * _jump };
				if (_stop) then { _step set ["onJump", true]; };
				// Between two jumps only if he is past it, or has walked for too long.
				if (_stop || { _left <= 0 } || { time - (_step get "orderAt") > 2 + 1.5 * (_plan get "dist") / _speed }) exitWith {
					[_unit, _step, _pos] call bcombat_fnc_step_ask_stop;
				};
				// Somebody has come into what is left of the way: a stride goes through men. A little narrower than the look
				// before the stride, so that nobody who was beside the way then stops him now.
				if (_jumped && { [_unit, _pos, _mark] call bcombat_fnc_hop_man_in_lane }) exitWith { [_unit, "man in the way"] call bcombat_fnc_step_stop; };
				// The same for a vehicle that has driven up or a door: three lines at the height of his middle, within the five before the stride.
				if (_jumped && { _left > 0.3 } && {
					private _aside = [cos _travel, -(sin _travel), 0];
					([0, -0.15, 0.15] findIf {
						private _by = (_aside vectorMultiply _x) vectorAdd [0, 0, 0.8];
						[_pos vectorAdd _by, _mark vectorAdd _by, _unit, false] call bcombat_fnc_hop_ray_blocked
					}) >= 0
				}) exitWith { [_unit, "something in the way"] call bcombat_fnc_step_stop; };
				// Steered right after a jump, so that Arma's drawn frames between two jumps stay smooth.
				if (_jumped && { _left > 0.3 }) then {
					private _diff = [(_pos getDir _mark) - (_plan get "offset"), getDir _unit] call bcombat_fnc_step_angle;
					private _most = (bcombat_step_steer select 1) min ((bcombat_step_steer select 0) * (time - (_step get "steerAt")));
					_step set ["steerAt", time];
					if (abs _diff > 0.5) then {
						private _dir = (getDir _unit) + ((_diff min _most) max -_most);
						_unit setVectorDir [sin _dir, cos _dir, 0];
					};
				};
			};
			if (_anim != (_plan get "stop")) exitWith {
				if (time - _stopAt > 3) exitWith { [_unit, "no stop"] call bcombat_fnc_step_stop; };
				if (time - _stopAt > 0.45 * (_step get "stops") && { (_step get "stops") < 4 }) then { [_unit, _step, _pos] call bcombat_fnc_step_ask_stop; };
			};
			if !("restAt" in _step) then {
				_step set ["restAt", time];
				if (bcombat_dev_body && { ([_unit] call bcombat_fnc_corner_state) in ["seat", "out"] }) then {
					_step set ["restJumps", _step get "jumps"];
				};
			};
			if !([_step, _speed] call bcombat_fnc_step_rested) exitWith {};
			_step set ["state", "face"];
			_step set ["turnAt", time];
		};
		case "face": {
			// One single jump in ten is a jump too many or too few. Then the rest is taken once more from where he stands.
			if ((_step get "again") && { _pos distance2D _mark > 0.62 * (_step get "interval") * _speed + 0.02 }) exitWith {
				_step set ["again", false];
				private _next = [_unit, _mark, _plan get "facing", _step get "commands", _step get "boxes"] call bcombat_fnc_step_plan;
				if ((_next get "why") != "") exitWith { _step set ["refused", _next get "why"]; };
				_step set ["plan", _next];
				_step set ["laneAt", time];
				_step deleteAt "restAt";
				_step deleteAt "restJumps";
				{ _step set _x; } forEach [["state", "turn"], ["stopAt", -1], ["stops", 0], ["orders", 0], ["orderAt", -1], ["shownAt", -1], ["jump", 0], ["onJump", false], ["turnAt", time], ["steerAt", time]];
			};
			if ([_unit, _step, _plan get "facing"] call bcombat_fnc_step_turn) then {
				[_step, ["arrived", _step getOrDefault ["refused", "missed"]] select (_pos distance2D _mark > bcombat_step_near)] call bcombat_fnc_step_end;
			};
		};
	};
};
