// ----------------------------------------
// bCombat Library: covering.sqf
// ----------------------------------------
// Covering fire. A settled soldier who sees a squadmate run across ground that an enemy he knows can see may lay a
// suppressive burst on that enemy for the length of the run. Nobody asks for it and nothing is stored on the group:
// the run is a cue to the men near the runner, and each of them weighs it in his own voluntary comparison
// (bcombat_fnc_initiative_try), against carrying on and against keeping his head down. The burst is an ordinary
// fire task at initiative priority, so any reaction of his own preempts it.
//
// What a soldier may know about a squadmate: a man of his own group within bcombat_covering_range whom he can
// see, or one within bcombat_covering_close of him (he hears and glimpses him go). He sees how fast the man runs and
// which cover he makes for. For the decision not to fire, every friendly counts, seen or not.

bcombat_covering_range = 100;
bcombat_covering_close = 25;
// A run shorter than this needs no cover.
bcombat_covering_min_run = 12;
// Pace of a run to cover, to estimate how long it leaves the man exposed (m/s). A 40 m run takes about 11 s
// from the order, start included (bench_covering_fire).
bcombat_covering_pace = 3.5;
// The shooter reacts this long after the run is ordered: the time to see the man go. Boldest first.
bcombat_covering_delay = [0.4, 0.9];
// No friendly may stand this close to a covering burst's line: [metres at the muzzle, metres more per metre along
// it], so 0.75 m beside the shooter and 2.75 m at 100 m. The line runs on 30% past the aim point.
bcombat_covering_lane = [0.75, 0.02];
// The runner's way to his cover must keep this much further from the line than any friendly must.
bcombat_covering_path_margin = 1.5;
// Longest covering burst (s). A shorter remaining run means a shorter burst; under one second is not worth one.
bcombat_covering_burst_max = 8;
// Seconds after a covering burst before the same soldier covers another run.
bcombat_covering_rest = 6;
// A threat in the shooter's view takes an ordinary suppressive burst. The engine's suppressFor fires a round or two
// at one who has gone out of it and then nothing (docs/research/unseen_fire.md), so he takes a burst at the place the
// shooter remembers (see the end of this file). A machine gunner may not fire at a place: he keeps the ordinary burst
// for a threat he saw this many seconds ago.
bcombat_covering_sight = 3;
// The corridor of a burst at a remembered place, in the units of bcombat_covering_lane. Wider, because the engine
// aims it by itself: of the rounds a rifleman fired after his first two seconds none left the line by more than
// four degrees.
bcombat_covering_point_lane = [1.5, 0.07];
// The engine drops the command at once when the line to the place is stopped further than this short of it (m): by
// something hard, or by something that only hides. A bush beside the shooter is enough.
bcombat_covering_point_miss = 6;
bcombat_covering_point_hidden = 25;
// The engine ends the command by itself after 15 s, so by this many it has gone whatever happened.
bcombat_covering_point_limit = 16;
// Seconds the command may take to show, and between two looks for an enemy who has come into view.
bcombat_covering_point_grace = 0.5;
// A burst that has fired no round after this many seconds ends, and the soldier's own fire resumes. The second is
// for a burst at a remembered place: he turns to it first and half of such bursts begin after 1.8 s, nearly all by 3.
bcombat_covering_dry = [2, 3.5];

// The squadmates _unit perceives, as defined above.
bcombat_fnc_covering_perceives = {
	params ["_unit", "_mate"];
	private _d = _unit distance2D _mate;
	_d <= bcombat_covering_close
		|| { _d <= bcombat_covering_range && { ([_unit, "VIEW", _mate] checkVisibility [eyePos _unit, aimPos _mate]) > 0.3 } }
};

// The line a covering burst follows, from the muzzle to 30% past the aim point: rounds go on past a missed target.
bcombat_fnc_covering_line = {
	params ["_muzzleASL", "_aimASL"];
	[_muzzleASL, _muzzleASL vectorAdd ((_aimASL vectorDiff _muzzleASL) vectorMultiply 1.3)]
};

// True when _p stands within the burst's corridor along the line _a-_b (2D), widened by _extra.
bcombat_fnc_covering_in_lane = {
	params ["_p", "_a", "_b", ["_extra", 0], ["_lane", bcombat_covering_lane]];
	private _abx = (_b select 0) - (_a select 0);
	private _aby = (_b select 1) - (_a select 1);
	private _len2 = (_abx ^ 2) + (_aby ^ 2);
	if (_len2 < 0.01) exitWith { false };
	private _t = ((((_p select 0) - (_a select 0)) * _abx) + (((_p select 1) - (_a select 1)) * _aby)) / _len2;
	if (_t < 0 || { _t > 1 }) exitWith { false };
	private _d = _p distance2D [(_a select 0) + _t * _abx, (_a select 1) + _t * _aby, 0];
	_d < (_lane select 0) + (_lane select 1) * _t * sqrt _len2 + _extra
};

// True when no friendly stands in the burst's corridor and the runner's way to his cover keeps clear of it. Every
// protected friendly in the group, and any other within 60 m of the shooter, counts whether the shooter could see him
// or not. A FIRE-LOD ray along the line catches one further out, whatever the line-of-fire setting.
bcombat_fnc_covering_lane_clear = {
	params ["_unit", "_muzzleASL", "_aimASL", "_threat", "_runner", "_runnerDest", ["_lane", bcombat_covering_lane]];
	([_muzzleASL, _aimASL] call bcombat_fnc_covering_line) params ["_a", "_b"];
	private _men = ((units group _unit) + (_unit nearEntities ["CAManBase", 60])) select {
		_x != _unit && { alive _x } && { [_unit, _x] call bcombat_fnc_lof_is_protected }
	};
	if ((_men findIf { [getPosASL _x, _a, _b, 0, _lane] call bcombat_fnc_covering_in_lane }) >= 0) exitWith { false };
	private _crosses = false;
	if (!isNull _runner && { _runnerDest isNotEqualTo [] }) then {
		// The runner's way is taken as the straight line to his cover.
		private _p0 = getPosASL _runner;
		private _step = (AGLToASL _runnerDest) vectorDiff _p0;
		for "_i" from 0 to 10 do {
			if ([_p0 vectorAdd (_step vectorMultiply (_i / 10)), _a, _b, bcombat_covering_path_margin, _lane] call bcombat_fnc_covering_in_lane) exitWith { _crosses = true; };
		};
	};
	if (_crosses) exitWith { false };
	([_unit, _aimASL, true, _threat, false, [], true] call bcombat_fnc_lof_eval) select 0
};

// The running squadmate _unit perceives who is nearest, or objNull. A run is a cover move under way at a run's pace.
bcombat_fnc_covering_runner = {
	params ["_unit"];
	private _best = objNull;
	private _bestD = 1e9;
	{
		if (_x != _unit && { alive _x } && { [_x] call bcombat_fnc_cover_moving } && { vectorMagnitude velocity _x >= 1.5 }) then {
			private _d = _unit distance2D _x;
			if (_d < _bestD && { _d <= bcombat_covering_range } && { [_unit, _x] call bcombat_fnc_covering_perceives }) then {
				_best = _x;
				_bestD = _d;
			};
		};
	} forEach units group _unit;
	_best
};

// A cover move was admitted. The men near the runner each look a moment later, once he is on his way.
bcombat_fnc_covering_cue = {
	params ["_runner", "_dest"];
	if (!bcombat_allow_covering_fire || { !bcombat_allow_suppressive_fire } || { _runner distance2D _dest < bcombat_covering_min_run }) exitWith {};
	private _grp = group _runner;
	if (!local _grp || { [_runner] call bcombat_fnc_is_player_led }) exitWith {};
	{
		if (_x != _runner && { local _x } && { alive _x } && { !isPlayer _x } && { _x distance2D _runner <= bcombat_covering_range }) then {
			private _delay = linearConversion [0, 1, [_x] call bcombat_fnc_initiative_disposition, bcombat_covering_delay select 1, bcombat_covering_delay select 0, true];
			[bcombat_fnc_covering_check, [_x, _runner, 0], _delay] call CBA_fnc_waitAndExecute;
		};
	} forEach units _grp;
};

// The shooter's look at the runner. Not on his way yet: look once or twice more.
bcombat_fnc_covering_check = {
	params ["_unit", "_runner", "_tries"];
	if (!alive _unit || { !local _unit } || { !alive _runner } || { !([_runner] call bcombat_fnc_cover_moving) }) exitWith {};
	if (vectorMagnitude velocity _runner < 1.5) exitWith {
		if (_tries < 2) then { [bcombat_fnc_covering_check, [_unit, _runner, _tries + 1], 0.5] call CBA_fnc_waitAndExecute; };
	};
	[_unit, _unit findNearestEnemy _unit, [_unit, "move"] call bcombat_fnc_owner_holds, false, false, "", _runner] call bcombat_fnc_initiative_try;
};

// Ammunition for a burst that may last the whole run: the rifle, a magazine more than a third full, and a spare to
// keep for direct fire.
bcombat_fnc_covering_ammo = {
	params ["_unit"];
	currentWeapon _unit == primaryWeapon _unit
		&& { _unit ammo currentWeapon _unit > 10 }
		&& { currentMagazine _unit in magazines _unit }
};

// True when _unit covers against _threat with an ordinary burst, false when with one at a remembered place.
bcombat_fnc_covering_in_sight = {
	params ["_unit", "_threat"];
	if ([_unit, _threat] call bcombat_fnc_is_visible) exitWith { true };
	if !([currentWeapon _unit] call bcombat_fnc_is_mgun) exitWith { false };
	private _seen = (_unit targetKnowledge _threat) param [2, -1];
	_seen > 0 && { time - _seen < bcombat_covering_sight }
};

// The point a burst aims at: the enemy's chest while he is in view, otherwise where the soldier perceives him, as
// bcombat_fnc_suppress aims.
bcombat_fnc_covering_aim = {
	params ["_unit", "_threat", "_point"];
	if ([_unit, _threat] call bcombat_fnc_is_visible) exitWith { aimPos _threat };
	[_point select 0, _point select 1, (_point select 2) max ((getTerrainHeightASL _point) + 1.0)]
};

// Adds ["cover", score, [threat, runner, burst end]] to the soldier's options when he may cover _runner. The threat
// is an enemy he perceives, fresh enough for a burst, in suppressive range, in his sight or else at a remembered place
// he can fire on, that can see the runner now or half way to his cover. Score, in the voluntary comparison's units: 14
// for covering a man in the open, up to 3 more as more of him is in view, 4 less for each squadmate he sees already
// covering that run, counting two at most.
// Carrying on scores 13 with a working view of his own target, 5 more if he has fired in the last 3 s and 4 more
// for cover he fires over, so a soldier who is engaging keeps at it and one who is only watching covers.
bcombat_fnc_covering_offer = {
	params ["_s", "_runner"];
	private _unit = _s get "unit";
	if (!([_unit] call bcombat_fnc_may_give_covering_fire)
		|| { !([_unit] call bcombat_fnc_covering_ammo) }
		|| { time < (_unit getVariable ["bcombat_covering_next", -1]) }
		|| { _s get "level" > 30 + 30 * (_s get "bold") }
		|| { vectorMagnitude velocity _unit >= 0.5 }
		|| { [_unit] call bcombat_fnc_is_stopped }
		|| { [_unit, true] call bcombat_fnc_is_command_busy }
		|| { [_unit] call bcombat_fnc_scout_active }
		|| { !([_unit] call bcombat_fnc_is_in_detail_range) }) exitWith {};
	private _cmd = currentCommand _unit;
	if !(_cmd in ["", "ATTACK"] || { _cmd == "STOP" && { _s get "held" } }) exitWith {};
	if (!alive _runner || { group _runner != group _unit } || { vectorMagnitude velocity _runner < 1.5 }
		|| { !([_unit, _runner] call bcombat_fnc_covering_perceives) }) exitWith {};
	private _dest = [_runner] call bcombat_fnc_cover_target;
	if (_dest isEqualTo []) exitWith {};
	private _burst = (((_runner distance2D _dest) / bcombat_covering_pace) + 0.5) min bcombat_covering_burst_max;
	if (_burst < 1) exitWith {};

	// Where the runner is and where he will be half way, at chest height.
	private _runnerASL = aimPos _runner;
	private _halfASL = ((getPosASL _runner) vectorAdd (((AGLToASL _dest) vectorDiff (getPosASL _runner)) vectorMultiply 0.5)) vectorAdd [0, 0, 1.2];
	private _range = bcombat_suppressive_fire_distance;
	private _byPoint = [_unit] call bcombat_fnc_covering_may_fire_point;
	private _candidates = [];
	{
		([_unit, _x] call bcombat_fnc_perceived_contact) params ["_valid", "", "_point", "_age"];
		if (_valid && { _age < bcombat_target_memory_seconds } && { !captive _x }
			&& { [_unit, _x] call bcombat_fnc_initiative_burst_allowed_at }) then {
			private _d = _unit distance2D _point;
			private _sight = [_unit, _x] call bcombat_fnc_covering_in_sight;
			if (_d > (_range select 0) && { _d < (_range select 1) } && { _sight || _byPoint }) then {
				_candidates pushBack [_point distance2D _runnerASL, _x, _point, _sight];
			};
		};
	} forEach (_unit targets [true, _range select 1]);
	if (_candidates isEqualTo []) exitWith {};
	_candidates sort true;
	private _best = [];
	{
		_x params ["", "_threat", "_point", "_sight"];
		private _view = ([_threat, "VIEW", _runner] checkVisibility [_point, _runnerASL])
			max ([_threat, "VIEW", _runner] checkVisibility [_point, _halfASL]);
		if (_view > 0.3) exitWith { _best = [_threat, _point, _view, _sight]; };
	} forEach (_candidates select [0, 3]);
	if (_best isEqualTo []) exitWith {};
	_best params ["_threat", "_point", "_view", "_sight"];
	private _aim = [_unit, _threat, _point] call bcombat_fnc_covering_aim;
	if (_sight && { !([_unit, _point, _threat] call bcombat_fnc_initiative_burst_line_open) }) exitWith {};
	// A soldier with another enemy in view has better things to fire at than a remembered place.
	private _bar = "";
	if (!_sight) then {
		if !([_unit, _aim, _threat] call bcombat_fnc_covering_point_open) exitWith { _bar = "line closed"; };
		if ([_unit] call bcombat_fnc_covering_sees_enemy) then { _bar = "enemy in view"; };
	};
	if (_bar != "") exitWith {
		[{ format ["covering point refused unit=%1 runner=%2 threat=%3 reason=%4", _unit, _runner, _threat, _bar] }, 40] call bcombat_fnc_debug;
	};
	private _lane = [bcombat_covering_point_lane, bcombat_covering_lane] select _sight;
	if !([_unit, [_unit] call bcombat_fnc_lof_muzzle_pos, _aim, _threat, _runner, _dest, _lane] call bcombat_fnc_covering_lane_clear) exitWith {
		[{ format ["covering lane-blocked unit=%1 runner=%2 threat=%3", _unit, _runner, _threat] }, 40] call bcombat_fnc_debug;
	};
	private _others = { _x != _unit && { [_x, _runner] call bcombat_fnc_task_covers } && { [_unit, _x] call bcombat_fnc_covering_perceives } } count units group _unit;
	(_s get "options") pushBack ["cover", 14 + 3 * _view - 4 * (_others min 2), [_threat, _runner, time + _burst]];
};

// True when _unit's running fire task covers _runner.
bcombat_fnc_task_covers = {
	params ["_unit", "_runner"];
	([_unit] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_fire"
		&& { (((_unit getVariable ["bcombat_fire_state", createHashMap]) getOrDefault ["covering", []]) param [0, objNull]) == _runner }
};

// Marks the fire task's covering record spent, so no later engagement of the same task lays another burst, and ends
// a burst still running.
bcombat_fnc_covering_finish = {
	params ["_unit", "_reason"];
	private _state = _unit getVariable "bcombat_fire_state";
	if (!isNil "_state" && { "covering" in _state }) then {
		(_state get "covering") set [1, 0];
		_state set ["suppressActiveUntil", 0];
		_state set ["engageUntil", time];
	};
	if (!isNil { _unit getVariable "bcombat_suppress_burst" }) then {
		[_unit, "covering " + _reason] call bcombat_fnc_suppress_burst_end;
	};
	[{ format ["covering end unit=%1 reason=%2", _unit, _reason] }, 40] call bcombat_fnc_debug;
};

// The fire task's executor for a covering burst. Revalidates the permissions, the ammunition, the evidence and the
// lane, then lays one burst until the end the decision chose. Refused, the task ends at once.
bcombat_fnc_covering_engage = {
	params ["_unit", "_state"];
	private _enemy = _state get "enemy";
	private _cover = _state get "covering";
	_cover params ["_runner", "_until"];
	_state set ["visible", [_unit, _enemy] call bcombat_fnc_is_visible];
	if (time < (_state getOrDefault ["suppressActiveUntil", 0]) || { _until <= 0 }) exitWith {};
	private _duration = (_until - time) min bcombat_covering_burst_max;
	([_unit, _enemy] call bcombat_fnc_perceived_contact) params ["_valid", "", "_point", "_age"];
	if (_duration < 1) exitWith { [_unit, "run over"] call bcombat_fnc_covering_finish; };
	private _sight = [_unit, _enemy] call bcombat_fnc_covering_in_sight;
	if (!_valid || { _age >= bcombat_target_memory_seconds } || { !alive _runner }
		|| { !_sight && { !([_unit] call bcombat_fnc_covering_may_fire_point) } }
		|| { !([_unit] call bcombat_fnc_may_give_covering_fire) } || { !([_unit] call bcombat_fnc_covering_ammo) }
		|| { !([_unit, _enemy] call bcombat_fnc_initiative_burst_allowed_at) }) exitWith { [_unit, "refused"] call bcombat_fnc_covering_finish; };
	private _aim = [_unit, _enemy, _point] call bcombat_fnc_covering_aim;
	private _lane = [bcombat_covering_point_lane, bcombat_covering_lane] select _sight;
	if !([_unit, [_unit] call bcombat_fnc_lof_muzzle_pos, _aim, _enemy, _runner, [_runner] call bcombat_fnc_cover_target, _lane] call bcombat_fnc_covering_lane_clear) exitWith {
		[_unit, "lane"] call bcombat_fnc_covering_finish;
	};
	private _laid = if (_sight) then { [_unit, _enemy, _duration] call bcombat_fnc_suppress } else { [_unit, _enemy, _aim, _duration] call bcombat_fnc_covering_point_begin };
	if (!_laid) exitWith { [_unit, "suppress refused"] call bcombat_fnc_covering_finish; };
	_cover set [2, _aim];
	_cover set [3, time];
	_cover set [4, time];
	_unit setVariable ["bcombat_covering_next", time + _duration + bcombat_covering_rest];
	[_unit] call bcombat_fnc_lof_inhibit_clear;
	_state set ["suppressActiveUntil", _unit getVariable ["bcombat_lof_suppress_until", 0]];
	[{ format ["covering burst unit=%1 runner=%2 enemy=%3 duration=%4 at=%5 age=%6 range=%7", _unit, _runner, _enemy, _duration toFixed 1, ["remembered place", "enemy"] select _sight, _age toFixed 1, round (_unit distance2D _aim)] }, 40] call bcombat_fnc_debug;
};

// Checked with the owned burst every 0.1 s. Returns why a covering burst must end now, or "": a man of the squad has
// stepped into its corridor, or the runner's next second would take him there, or the runner is down or has stood
// still for a second, which is when he has reached his cover or gone to ground, or the burst has fired nothing.
bcombat_fnc_covering_hold = {
	params ["_unit"];
	private _cover = (_unit getVariable ["bcombat_fire_state", createHashMap]) getOrDefault ["covering", []];
	// A burst at a remembered place never runs without the record that its line is checked from.
	if (count _cover < 5 || { (_cover select 1) <= 0 }) exitWith { ["no run", ""] select (isNil { _unit getVariable "bcombat_covering_point" }) };
	_cover params ["_runner", "", "_aim", "_moved", "_start"];
	if (!alive _runner) exitWith { "runner down" };
	private _byPoint = !isNil { _unit getVariable "bcombat_covering_point" };
	if (time - _start > (bcombat_covering_dry select _byPoint) && { (_unit getVariable ["bcombat_fire_time", -1e6]) < _start }) exitWith { "no rounds" };
	if (vectorMagnitude velocity _runner >= 0.8) then { _cover set [3, time]; _moved = time; };
	if (time - _moved > 1) exitWith { "runner stopped" };
	private _why = if (_byPoint) then { [_unit, _unit getVariable "bcombat_covering_point"] call bcombat_fnc_covering_point_hold } else { "" };
	if (_why != "") exitWith { _why };
	private _lane = [bcombat_covering_lane, bcombat_covering_point_lane] select _byPoint;
	([[_unit] call bcombat_fnc_lof_muzzle_pos, _aim] call bcombat_fnc_covering_line) params ["_a", "_b"];
	if ([(getPosASL _runner) vectorAdd (velocity _runner), _a, _b, 0, _lane] call bcombat_fnc_covering_in_lane) exitWith { "runner near the line" };
	private _men = units group _unit;
	// The engine aims this burst at a place and looks at nobody on the way: every friendly near the line counts.
	if (_byPoint) then {
		{ if (([_unit, _x] call bcombat_fnc_lof_is_protected)) then { _men pushBackUnique _x; }; } forEach (_unit nearEntities ["CAManBase", 60]);
	};
	if ((_men findIf { _x != _unit && { alive _x } && { [getPosASL _x, _a, _b, 0, _lane] call bcombat_fnc_covering_in_lane } }) >= 0) exitWith {
		"friendly near the line"
	};
	""
};

// --- A burst at a remembered place ---
//
// The engine fires at a place only through doSuppressiveFire (docs/research/unseen_fire.md). The place is always the
// soldier's own knowledge of the enemy: the command's other form, on the enemy himself, aims at where he really is.
// The engine then holds the soldier in a command it calls "Suppress" for 15 s, and
//   - no order ends it. A doStop, doMove or doFollow given meanwhile is dropped without a trace, so a burst is short;
//   - a hold-fire combat mode does, mostly within two frames. That is how bCombat ends it: the soldier's own mode goes
//     to BLUE until the command has gone, and back. Until then he fires nothing;
//   - it replaces a STOP for good, so the STOP of a cover hold is given again at the end;
//   - the TARGET, AUTOTARGET and SUPPRESSION locks do not hold it back. bCombat checks them before the burst.
//
// bcombat_covering_point, while the burst runs or is being ended:
//   aim    the place (ASL)          start  when the command was given
//   held   the soldier was in the STOP of a cover hold     look   when he last looked for an enemy in view
//   mode   his own combat mode, while it is BLUE to end the command        group  his group's then

// Whether _unit may fire at a remembered place at all: a rifleman standing in formation or in the STOP of his cover
// hold. A machine gun throws one round in twenty far off the line while its gunner changes posture.
bcombat_fnc_covering_may_fire_point = {
	params ["_unit"];
	private _cmd = currentCommand _unit;
	!([currentWeapon _unit] call bcombat_fnc_is_mgun)
		&& { _cmd == "" || { _cmd == "STOP" && { [_unit] call bcombat_fnc_cover_owns_stop } } }
		&& { isNil { _unit getVariable "bcombat_covering_point" } }
		&& { (_unit getVariable ["bcombat_lean", []]) isEqualTo [] }
};

// True when the line to the place is open to rounds and to the eye, but for its last metres.
bcombat_fnc_covering_point_open = {
	params ["_unit", "_aimASL", "_threat"];
	([_aimASL, [_unit] call bcombat_fnc_lof_muzzle_pos, _unit, _threat] call bcombat_fnc_hard_occlusion_hit) params ["_blocked", "_hitASL"];
	if (_blocked && { (_hitASL distance _aimASL) > bcombat_covering_point_miss }) exitWith { false };
	private _hits = lineIntersectsSurfaces [eyePos _unit, _aimASL, _unit, _threat, true, 1, "VIEW", "NONE"];
	_hits isEqualTo [] || { ((_hits select 0 select 0) distance _aimASL) <= bcombat_covering_point_hidden }
};

// True when _unit has any enemy he may fire at in view.
bcombat_fnc_covering_sees_enemy = {
	params ["_unit"];
	((_unit targets [true, bcombat_suppressive_fire_distance select 1]) findIf {
		alive _x && { time - ((_unit targetKnowledge _x) select 2) < 1 } && { [_unit, _x] call bcombat_fnc_is_visible }
	}) >= 0
};

// Gives the command and takes the burst record that every other suppressive burst uses.
bcombat_fnc_covering_point_begin = {
	params ["_unit", "_enemy", "_aim", "_duration"];
	if (!([_unit] call bcombat_fnc_covering_may_fire_point) || { !([_unit, _aim, _enemy] call bcombat_fnc_covering_point_open) }
		|| { [_unit] call bcombat_fnc_covering_sees_enemy }) exitWith { false };
	// First, because the engine reports the change of command while it is being given.
	_unit setVariable ["bcombat_covering_point", createHashMapFromArray [
		["aim", _aim], ["start", time], ["look", time], ["held", currentCommand _unit == "STOP"]
	]];
	_unit doSuppressiveFire _aim;
	private _end = time + _duration;
	_unit setVariable ["bcombat_lof_suppress_until", _end];
	_unit setVariable ["bcombat_suppress_burst", [_enemy, _end]];
	bcombat_suppress_burst_units pushBackUnique _unit;
	call bcombat_fnc_suppress_burst_ensure_pfh;
	true
};

// Checked with the burst every 0.1 s: why a burst at a place must end now, or "".
bcombat_fnc_covering_point_hold = {
	params ["_unit", "_record"];
	if (time - (_record get "start") > bcombat_covering_point_grace && { currentCommand _unit != "Suppress" }) exitWith { "command gone" };
	if (time - (_record get "look") >= bcombat_covering_point_grace) then { _record set ["look", time]; };
	if ((_record get "look") == time && { [_unit] call bcombat_fnc_covering_sees_enemy }) exitWith { "enemy in view" };
	""
};

// Ends the command, whoever retires the burst. Until it has gone the soldier obeys nobody: a frame or
// two, seldom half a second.
bcombat_fnc_covering_point_end = {
	params ["_unit"];
	private _record = _unit getVariable "bcombat_covering_point";
	if (isNil "_record" || { "mode" in _record }) exitWith {};
	if (!local _unit || { !alive _unit }) exitWith { _unit setVariable ["bcombat_covering_point", nil]; };
	// The engine may have turned the command into an ATTACK on the object that marks its place.
	if !(currentCommand _unit == "Suppress" || { [_unit] call bcombat_fnc_in_engine_attack && { typeOf assignedTarget _unit == "SuppressTarget" } }) exitWith {
		[_unit, _record] call bcombat_fnc_covering_point_release;
	};
	_record set ["mode", unitCombatMode _unit];
	_record set ["group", combatMode group _unit];
	_unit setUnitCombatMode "BLUE";
	private _release = { [_this select 0, _this select 1] call bcombat_fnc_covering_point_release; };
	[{
		params ["_unit"];
		!local _unit || { !alive _unit } || { !(currentCommand _unit == "Suppress" || { [_unit] call bcombat_fnc_in_engine_attack }) }
	}, _release, [_unit, _record], ((_record get "start") + bcombat_covering_point_limit - time) max 1, _release] call CBA_fnc_waitUntilAndExecute;
};

// Gives back the soldier's own combat mode and, while cover still holds him, the STOP that the command replaced.
bcombat_fnc_covering_point_release = {
	params ["_unit", "_record"];
	if (local _unit && { "mode" in _record } && { unitCombatMode _unit == "BLUE" }) then {
		// The group may have been given another mode meanwhile, and that one is an order.
		private _now = combatMode group _unit;
		_unit setUnitCombatMode ([_now, _record get "mode"] select (_now == (_record get "group")));
	};
	_unit setVariable ["bcombat_covering_point", nil];
	if (local _unit && { alive _unit } && { _record get "held" } && { currentCommand _unit == "" } && { [_unit] call bcombat_fnc_cover_owns_stop }) then {
		[_unit, getPosATL _unit, "STOP"] call bcombat_fnc_owner_move_order;
	};
	[{ format ["covering point ended unit=%1 command=%2 mode=%3 after=%4", _unit, currentCommand _unit, unitCombatMode _unit, (time - (_record get "start")) toFixed 2] }, 40] call bcombat_fnc_debug;
};
