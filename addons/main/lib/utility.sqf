// ----------------------------------------
// bCombat Library: utility.sqf
// ----------------------------------------
// The cover decision as one scored choice. A soldier under fire weighs, in
// bcombat_fnc_cover_score's units:
//   stay      the protection where he stands, as a candidate with no travel, plus bcombat_cover_stay_bonus
//   continue  the protection at the point he is already walking to, scored the same way
//   press     carrying on: fire from here, or keep advancing (bcombat_fnc_cover_press_utility)
//   cover     the best spot bcombat_fnc_find_cover_pos found
// and the highest wins (bcombat_fnc_evasive_cover). Mission locks and orders stay hard gates in front of it: they
// decide whose soldier it is, not what he prefers. How the winner is carried out (doMove or moveTo, the posture) is
// left to the code that already does it.

// Being in cover already is worth this much over reaching the same cover: no run, no arrival tolerance. At 20 a
// protected stance or a protected destination always outscores a move (bcombat_cover_score_ceiling).
bcombat_cover_stay_bonus = 20;
// The best score a cover candidate can reach with a threat anchor: full-height hard cover (55) with a sheltered
// approach (8). The direction term cannot add to it while bcombat_cover_forward_weight <= 1, because a candidate
// never gains more metres along the heading than it costs in travel. The path term's give-back for a sheltered run
// can lift an advancing soldier's forward run a few points above it (bcombat_fnc_cover_path_term); the ceiling stays,
// so held cover is kept without a search. Raising it made a crouched soldier behind cover (his stay scored as low
// cover, 65) search on every pass, and the throttled searches return before the stay's ducking posture is applied. The
// search runs only when the best option that does not move scores below this.
bcombat_cover_score_ceiling = 63;

// The [name, score, ...] entry of _options with the highest score; the earlier one wins a tie. [] for none.
bcombat_fnc_utility_best = {
	params [["_options", [], [[]]]];

	private _best = [];
	{
		if (_best isEqualTo [] || { (_x select 1) > (_best select 1) }) then { _best = _x; };
	} forEach _options;
	_best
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
	params ["_unit", "_destination", "_hasDestination", "_threatASL", "_hasAnchor"];

	if ([_unit] call bcombat_fnc_in_engine_attack) exitWith {
		(expectedDestination _unit) params [["_attackPos", []]];
		private _head = if (_attackPos isEqualType [] && { count _attackPos >= 2 } && { (_attackPos select [0, 2]) isNotEqualTo [0, 0] }
			&& { _unit distance2D _attackPos > 2 }) then {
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
	params ["_unit", "_incoming", "_trigger"];

	if (!_incoming || { _trigger == "hit" }) exitWith { 1 };
	[_unit getVariable ["bcombat_suppression_level", 0], bcombat_cover_pressure_low, bcombat_cover_pressure_high] call bcombat_fnc_utility_ramp
};

// The value of carrying on rather than moving to cover, with _drive the drive left after pressure; see
// bcombat_cover_press_drive.
bcombat_fnc_cover_press_utility = {
	params ["_unit", "_drive", "_pressure"];

	private _push = 0;
	if (_drive > 0) then {
		private _bold = [_unit] call bcombat_fnc_initiative_disposition;
		private _alert = ([_unit] call bcombat_fnc_alertness) / 100;
		_push = _drive * (bcombat_cover_press_drive + bcombat_cover_press_bold * _bold + bcombat_cover_press_alert * _alert);
		private _since = time - (_unit getVariable ["bcombat_cover_press_at", -1e6]);
		_push = _push + _drive * bcombat_cover_press_hold * ((1 - _since / bcombat_cover_press_hold_time) max 0);
	};
	_push - bcombat_cover_press_pressure * _pressure
};

// Records the decision for the dev overlay and the debug log: [time, winner, [[name, score], ...], cover terms,
// [drive, pressure]]. The cover terms are the best cover candidate's score by term, whether or not it won.
bcombat_fnc_cover_decision_note = {
	params ["_unit", "_winner", "_options", ["_terms", createHashMap], ["_inputs", []]];

	private _scores = _options apply { [_x select 0, round (_x select 1)] };
	_unit setVariable ["bcombat_cover_decision", [time, _winner, _scores, _terms, _inputs]];
	[{ format ["cover decision unit=%1 -> %2 %3 inputs=%4 terms=%5", _unit, _winner, _scores, _inputs, _terms] }, 30] call bcombat_fnc_debug;
};

// Read the current order before any voluntary decision. A planned step need not be an explicit move.
bcombat_fnc_cover_plan = {
	params ["_unit", "_incoming"];
	private _baseASL = getPosASL _unit;
	private _command = currentCommand _unit;
	private _inMotion = vectorMagnitude (velocity _unit) >= 1.5;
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
	[_baseASL, _command, _inMotion, _destination, _planMode, _hasDestination, _moving, _explicitMove]
};

// The same precision gate applies to perceived positions and incoming fire bearings.
bcombat_fnc_cover_anchor = {
	params ["_unit", "_shooter", "_baseASL", "_incoming"];
	private _anchor = [_unit, _shooter] call bcombat_fnc_get_threat_anchor;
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

	[_anchor, _fromBearing]
};

// Compare the body heights available here and at the planned destination.
bcombat_fnc_cover_held = {
	params ["_unit", "_shooter", "_baseASL", "_incoming", "_moving", "_hasAnchor", "_threatASL", "_hasDestination", "_destination"];
	// The cover decision: the options are scored in bcombat_fnc_cover_score's units and the best wins (lib/utility.sqf).
	// Stay and continue are cover the soldier already has: no slot cost, no travel, plus bcombat_cover_stay_bonus.
	private _ctxHere = [[], 0, []];
	private _options = [];
	private _posture = "";
	private _meta = [];
	if (_hasAnchor && { !_moving || { !_incoming } }) then {
		private _currentStance = stance _unit;
		private _heights = switch (_currentStance) do {
			case "PRONE": { [[0.30, "Down"]] };
			case "CROUCH": { [[1.0, "Middle"], [0.30, "Down"]] };
			default { [[1.45, ""], [1.0, "Middle"], [0.30, "Down"]] };
		};
		// Strong mission posture orders outrank a weak suppression preference.
		private _missionStance = toUpper (unitPos _unit);
		private _canDuck = _unit checkAIFeature "SUPPRESSION"
			&& { _missionStance == "AUTO" || { _missionStance == toUpper (_unit getVariable ["bcombat_stance", ""]) } };
		{
			_x params ["_height", "_preferred"];
			if (_forEachIndex > 0 && { !_canDuck }) exitWith {};
			([_baseASL, _height, _threatASL, _unit, _shooter] call bcombat_fnc_close_cover_probe) params ["_blocked", "_object"];
			if (_blocked) exitWith {
				private _heightClass = ["low", "full"] select (_height >= 1.45);
				_options pushBack ["stay", [_baseASL, _baseASL, _threatASL, true, "hard", _heightClass, false, bcombat_cover_stay_bonus, false, _ctxHere] call bcombat_fnc_cover_score];
				_posture = [_preferred, ""] select (!_canDuck);
				_meta = [_baseASL, _object, "hard", _heightClass, _threatASL, time];
			};
		} forEach _heights;
	};

	if (_options isEqualTo [] && { _hasAnchor && { _hasDestination } }) then {
		private _destASL = AGLToASL _destination;
		private _travel = _baseASL distance _destASL;
		if (
			_travel > 1.2 && { _travel <= 8 }
			&& { abs ((_destASL select 2) - (_baseASL select 2)) < 1.5 }
			&& { ([_destASL, 1.45, _threatASL, _unit, _shooter] call bcombat_fnc_close_cover_probe) select 0 }
		) then {
			_options pushBack ["continue", [_destASL, _destASL, _threatASL, true, "hard", "full", false, bcombat_cover_stay_bonus, false, _ctxHere] call bcombat_fnc_cover_score];
		};
	};

	[_options, _posture, _meta]
};
