// ----------------------------------------
// bCombat Library: utility.sqf
// ----------------------------------------
// The cover decision as one scored choice. A soldier under fire weighs, in
// bcombat_fnc_cover_score's units:
//   stay      the protection where he stands, as a candidate with no travel, plus bcombat_cover_stay_bonus
//   continue  the protection at the point he is already walking to, scored the same way
//   press     carrying on: fire from here, or keep advancing (bcombat_fnc_cover_press_utility)
//   smoke     temporary concealment here, with loss of our own sight and time
//   cover     the best spot bcombat_fnc_find_cover_pos found
// and the highest wins (bcombat_fnc_evasive_cover). Mission locks and orders stay hard gates in front of it: they
// decide whose soldier it is, not what he prefers. How the winner is carried out (doMove or moveTo, the posture) is
// left to the code that already does it.

// Stay and Continue already have the position or route, so neither pays for a new detour.
bcombat_cover_stay_bonus = 20;

// The [name, score, ...] entry of _options with the highest score; the earlier one wins a tie. [] for none.
bcombat_fnc_utility_best = {
	params [["_options", [], [[]]]];

	private _best = [];
	{
		if (_best isEqualTo [] || { (_x select 1) > (_best select 1) }) then { _best = _x; };
	} forEach _options;
	_best
};

// What staying down is worth at this suppression level: more for a cautious soldier. Under steady fire (_pressed) the
// level does not fall while he lies there, so staying is worth less than in a lull, but it still rises with the fire.
bcombat_hold_fight_pressure = 0.4;
bcombat_fnc_recover_value = {
	params ["_level", "_bold", ["_pressed", false]];
	_level * (0.4 - 0.2 * _bold) * ([1, bcombat_hold_fight_pressure] select _pressed)
};

// Marginal value over the next firing opportunity. All options have the same
// opportunity to recover. Prefer a working view, then a rise on ties.
bcombat_fnc_opening_choice = {
	params ["_view", "_level", "_bold", "_age", "_rises", ["_edge", false], ["_arrival",false], ["_pressed", false]];
	private _gain = bcombat_cover_fight_engage_bonus;
	private _recover = [_level, _bold, _pressed] call bcombat_fnc_recover_value;
	private _options = [["continue", [0, _gain] select _view], ["recover", _recover]];
	{
		_x params ["_pose", "_before", "_after"];
		// A projection can discount the price of exposure, never earn
		// protection credit. Missing bones pay the full uncertainty cost.
		private _lost = if (_before < 0 || { _after < 0 }) then { 3 } else { (_before - _after) max 0 };
		// A kneeling lean costs like a crouching rise: the body it gives up is priced by _lost.
		private _cost = ([3, 5] select (_pose == "Up")) + 4 * _lost / 3;
		private _opportunity = _gain * (1 - _age / bcombat_initiative_memory_seconds);
		if (_arrival) then { _opportunity = _opportunity + 6 * ((1 - _age / 30) max 0); };
		_options pushBack [_pose, _opportunity - _cost];
	} forEach _rises;
	if (_edge) then {
		// A walk takes longer than standing and can lose the entire screen.
		_options pushBack ["edge", _gain * (1 - _age / bcombat_initiative_memory_seconds) - 5 - 4];
	};
	[([_options] call bcombat_fnc_utility_best) select 0, _options]
};

// Marginal value of keeping this screen for the next opportunity.
// Resume gets the formation movement credit plus lost ground since arrival.
// Use the same recovery and engagement values as a voluntary opening.
// Recovery and firing can coexist. Never count the same time twice.
bcombat_fnc_cover_expiry_choice = {
	params ["_level", "_bold", "_gap", "_recover", "_opening", ["_attackQuiet", 0]];
	private _progress = bcombat_cover_drive_move * (bcombat_cover_press_drive + bcombat_cover_press_bold * _bold);
	private _options = [["resume", _progress + ((_gap max 0) min 10)]];
	if (_opening) then { _options pushBack ["screened opening", bcombat_cover_fight_engage_bonus]; };
	if (_recover) then {
		// Holding back native pursuit costs more once incoming rounds stop.
		// Ordinary expiry uses the full recovery value as before.
		private _span = 4 + 4 * ([_level, 25, 80] call bcombat_fnc_utility_ramp);
		private _weight = (1 - (((_attackQuiet - 2) max 0) / _span)) max 0;
		_options pushBack ["screened recovery", _level * (0.4 - 0.2 * _bold) * _weight];
	};
	[([_options] call bcombat_fnc_utility_best) select 0, _options]
};

// Compare only after the ordinary destination has passed its final bounds.
// Equal value favours continuing. A missing observation must never defeat a legal
// move, even a low-scoring one. No reactive Stay or extra engagement bonus.
bcombat_fnc_halt_choice = {
	params ["_unit", "_threat", "_raw", "_point", "_lowHit", "_moveScore"];
	private _read = if (_moveScore > bcombat_cover_hard_low) then {
		["higher destination", -1, []]
	} else {
		[_unit, _threat, _raw, _point, _lowHit] call bcombat_fnc_cover_opening
	};
	private _here = [0, bcombat_cover_hard_low] select ((_read select 0) == "working");
	private _options = [];
	if (_here > 0) then { _options pushBack ["continue", _here]; };
	_options pushBack ["move", _moveScore];
	[([_options] call bcombat_fnc_utility_best) select 0, _here, _read]
};

// Advance drive (0-1): how hard the soldier is pushing somewhere. An engine ATTACK pushes at
// bcombat_cover_drive_attack toward its attack point; any other move with a planned destination at
// bcombat_cover_drive_move toward that destination; a soldier standing still does not push. The drive tilts the cover
// score's direction term from "away from the threat" toward "forward along the heading" (bcombat_fnc_cover_score),
// widens a runner's search and raises the value of pressing on.
bcombat_cover_drive_attack = 1;
bcombat_cover_drive_move = 0.25;
// Pressure (0-1): how hard incoming fire bears on the soldier. Suppression ramps it from bcombat_cover_pressure_low to
// bcombat_cover_pressure_high (where peeks drop); a hit, or an explicit request to take cover, is full pressure.
// Pressure takes the drive away (drive x (1 - pressure)), so a soldier under heavy fire breaks off to whatever cover
// scores best in any direction.
bcombat_cover_pressure_low = 20;
bcombat_cover_pressure_high = 65;
// Pressing on is worth drive' x (press_drive + press_bold x boldness + press_alert x alertness / 100)
// - press_pressure x pressure, with drive' the drive left after pressure. At drive 0 it is never above 0, the old
// rule (move to any cover found). press_pressure is above the most the drive terms can add, so at full pressure any
// cover found wins.
bcombat_cover_press_drive = 25;
bcombat_cover_press_bold = 15;
bcombat_cover_press_alert = 10;
bcombat_cover_press_pressure = 80;
// Hysteresis: a soldier who chose to press on keeps up to drive' x bcombat_cover_press_hold extra points for it, fading
// over bcombat_cover_press_hold_time seconds, so the next round does not flip him into a run he just declined. Scaled by
// the drive like the rest of press, so a formation mover (drive 0.25) holds little.
bcombat_cover_press_hold = 10;
bcombat_cover_press_hold_time = 5;

// (_value - _lo) / (_hi - _lo), clamped to 0-1.
bcombat_fnc_utility_ramp = {
	params ["_value", "_lo", "_hi"];
	(((_value - _lo) / ((_hi - _lo) max 0.001)) max 0) min 1
};

// [drive, headASL] for a soldier under fire: see bcombat_cover_drive_attack. _destination is the planned destination
// bcombat_fnc_evasive_cover read ([] when none). Under an ATTACK the heading is the attack's point, else the threat
// the soldier perceives; [] when there is neither.
bcombat_fnc_cover_drive = {
	params ["_unit", "_destination", "_hasDestination", "_threatASL", "_hasAnchor", ["_oldPos", []]];

	if ([_unit] call bcombat_fnc_in_engine_attack) exitWith {
		(expectedDestination _unit) params [["_attackPos", []]];
		private _head = if (_attackPos isEqualType [] && { count _attackPos >= 2 } && { (_attackPos select [0, 2]) isNotEqualTo [0, 0] }
			&& { _unit distance2D _attackPos > 2 } && { _oldPos isEqualTo [] || { _oldPos distance2D _attackPos > 2.5 } }) then {
			AGLToASL _attackPos
		} else {
			[[], _threatASL] select _hasAnchor
		};
		[[0, bcombat_cover_drive_attack] select (_head isNotEqualTo []), _head]
	};
	if (_hasDestination) exitWith { [bcombat_cover_drive_move, AGLToASL _destination] };
	[0, []]
};

// Pressure (0-1): see bcombat_cover_pressure_low. _incoming false is an explicit request to take cover.
bcombat_fnc_cover_pressure = {
	params ["_unit", "_incoming", "_trigger", ["_suppression", -1]];

	if (!_incoming || { _trigger == "hit" }) exitWith { 1 };
	if (_suppression < 0) then { _suppression = _unit getVariable ["bcombat_suppression_level", 0]; };
	[_suppression, bcombat_cover_pressure_low, bcombat_cover_pressure_high] call bcombat_fnc_utility_ramp
};

// Explicit inputs keep the curve independent of live events and clock reads.
bcombat_fnc_cover_press_terms = {
	params ["_drive", "_pressure", "_bold", "_alert", "_since"];
	createHashMapFromArray [
		["drive", _drive * bcombat_cover_press_drive],
		["bold", _drive * bcombat_cover_press_bold * _bold],
		["alert", _drive * bcombat_cover_press_alert * _alert / 100],
		["commitment", _drive * bcombat_cover_press_hold * ((1 - _since / bcombat_cover_press_hold_time) max 0)],
		["pressure", -bcombat_cover_press_pressure * _pressure]
	]
};

bcombat_fnc_cover_press_score = {
	params ["_terms"];
	(_terms get "drive") + (_terms get "bold") + (_terms get "alert") + (_terms get "commitment") + (_terms get "pressure")
};

// Experimental: Answer Close Fire. The comparison above gives a soldier who is shot at nothing for a shot that he already
// has, so any cover nearby wins and he spends the seconds that decide a close fight on the run. With the setting on, the
// shot in hand is an option of its own, worth less the farther off the enemy and the heavier the fire. While it is worth
// anything he does not lie down either (stance_set).
// It outranks a run to cover. A low wall he can duck behind where he stands is worth 65 and full cover 75.
bcombat_answer_value = 80;
// Full value up to the first perceived range (m), none from the second.
bcombat_answer_range = [100, 150];
bcombat_answer_level = 60;
// The first round after this long (s) without one gives him bcombat_answer_find seconds to find the shooter: 96% of
// soldiers shot at from 80 m had found him 2 s after the first close round.
bcombat_answer_quiet = 15;
bcombat_answer_find = 2;

// Called for every close round and hit, before the reaction to it.
bcombat_fnc_answer_note = {
	params ["_unit"];
	private _last = _unit getVariable ["bcombat_answer_last", -1e6];
	_unit setVariable ["bcombat_answer_last", time];
	if (time - _last >= bcombat_answer_quiet) then { _unit setVariable ["bcombat_answer_until", time + bcombat_answer_find]; };
};

// What the shot is worth to him, 0-1: the best of the shooter, his own target and the nearest enemy, each only where he has
// found the man himself and has him in view. Until he has found any, the place the rounds seem to come from stands in for
// it, for as long as the first look lasts. _pose asks for another stance than the one he is in.
bcombat_fnc_answer_worth = {
	params ["_unit", ["_shooter", objNull], ["_pose", ""]];
	if (!bcombat_allow_answer_fire || { (_unit getVariable ["bcombat_suppression_level", 0]) > bcombat_answer_level }) exitWith { 0 };
	private _weapon = currentWeapon _unit;
	if (
		_weapon == "" || { _unit ammo _weapon == 0 } || { !canFire _unit }
		|| { !([_unit] call bcombat_fnc_may_open_fire) }
		|| { [_unit] call bcombat_fnc_fire_locked_by_mission }
		|| { _unit getVariable ["bcombat_lof_blocked", false] }
	) exitWith { 0 };

	if (_pose == "") then { _pose = [_unit] call bcombat_fnc_stance_get; };
	(bcombat_stance_heights get _pose) params ["_muzzle", "_eye"];
	private _eyeASL = (getPosASL _unit) vectorAdd [0, 0, _eye];
	private _near = { linearConversion (bcombat_answer_range + [_this, 1, 0, true]) };
	private _reach = [_unit] call bcombat_fnc_weapon_max_range;
	private _found = false;
	private _worth = 0;
	private _seen = [];
	{
		if (isNull _x || { _x in _seen } || { !alive _x } || { !([_unit, _x] call bcombat_fnc_is_enemy) }) then { continue };
		_seen pushBack _x;
		private _raw = _unit targetKnowledge _x;
		if (([_unit, _raw] call bcombat_fnc_opening_age) < 0) then { continue };
		([_unit, [_raw, time] call bcombat_fnc_knowledge_from_raw] call bcombat_fnc_anchor_from_knowledge) params ["_known", "_point"];
		if (!_known) then { continue };
		_found = true;
		private _range = _unit distance2D _point;
		private _value = _range call _near;
		if (
			_value > _worth && { _range < _reach }
			&& { ([_unit, "VIEW", _x] checkVisibility [_eyeASL, _point]) > bcombat_visibility_threshold }
			&& { [_unit, _point, _muzzle, _x, 2.5] call bcombat_fnc_muzzle_probe_clear }
		) then { _worth = _value; };
	} forEach [_shooter, assignedTarget _unit, _unit findNearestEnemy _unit];
	if (_found || { time >= (_unit getVariable ["bcombat_answer_until", -1]) }) exitWith { _worth };

	([_unit, _shooter] call bcombat_fnc_get_fire_bearing) params ["_heard", "_from"];
	if (_heard) then { (_unit distance2D _from) call _near } else { 0 }
};

// stance_set asks only where it would lay a soldier flat. One who is already down stays down.
bcombat_fnc_answer_stays = {
	params ["_unit"];
	bcombat_allow_answer_fire && { stance _unit in ["STAND", "CROUCH"] }
		&& { ([_unit, objNull, "Middle"] call bcombat_fnc_answer_worth) > 0 }
};

// A screen only replaces part of the open risk over the next 20 seconds.
// Seven seconds of visual denial include bloom delay and misses in stationary trials.
bcombat_smoke_window = 20;
bcombat_smoke_useful = 7;
bcombat_smoke_cost = 8;

bcombat_fnc_cover_smoke_bound = {
	params ["_press"];
	private _open = _press get "pressure";
	(_press get "drive") + (_press get "bold") + (_press get "alert") + _open
		+ bcombat_smoke_useful / bcombat_smoke_window * (bcombat_cover_soft - _open) - bcombat_smoke_cost
};

// A temporary halt can hide ongoing lateral travel. Project the current
// objective across the perceived line, at most one metre per second of
// the comparison window. No objective means no inferred displacement.
bcombat_fnc_smoke_crossing = {
	params ["_base", "_heading", "_point"];
	if (_heading isEqualTo []) exitWith { 0 };
	private _step = _heading vectorDiff _base;
	private _ray = _point vectorDiff _base;
	private _cross = abs ((_step select 0) * (_ray select 1) - (_step select 1) * (_ray select 0));
	private _reach = bcombat_smoke_window; // 1 m/s
	_cross / ((_point distance2D _base) max 1) * (_reach / ((_heading distance2D _base) max _reach))
};

// Return signed terms and the effective fraction separately. Never borrow
// commitment from Press or the route credit from a competing move.
bcombat_fnc_cover_smoke_terms = {
	params ["_press", "_exposure", "_speed", "_ready", "_line", ["_crossing",0]];
	private _goal = (_press get "drive") + (_press get "bold") + (_press get "alert");
	private _open = _press get "pressure";
	private _delay = [4,1] select _ready;
	// Both estimates concern leaving the same line. Use the tighter limit
	// once. Allow two metres of drift, as for a changed sighting.
	private _motion = (1 - ([_speed,0,3] call bcombat_fnc_utility_ramp)) min (2 / (2 max _crossing));
	private _q = _exposure * _motion * ((bcombat_smoke_useful - (_delay - 1)) max 0) / bcombat_smoke_window;
	private _terms = createHashMapFromArray [
		["objective", _goal], ["pause", -_goal * _delay / bcombat_smoke_window], ["open", _open],
		["screen", _q * (bcombat_cover_soft - _open)],
		["sight", [0, -_q * bcombat_cover_fight_engage_bonus] select _line], ["switch", -bcombat_smoke_cost]
	];
	private _total = _goal + (_terms get "pause") + _open + (_terms get "screen") + (_terms get "sight") - bcombat_smoke_cost;
	[_total, _terms, [_q, _exposure, _motion, _delay, _line, _crossing]]
};

bcombat_fnc_cover_press_utility = {
	params ["_unit", "_drive", "_pressure"];
	private _terms = [
		_drive, _pressure, [_unit] call bcombat_fnc_initiative_disposition, [_unit] call bcombat_fnc_alertness,
		time - (_unit getVariable ["bcombat_cover_press_at", -1e6])
	] call bcombat_fnc_cover_press_terms;
	[_terms] call bcombat_fnc_cover_press_score
};

// Read the current order before any voluntary decision. A planned step need not be an explicit move.
bcombat_fnc_cover_plan = {
	params ["_unit", "_incoming"];
	private _baseASL = getPosASL _unit;
	private _command = currentCommand _unit;
	private _speed = vectorMagnitude velocity _unit;
	private _inMotion = _speed >= 1.5;
	private _plan = if (_incoming && { _command == "MOVE" || { _inMotion } }) then { expectedDestination _unit } else { [] };
	_plan params [["_destination", []], ["_planMode", ""]];
	private _hasDestination = count _destination >= 2 && { (_destination select [0, 2]) isNotEqualTo [0, 0] };
	private _moving = _inMotion || { _hasDestination && { _baseASL distance2D _destination > 1.2 } };
	// An initiative peek walk is bCombat's own, not an order, so incoming fire may interrupt it.
	private _explicitMove = _command == "MOVE" && { _moving || { [_unit] call bcombat_fnc_is_player_led } } && {
		!([_unit] call bcombat_fnc_in_formation)
		&& { ([_unit] call bcombat_fnc_task_get_name) != "bcombat_fnc_task_peek" }
		&& {
			[_unit] call bcombat_fnc_is_player_led
			|| { _planMode in ["", "DoNotPlan", "DoNotPlanFormation"] }
			|| { !_hasDestination }
		}
	};
	[_baseASL, _command, _inMotion, _destination, _planMode, _hasDestination, _moving, _explicitMove, _speed]
};

// The same precision gate applies to perceived positions and incoming fire bearings.
bcombat_fnc_cover_anchor = {
	params ["_unit", "_shooter", "_baseASL", "_incoming"];
	private _evidence = [];
	private _anchor = [_unit, _shooter, _evidence] call bcombat_fnc_get_threat_anchor;
	_anchor params ["_hasAnchor", "_threatASL", "_error"];
	// A rough bearing is adequate for general caution. Precise sidestepping needs a tighter lane.
	if (_incoming && { _hasAnchor } && { _error > 2 max (0.2 * (_baseASL distance2D _threatASL)) }) then {
		_hasAnchor = false;
		_threatASL = [];
		_anchor = [false, [], _error];
	};
	// Under fire from a shooter it cannot place, the soldier uses where the fire came from, held to the
	// same precision. The point stands for an enemy the soldier has not perceived: good for cover tests, never a
	// place to look or fire at.
	private _fromBearing = false;
	if (_incoming && { !_hasAnchor }) then {
		private _bearing = [_unit, _shooter] call bcombat_fnc_get_fire_bearing;
		_bearing params ["_hasBearing", "_bearingASL", "_bearingError"];
		if (_hasBearing && { _bearingError <= 2 max (0.2 * (_baseASL distance2D _bearingASL)) }) then {
			_anchor = _bearing;
			_hasAnchor = true;
			_threatASL = _bearingASL;
			_error = _bearingError;
			_fromBearing = true;
			[{ format ["fire bearing unit=%1 shooter=%2 error=%3", _unit, _shooter, _error toFixed 1] }, 30] call bcombat_fnc_debug;
		};
	};

	[_anchor, _fromBearing, _evidence]
};

// The snapshot belongs to one synchronous decision. Search, scoring and reporting share it.
bcombat_fnc_cover_situation = {
	params ["_unit", "_shooter", "_incoming", "_trigger", "_proximity", "_priority", ["_oldPos", []]];
	private _contact = _trigger == "contact";
	private _planned = _incoming || _contact;
	private _plan = [_unit, _planned] call bcombat_fnc_cover_plan;
	private _ownLeg = !_contact && { ([_unit, "trigger", ""] call bcombat_fnc_cover_field) == "contact" }
		&& { [_unit] call bcombat_fnc_cover_moving };
	if (_ownLeg) then {
		_plan set [3, [_unit] call bcombat_fnc_cover_target];
		_plan set [5, true];
		_plan set [7, false];
	};
	if (_oldPos isNotEqualTo [] && { (_plan select 5) } && { (_plan select 3) distance2D _oldPos <= 2.5 }) then {
		_plan set [3, []];
		_plan set [5, false];
	};
	_plan params ["_baseASL", "_command", "_inMotion", "_destination", "_mode", "_hasDestination", "_moving", "_explicit", "_speed"];
	([_unit, _shooter, _baseASL, _incoming] call bcombat_fnc_cover_anchor) params ["_anchor", "_bearing", "_evidence"];
	_anchor params ["_placed", "_point", "_error"];
	([_unit, _destination, _hasDestination, _point, _placed, _oldPos] call bcombat_fnc_cover_drive) params ["_raw", "_heading"];
	private _suppression = _unit getVariable ["bcombat_suppression_level", 0];
	private _pressure = [_unit, _planned, _trigger, _suppression] call bcombat_fnc_cover_pressure;
	private _drive = _raw * (1 - _pressure);
	private _intent = if (_incoming) then {
		[_unit, _placed && { !_bearing }, _proximity, _trigger, _suppression] call bcombat_fnc_cover_reactive_intent
	} else { "evade" };
	private _canMove = [_unit] call bcombat_fnc_can_move_to_cover
		&& { _unit == leader _unit || { bcombat_cover_mode == 1 } }
		&& { [_unit, _priority] call bcombat_fnc_owner_may_act };
	private _last = _unit getVariable ["bcombat_move_to_cover_checktime", [-2, 0] select (!_incoming)];
	// A hit can reopen an ordinary search, including after Stay or no result.
	// A future timestamp belongs to committed movement or attack recovery.
	private _throttled = time - _last <= 1 && { _trigger != "hit" || { _last > time } };
	private _search = if (!_canMove) then { "locked" } else { ["ready", "throttled"] select _throttled };
	private _mission = toUpper (unitPos _unit);
	// Only an incoming reaction has a posture consumer. Requests and voluntary
	// contact walks must work at the current body height.
	private _canDuck = _incoming && { _unit checkAIFeature "SUPPRESSION" }
		&& { _mission == "AUTO" || { _mission == toUpper (_unit getVariable ["bcombat_stance", ""]) } };
	if (_contact) then {
		_intent = "fight";
		_search = ["locked", "ready"] select _canMove;
	};
	private _slot = if (_planned) then { [_unit] call bcombat_fnc_cover_slot_anchor } else { [] };
	createHashMapFromArray [
		["unit", _unit], ["enemy", _shooter], ["time", time], ["trigger", _trigger], ["priority", _priority],
		["incoming", _incoming], ["hit", _trigger == "hit"], ["proximity", _proximity], ["intent", _intent],
		["base", _baseASL], ["order", _command], ["mode", _mode], ["destination", _destination], ["hasDestination", _hasDestination],
		["ownLeg", _ownLeg], ["inMotion", _inMotion], ["moving", _moving], ["speed", _speed], ["explicit", _explicit], ["action", [_unit] call bcombat_fnc_task_get_name],
		["stance", stance _unit], ["mission", _mission], ["duck", _canDuck], ["stances", [_unit] call bcombat_fnc_cover_peek_stances],
		["slot", _slot], ["area", [_unit, ["evade", "hold"] select _contact] call bcombat_fnc_leash_area], ["canMove", _canMove], ["search", _search],
		["anchor", _anchor], ["source", [["unknown", "knowledge"] select _placed, "bearing"] select _bearing],
		["age", [_evidence param [1, -1], -1] select _bearing], ["contact", _evidence param [0, objNull]],
		["suppression", _suppression], ["alert", [_unit] call bcombat_fnc_alertness], ["bold", [_unit] call bcombat_fnc_initiative_disposition],
		["raw", _raw], ["heading", _heading], ["pressure", _pressure], ["drive", _drive],
		["pressAt", _unit getVariable ["bcombat_cover_press_at", -1e6]]
	]
};

// Stay and Continue get no progress, slot cost or path credit. Probing never requests posture.
bcombat_fnc_cover_held = {
	params ["_s"];
	(_s get "anchor") params ["_hasAnchor", "_threatASL"];
	if (!_hasAnchor) exitWith { [] };
	private _unit = _s get "unit";
	private _shooter = _s get "enemy";
	private _baseASL = _s get "base";
	private _destination = _s get "destination";
	private _options = [];
	private _offer = {
		params ["_kind", "_pos", "_object", "_height", "_posture", "_probeHeight"];
		private _terms = createHashMap;
		private _score = [_pos, _pos, _threatASL, true, "hard", _height, false, bcombat_cover_stay_bonus, false, [], _terms] call bcombat_fnc_cover_score;
		private _meta = createHashMapFromArray [["class", "hard"], ["height", _height], ["terms", _terms], ["probeHeight", _probeHeight]];
		_options pushBack [_kind, _score, [ASLToAGL _pos, _object, 0, _meta], _posture];
	};
	// A moving soldier cannot stay by issuing a stop. A queued step while stationary can still compete.
	if (!(_s get "inMotion") || { !(_s get "incoming") && { (_s get "trigger") != "contact" } }) then {
		private _currentStance = _s get "stance";
		private _heights = switch (_currentStance) do {
			case "PRONE": { [[0.30, "Down"]] };
			case "CROUCH": { [[1.0, "Middle"], [0.30, "Down"]] };
			default { [[1.45, ""], [1.0, "Middle"], [0.30, "Down"]] };
		};
		private _canDuck = _s get "duck";
		{
			_x params ["_height", "_preferred"];
			if (_forEachIndex > 0 && { !_canDuck }) exitWith {};
			([_baseASL, _height, _threatASL, _unit, _shooter] call bcombat_fnc_close_cover_probe) params ["_blocked", "_object"];
			if (_blocked) exitWith {
				private _heightClass = ["low", "full"] select (_height >= 1.45);
				["stay", _baseASL, _object, _heightClass, [_preferred, ""] select (!_canDuck), _height] call _offer;
			};
		} forEach _heights;
	};

	if (_s get "hasDestination") then {
		private _destASL = AGLToASL _destination;
		private _travel = _baseASL distance _destASL;
		if (
			_travel > 1.2 && { _travel <= ([8, bcombat_halt_max_travel] select (_s get "ownLeg")) }
			&& { abs ((_destASL select 2) - (_baseASL select 2)) < 1.5 }
		) then {
			private _full = ([_destASL, 1.45, _threatASL, _unit, _shooter] call bcombat_fnc_close_cover_probe) select 0;
			private _lowHeight = [_s get "stance"] call bcombat_fnc_cover_body_height;
			if (_full || { _s get "ownLeg" && { _lowHeight < 1.45 } && { ([_destASL, _lowHeight, _threatASL, _unit, _shooter] call bcombat_fnc_close_cover_probe) select 0 } }) then {
				["continue", _destASL, objNull, ["low", "full"] select _full, "", [_lowHeight, 1.45] select _full] call _offer;
			};
		};
	};
	_options
};

// Search scope depends on motion and knowledge. The explicit request keeps its original radii.
bcombat_fnc_cover_pool = {
	params ["_s"];
	if ((_s get "trigger") == "contact") exitWith {
		private _unit = _s get "unit";
		private _anchor = _s get "anchor";
		private _search = [_anchor, bcombat_halt_max_travel, [_s get "slot", _s get "drive", _s get "heading"]];
		private _r = bcombat_halt_max_travel + 5;
		private _pool = [_unit, _s get "enemy", _r min (bcombat_cover_radius select 0), _r min (bcombat_cover_radius select 1), _s get "area", _search, [_s get "base", _anchor]] call bcombat_fnc_cover_collect;
		private _mission = [_unit, "fight"] call bcombat_fnc_leash_area;
		// Only voluntary walks must work in the current pose. Reject low
		// standing options cheaply, then confirm the actual height once per
		// remaining finalist before allocating either scoring budget.
		private _bodyHeight = [_s get "stance"] call bcombat_fnc_cover_body_height;
		_pool set [4, (_pool select 4) select {
			private _ret = _x select 1;
			private _pos = _ret select 0;
			private _d = _unit distance2D _pos;
			_d >= bcombat_halt_min_travel && { _d <= bcombat_halt_max_travel }
				&& { _d <= (bcombat_cover_radius select ((_ret select 2) == 1)) }
				&& { ((_ret select 3) get "class") == "hard" }
				&& { _bodyHeight < 1.35 || { ((_ret select 3) get "height") == "full" } }
				&& { _mission isEqualTo [] || { _pos inArea _mission } }
				&& { [_unit, _pos] call bcombat_fnc_can_move_to_cover }
				&& { ([AGLToASL _pos, _bodyHeight, _anchor select 1, _unit, _s get "enemy"] call bcombat_fnc_close_cover_probe) select 0 }
		}];
		_pool
	};
	private _radius = bcombat_cover_radius;
	private _search = [];
	private _anchor = _s get "anchor";
	if (_s get "incoming") then {
		private _reach = ((_radius select 0) max (_radius select 1)) max 1;
		if (_s get "inMotion") then { _reach = _reach min (14 + ((_reach - 14) max 0) * (_s get "drive")); };
		if !(_anchor select 0) then { _reach = _reach min 5; };
		_radius = [(_radius select 0) min _reach, [0, (_radius select 1) min _reach] select (_anchor select 0)];
		_search = [_anchor, _reach, [_s get "slot", _s get "drive", _s get "heading"]];
	};
	[_s get "unit", _s get "enemy", _radius select 0, _radius select 1, _s get "area", _search, [_s get "base", _anchor]] call bcombat_fnc_cover_collect
};

// Upper bound only for an anchored search. Forward progress cannot exceed travel,
// and shelter refunds at most its per-metre rate. Full and low have different
// engagement bonuses. There is no roof bonus with an anchor.
bcombat_fnc_cover_move_bound = {
	params ["_s"];
	if (!((_s get "anchor") select 0) || { bcombat_cover_path_shelter > 1 }) exitWith { 1e6 };
	private _fight = (_s get "intent") == "fight" && { (_s get "stances") isNotEqualTo [] };
	private _low = bcombat_cover_hard_low + ([0, bcombat_cover_fight_engage_bonus] select _fight);
	private _full = bcombat_cover_hard_full + ([0, (bcombat_cover_fight_engage_bonus - bcombat_cover_fight_full_discount) max 0] select _fight);
	private _net = (_s get "drive") * bcombat_cover_forward_weight + bcombat_cover_path_shelter - 1;
	(_low max _full) + bcombat_cover_approach_bonus + (_net max 0) * bcombat_cover_forward_cap
};

// Smoke protects the present line only. Finish the bounded destination search
// first so no speculative screen can prune the alternative needed at admission.
bcombat_fnc_cover_smoke_option = {
	params ["_s", "_press", "_incumbent"];
	private _status = [];
	_s set ["smoke", _status];
	if ((_incumbent select 1) >= ([_press] call bcombat_fnc_cover_smoke_bound)) exitWith { _status pushBack "bounded"; [] };
	private _unit = _s get "unit";
	private _enemy = _s get "enemy";
	// An unsettled MOVE may be a mission order. It need not prevent the
	// existing HOLD cover policy, but gives no licence to pause for smoke.
	if ((_s get "order") == "MOVE" && { !(_s get "hasDestination") } && { !([_unit] call bcombat_fnc_in_formation) }) exitWith {
		_status pushBack "unsettled move"; []
	};
	if (_s get "ownLeg" || { (_s get "source") != "knowledge" } || { _enemy != (_s get "contact") }) exitWith { _status pushBack "no independent fix"; [] };
	if (time - (_unit getVariable ["bcombat_smoke_grenades_checktime", -2]) <= 1) exitWith { _status pushBack "throttled"; [] };
	private _proposal = [_unit, _enemy, _s get "evidence", _s get "orders", _status] call bcombat_fnc_smoke_proposal;
	if (_proposal isEqualTo []) exitWith { [] };
	_proposal params ["_fix", "", "", "", "_exposure", "_ready"];
	private _weapon = currentWeapon _unit;
	private _line = [_unit] call bcombat_fnc_may_open_fire && { _weapon != "" && { _unit ammo _weapon > 0 } }
		&& { (_fix select 1) <= ([_unit] call bcombat_fnc_weapon_max_range) };
	private _crossing = [_s get "base", _s get "heading", _fix select 0] call bcombat_fnc_smoke_crossing;
	([_press, _exposure, _s get "speed", _ready, _line, _crossing] call bcombat_fnc_cover_smoke_terms) params ["_score", "_terms", "_inputs"];
	if (bcombat_debug_enable) then { _status append [_inputs, _score, _terms]; };
	["smoke", _score, _proposal, "", _terms]
};

bcombat_fnc_cover_choose = {
	params ["_s", "_options"];
	private _terms = [
		_s get "drive", _s get "pressure", _s get "bold", _s get "alert", (_s get "time") - (_s get "pressAt")
	] call bcombat_fnc_cover_press_terms;
	_options pushBack ["press", [_terms] call bcombat_fnc_cover_press_score, [], "", _terms];
	private _worth = if (_s get "incoming") then { [_s get "unit", _s get "enemy"] call bcombat_fnc_answer_worth } else { 0 };
	if (_worth > 0) then {
		private _shot = createHashMapFromArray [
			["shot", bcombat_answer_value * _worth],
			["pressure", -([_s get "suppression", _s get "bold", true] call bcombat_fnc_recover_value)]
		];
		_options pushBack ["answer", (_shot get "shot") + (_shot get "pressure"), [], "", _shot];
	};
	// Only skip collection when a held option already wins. Press must know
	// whether it declined a feasible run before it can claim commitment.
	if ((_s get "search") == "ready" && { count _options > 1 }) then {
		private _bound = [_s] call bcombat_fnc_cover_move_bound;
		if (_options findIf { (_x select 0) != "press" && { (_x select 1) >= _bound } } >= 0) then {
			_s set ["search", "dominated"];
		};
	};
	private _pool = if ((_s get "search") == "ready") then {
		[_s] call bcombat_fnc_cover_pool
	} else {
		[_s get "base", _s get "anchor", 8, (group (_s get "unit")) getVariable ["bcombat_cover_blacklist", []], []]
	};
	// With only Press and no finalists there are no route or stance terms.
	private _counts = [0,0];
	private _best = _options select 0;
	private _cover = [];
	if (count _options > 1 || { (_pool select 4) isNotEqualTo [] }) then {
		private _contact = (_s get "trigger") == "contact";
		_counts = [_s get "unit", _s get "enemy", _s get "intent", _pool, _options, _s get "stances",
			if (_contact) then { [_s get "alert"] call bcombat_fnc_contact_cost } else { 0 }, _contact
		] call bcombat_fnc_cover_evaluate;
		if (_contact) then {
			_options = _options select { (_x select 0) != "cover" || { (((_x select 2) select 3) get "engage") != "" } };
		};
		_best = [_options] call bcombat_fnc_utility_best;
		_cover = [_options select { (_x select 0) == "cover" }] call bcombat_fnc_utility_best;
	};
	if ("evidence" in _s && { (_s get "search") != "throttled" }) then {
		private _smoke = [_s, _terms, _best] call bcombat_fnc_cover_smoke_option;
		if (_smoke isNotEqualTo []) then {
			_s set ["alternative", _best];
			_options pushBack _smoke;
			_best = [_options] call bcombat_fnc_utility_best;
		};
	};
	[_best, _options, _cover, _counts, _s]
};

// The overlay reads the first five fields. Keep only one destination there, and retain full
// precision for the winner and runner-up in debug mode.
bcombat_fnc_cover_decision_note = {
	params ["_result", "_outcome"];
	_result params ["_winner", "_options", "_cover", "_counts", "_s"];
	private _unit = _s get "unit";
	private _scores = (_options select { (_x select 0) != "cover" }) apply { [_x select 0, round (_x select 1)] };
	private _terms = createHashMap;
	if (_cover isNotEqualTo []) then {
		_scores pushBack ["cover", round (_cover select 1)];
		_terms = ((_cover select 2) select 3) get "terms";
	};
	private _note = [_s get "time", _winner select 0, _scores, _terms, [_s get "drive", _s get "pressure"]];
	if (bcombat_debug_enable) then {
		private _explain = {
			params ["_opt"];
			if (_opt isEqualTo []) exitWith { [] };
			_opt params ["_kind", "_total", "_payload"];
			if (_kind in ["press","answer","smoke"]) exitWith { [_kind, _total, _opt select 4] };
			private _meta = _payload select 3;
			[[_kind, _payload select 0], _total, _meta get "terms", _meta get "routeStatus", _meta get "engageStatus", _meta get "path"]
		};
		private _others = +_options;
		_others deleteAt (_options find _winner);
		private _runner = [_others] call bcombat_fnc_utility_best;
		// Intervals describe missing measurements. They never add points.
		private _unknown = [];
		{
			if ((_x select 0) != "cover") then { continue };
			private _spot = _x select 2;
			if (((_spot select 3) get "routeStatus") == "budget") then {
				private _refund = bcombat_cover_path_shelter * ((_s get "base") distance2D (_spot select 0));
				_unknown pushBack [_spot select 0, [0,_refund], (_x select 1) + _refund >= (_winner select 1)];
			};
		} forEach _options;
		_note pushBack [_s get "trigger", [_winner] call _explain, [_runner] call _explain, _s get "search", _counts, _outcome, _s get "source",
			_s get "age", (_s get "anchor") select 2, _s getOrDefault ["smoke",[]], _s getOrDefault ["admission",""],
			[_cover] call _explain, _unknown, _s getOrDefault ["applied",_outcome]];
	};
	_unit setVariable ["bcombat_cover_decision", _note];
	[{ format ["cover decision unit=%1 %2", _unit, _note] }, 30] call bcombat_fnc_debug;
};
