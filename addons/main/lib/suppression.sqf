// ----------------------------------------
// bCombat Library: suppression.sqf
// ----------------------------------------
// Incoming-bullet reactions, pure-SQF suppression PFH/recovery/stance helpers, and skill modulation.

bcombat_suppression_units = [];
bcombat_suppression_pfh = -1;
bcombat_lof_units = [];
bcombat_lof_pfh = -1;
bcombat_suppress_burst_units = [];
bcombat_suppress_burst_pfh = -1;
bcombat_bullet_window_seq = 0;
// Longest wait for a measured Suppressed pass distance after an unknown-proximity Cause 9 before reacting anyway.
// On 2.22 dedicated servers, Suppressed for the same round arrives one simulation frame after Cause 9.
bcombat_bullet_proximity_grace = 0.25;
// Seconds an evasive "stay" posture (for example prone behind a low barrier) outlasts the last
// confirming close pass, before normal suppression posture (such as a crouch to fire over it) resumes.
bcombat_evasive_duck_hold = 3;

bcombat_fnc_calc_bullet_penalty = {
	params [
		["_unit", objNull, [objNull]],
		["_shooter", objNull, [objNull]],
		["_cover", false, [false, ""]],
		["_dist", 0, [0]],
		["_ang", 0, [0]],
		["_hdiff", 0, [0]],
		["_proximity", -1, [0]]
	];

	private _coverTier = if (_cover isEqualType "") then {
		_cover
	} else {
		["hard", "exposed"] select _cover
	};

	private _coverFactor = switch (_coverTier) do {
		case "hard": { 0.55 };
		case "soft": { 0.85 };
		default { 1.0 };
	};

	private _proxFactor = if (_proximity >= 0) then {
		0.25 + (3.45 / (1 + (0.85 * (_proximity min 12))))
	} else {
		1.0
	};

	private _penalty = (bcombat_penalty_bullet * _proxFactor) + ((_ang / 180) * bcombat_penalty_flanking);

	if ([_unit, _shooter] call bcombat_fnc_knprec > 10) then {
		_penalty = _penalty + bcombat_penalty_enemy_unknown;
	};

	if (bcombat_allow_lowerground_penalty && { _dist > 0 }) then {
		_penalty = _penalty * (1 + (((_hdiff / _dist) min 1) max -0.5));
	};

	_penalty = _penalty * _coverFactor;

	(round (_penalty * (1 - (_unit getVariable ["bcombat_skill", skill _unit]))) min 100) max 1
};

bcombat_fnc_react_safe_ambush = {
	params [["_unit", objNull, [objNull]], ["_shooter", objNull, [objNull]], ["_deferReaction", false]];

	private _grp = group _unit;
	private _leader = leader _grp;
	if !(behaviour _leader in ["SAFE", "CARELESS"]) exitWith {};

	private _isCareless = behaviour _leader == "CARELESS";

	if ([_grp] call bcombat_fnc_group_can_escalate) then {
		_grp setBehaviour "COMBAT";
	};

	if (!_isCareless) then {
		// A mission can keep the group SAFE throughout a burst.
		private _until = _grp getVariable ["bcombat_ambush_until", 0];
		_grp setVariable ["bcombat_ambush_until", time + 30];
		if (time < _until) exitWith {};
		// Only the soldier under fire is suppressed. Squadmates are surprised, not shot at: they get alertness and
		// the same stance window, and keep their accuracy (roadmap D1).
		{
			if (local _x) then {
				private _mid = time + 15 + random 15;
				private _max = time + 30 + random 30;
				switch (true) do {
					case (_x == _unit && { _deferReaction }): {
						[_x, bcombat_penalty_safe_mode, time, _mid, _max] call bcombat_fnc_suppression_accumulate;
					};
					case (_x == _unit): {
						[_x, 15, bcombat_penalty_safe_mode, time, _mid, _max, _shooter] call bcombat_fnc_fsm_trigger;
					};
					case (bcombat_alert_ambush > 0): {
						([_x, _shooter] call bcombat_fnc_get_threat_anchor) params ["_ok", "_anchorASL", "_error"];
						[_x, bcombat_alert_ambush, "ambush", [[], _anchorASL] select _ok, [-1, _error] select _ok] call bcombat_fnc_alert_raise;
						[_x, 15, 0, time, _mid, _max, _shooter] call bcombat_fnc_fsm_trigger;
					};
				};
			};
		} forEach units _grp;
	};
};

// Chance (0-100) that a soldier under fire reaches for smoke. It rises with suppression: a pinned soldier
// smokes, one taking a stray round mostly runs for the cover it found (roadmap A6).
bcombat_fnc_smoke_chance = {
	params [["_unit", objNull, [objNull]]];
	25 + 0.75 * (((_unit getVariable ["bcombat_suppression_level", 0]) max 0) min 100)
};

// No day/night gate: smoke blocks night-vision sight lines as well as daylight ones (roadmap A6).
bcombat_fnc_react_smoke = {
	params [["_unit", objNull, [objNull]], ["_shooter", objNull, [objNull]], ["_dist", 0, [0]]];

	if !(
		bcombat_allow_smoke_grenades
		&& { time - (_unit getVariable ["bcombat_smoke_grenades_checktime", 0]) > 1 }
	) exitWith { false };

	_unit setVariable ["bcombat_smoke_grenades_checktime", time];

	private _throwSmoke = false;

	if (
		!([_unit] call bcombat_fnc_has_reactive_task)
		&& { random 1 <= ((_unit skill "general") ^ 0.5) }
		&& { random 100 < ([_unit] call bcombat_fnc_smoke_chance) }
		&& { _dist > 50 }
		&& { ([_unit, "smoke"] call bcombat_fnc_find_throwable_muzzle) != "" }
		&& { _unit == leader _unit || { _unit == formLeader _unit } || { vectorMagnitude (velocity _unit) < 3 } }
		&& { [_unit, _shooter] call bcombat_fnc_knprec < 25 }
		&& { vectorMagnitude (velocity _shooter) < 3 }
	) then {
		_throwSmoke = [_unit, _shooter] call bcombat_fnc_handle_smoke_grenade;

		if (_throwSmoke) then {
			"bcombat_stats_throw_smoke" call bcombat_fnc_increment_player_stat;
		};

		_unit setVariable ["bcombat_smoke_grenades_checktime", time + 10];
	};

	_throwSmoke
};

// Returns "stay", "continue", "move", "smoke", "press" (cover was found, but carrying on scored higher: no smoke for a
// run he declined, return fire still welcome), or "" when another reaction may be useful.
// Native events compare short, hard-cover options. Explicit cover requests use the configured search radii.
// _trigger names the request in the decision log; it defaults to "incoming fire" or "request". _proximity is the
// pass distance of the incoming round (-1 unknown), which picks the move's intent (roadmap A1).
bcombat_fnc_evasive_cover = {
	params ["_unit", "_shooter", ["_incoming", true], ["_requireBearing", false], ["_smokeDistance", -1], ["_trigger", ""], ["_proximity", -1]];

	if !(
		[_unit] call bcombat_fnc_is_ai_unit
		&& { bcombat_allow_cover }
		&& { _unit checkAIFeature "COVER" }
		&& { !([_unit] call bcombat_fnc_is_command_busy) }
	) exitWith { "" };
	if (([_unit] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_move_to_cover") exitWith { ["", "move"] select _incoming };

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
	private _recent = _unit getVariable ["bcombat_evasive_cover", []];
	_recent params [["_previous", ""], ["_previousShooter", objNull], ["_previousPos", []], ["_expires", 0], ["_posture", ""], ["_previousDest", []]];
	if (
		_incoming && { time < _expires } && { _shooter == _previousShooter }
		&& { _baseASL distance _previousPos <= 1.25 }
		&& { _destination isEqualTo _previousDest }
		&& { _previous != "stay" || { !_moving } }
	) exitWith {
		// Each confirming pass extends the protective posture.
		if (_previous == "stay") then { _recent set [6, time + bcombat_evasive_duck_hold]; };
		_previous
	};
	if (_incoming) then { _unit setVariable ["bcombat_evasive_cover", nil]; };

	private _canMove = [_unit] call bcombat_fnc_can_move_to_cover;
	private _priority = bcombat_task_prio_cover;
	if (!_incoming && {
		!_canMove
		|| { time - (_unit getVariable ["bcombat_move_to_cover_checktime", 0]) <= 1 }
		|| { !([_unit, _priority] call bcombat_fnc_owner_may_act) }
	}) exitWith { "" };

	private _anchor = [_unit, _shooter] call bcombat_fnc_get_threat_anchor;
	_anchor params ["_hasAnchor", "_threatASL", "_error"];
	// A rough bearing is adequate for general caution. Precise sidestepping needs a tighter lane.
	if (_incoming && { _hasAnchor } && { _error > 2 max (0.2 * (_baseASL distance2D _threatASL)) }) then {
		_hasAnchor = false;
		_threatASL = [];
		_anchor = [false, [], _error];
	};
	// Roadmap A3: under fire from a shooter it cannot place, the soldier uses where the fire came from, held to the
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
			[{ format ["A3 fire bearing unit=%1 shooter=%2 error=%3", _unit, _shooter, _error toFixed 1] }, 30] call bcombat_fnc_debug;
		};
	};

	if (_requireBearing && { !_hasAnchor }) exitWith { ["", "continue"] select _explicitMove };

	// Roadmap A12 part 2: the options are scored in bcombat_fnc_cover_score's units and the best wins (lib/utility.sqf).
	// Stay and continue are cover the soldier already has: no slot cost, no travel, plus bcombat_cover_stay_bonus.
	private _ctxHere = [[], 0, []];
	private _options = [];
	private _posture = "";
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
				_unit setVariable ["bcombat_cover_meta", [_baseASL, _object, "hard", _heightClass, _threatASL, time]];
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

	// Keeps cover the soldier already has ("stay" or "continue").
	private _keep = {
		params ["_decision", ["_terms", createHashMap]];
		if (_decision == "continue") then { _posture = ""; };
		[_unit, _decision, _options, _terms] call bcombat_fnc_cover_decision_note;
		if (_incoming) then {
			// The decision is cached for 1 s. A protective posture lasts until close fire has paused
			// for bcombat_evasive_duck_hold seconds, so suppression recovery does not undo it between rounds.
			_unit setVariable ["bcombat_evasive_cover", [_decision, _shooter, _baseASL, time + 1, _posture, _destination, time + bcombat_evasive_duck_hold]];
		};
		_decision
	};
	private _held = [_options] call bcombat_fnc_utility_best;
	// Nothing found by a search could beat cover the soldier already has: decide without one.
	if (_held isNotEqualTo [] && { (_held select 1) >= bcombat_cover_score_ceiling }) exitWith { [_held select 0] call _keep };

	// Only interrupt an ongoing MOVE when the task can hand it back to the AI or formation.
	if (_incoming && { _explicitMove }) exitWith { "continue" };

	if (
		!_canMove
		|| { _unit != leader _unit && { bcombat_cover_mode != 1 } }
		|| { time - (_unit getVariable ["bcombat_move_to_cover_checktime", -2]) <= 1 }
		|| { !([_unit, _priority] call bcombat_fnc_owner_may_act) }
	) exitWith { "" };

	private _area = [_unit, "evade"] call bcombat_fnc_leash_area;

	// Roadmap A12 part 2: the advance drive left after the fire's pressure (lib/utility.sqf).
	([_unit, _destination, _hasDestination, _threatASL, _hasAnchor] call bcombat_fnc_cover_drive) params ["_drive", "_headASL"];
	private _pressure = [_unit, _incoming, _trigger] call bcombat_fnc_cover_pressure;
	_drive = _drive * (1 - _pressure);

	private _radius = bcombat_cover_radius;
	private _search = [];
	if (_incoming) then {
		// Cap an exposed runner's detour. A short engine-planned step at walking pace is not a run:
		// COMBAT units often have one queued by the time a Cause-9 window resolves after the T9 grace.
		// The cap widens with the drive toward the configured radius: an advancing soldier may look for cover
		// further along his way, and the score's exposure term prices the longer run.
		// With an uncertain bearing, only consider very close outdoor shelter.
		private _reach = ((_radius select 0) max (_radius select 1)) max 1;
		if (_inMotion) then { _reach = _reach min (14 + ((_reach - 14) max 0) * _drive); };
		if (!_hasAnchor) then { _reach = _reach min 5; };
		_radius = [(_radius select 0) min _reach, [0, (_radius select 1) min _reach] select _hasAnchor];
		// Roadmap A2: a formation member's spot near its slot wins a tie (bcombat_fnc_cover_slot_cost).
		_search = [_anchor, _reach, [[_unit] call bcombat_fnc_cover_slot_anchor, _drive, _headASL]];
	};

	_unit setVariable ["bcombat_move_to_cover_checktime", time];
	// A fire bearing always evades (roadmap A3): "fight" would pick a spot with a line to the bearing point, near an
	// enemy the soldier has not perceived.
	private _intent = if (_incoming) then {
		[_unit, _hasAnchor && { !_fromBearing }, _proximity, _trigger] call bcombat_fnc_cover_reactive_intent
	} else {
		"evade"
	};
	private _cover = [_unit, _shooter, _radius, _area, _search, _intent] call bcombat_fnc_find_cover_pos;
	_options pushBack ["press", [_unit, _drive, _pressure] call bcombat_fnc_cover_press_utility];
	private _coverTerms = createHashMap;
	if (!isNil "_cover") then {
		private _coverMeta = _cover select 3;
		private _coverScore = 1;
		if (_coverMeta isEqualType createHashMap) then {
			_coverScore = _coverMeta getOrDefault ["score", 1];
			_coverTerms = _coverMeta getOrDefault ["terms", _coverTerms];
		};
		_options pushBack ["cover", _coverScore];
	};
	private _best = [_options] call bcombat_fnc_utility_best;
	if ((_best select 0) in ["stay", "continue"]) exitWith { [_best select 0, _coverTerms] call _keep };
	[_unit, _best select 0, _options, _coverTerms, [_drive, _pressure]] call bcombat_fnc_cover_decision_note;
	if ((_best select 0) != "cover") exitWith {
		// Pressing on by choice (it beat cover the soldier could have taken) starts the hysteresis and says so, so the
		// caller does not throw smoke for the run he declined. Without any cover found, the old "" stands.
		private _result = ["", "press"] select (!isNil "_cover");
		if (_result == "press") then { _unit setVariable ["bcombat_cover_press_at", time]; };
		if (_incoming) then {
			_unit setVariable ["bcombat_evasive_cover", [_result, _shooter, _baseASL, time + 1, "", _destination]];
		};
		_result
	};

	// A longer exposed run can wait if the existing smoke reaction is viable. Not toward a spot chosen to fire from
	// (roadmap A1): the smoke would blind the line of fire it was chosen for.
	private _coverMeta = _cover select 3;
	if (
		_smokeDistance >= 0
		&& { !(_coverMeta isEqualType createHashMap && { (_coverMeta getOrDefault ["engage", ""]) != "" }) }
		&& { _baseASL distance (AGLToASL (_cover select 0)) > 14 }
		&& { [_unit, _shooter, _smokeDistance] call bcombat_fnc_react_smoke }
	) exitWith { "smoke" };

	if (_trigger == "") then { _trigger = ["request", "incoming fire"] select _incoming; };
	if !([_unit, "bcombat_fnc_task_move_to_cover", _priority, [_cover, _shooter, _trigger]] call bcombat_fnc_task_set) exitWith { "" };

	private _ttl = [25, 45] select ((_cover select 2) == 1);
	[_unit, _cover select 0, _ttl] call bcombat_fnc_cover_blacklist_add;
	_unit setVariable ["bcombat_move_to_cover_checktime", time + 10];
	"bcombat_stats_move_cover" call bcombat_fnc_increment_player_stat;
	"move"
};

// Backward-compatible explicit request. True only if a new cover move was queued.
bcombat_fnc_react_cover = {
	params [["_unit", objNull, [objNull]], ["_shooter", objNull, [objNull]]];

	([_unit, _shooter, false] call bcombat_fnc_evasive_cover) == "move"
};

bcombat_fnc_react_return_fire = {
	params [
		["_unit", objNull, [objNull]],
		["_shooter", objNull, [objNull]],
		["_visible", false, [false]],
		["_dist", 0, [0]],
		["_speed", 0, [0]],
		["_ang", 0, [0]],
		["_isSilenced", false, [false]]
	];

	if !(
		bcombat_allow_fire_back
		&& { !_isSilenced }
		&& { random 1 <= (_unit skill "general") }
		&& { !(fleeing _unit) }
		&& { !(captive _unit) }
		&& { canFire _unit }
		&& { _unit ammo (currentWeapon _unit) > 0 }
		&& { [_unit] call bcombat_fnc_may_open_fire }
		&& { _dist < ([_unit] call bcombat_fnc_weapon_max_range) }
		&& { time - (_unit getVariable ["bcombat_return_fire_checktime", 0]) > 1 }
		&& { !([_unit] call bcombat_fnc_is_command_busy) }
	) exitWith {};

	"bcombat_stats_incoming_bullets3" call bcombat_fnc_increment_player_stat;

	private _level = _unit getVariable ["bcombat_suppression_level", 0];

	if (
		_visible
		&& { _speed < 3.5 || { _dist < 50 } }
		&& { [_unit, _shooter] call bcombat_fnc_knprec < 2 }
		&& { isHidden _unit || { _level <= 35 } || { [currentWeapon _unit] call bcombat_fnc_is_mgun } }
		&& { _ang < 104 || { _speed == 0 } }
		&& { random 100 > _level }
	) then {
		_unit setVariable ["bcombat_return_fire_checktime", time];
		if !([_unit, _shooter, false] call bcombat_fnc_lof_can_dispatch) exitWith {
			"bcombat_stats_lof_blocked" call bcombat_fnc_increment_player_stat;
			[{ format ["T7 lof return-fire-blocked unit=%1 enemy=%2 dist=%3", _unit, _shooter, _dist] }, 8] call bcombat_fnc_debug;
		};

		"bcombat_stats_return_fire" call bcombat_fnc_increment_player_stat;
		[_unit, "bcombat_fnc_task_fire", bcombat_task_prio_return_fire, [_shooter, 2]] call bcombat_fnc_task_set;

		if (bcombat_debug_enable && { 8 in bcombat_debug_levels }) then {
			private _msg = format ["bcombat_fnc_bullet_incoming() - RETURN FIRE: unit=%1, enemy=%2, distance=%3, angle=%4", _unit, _shooter, _dist, _ang];
			[_msg, 8] call bcombat_fnc_debug;
		};
	} else {
		if (
			bcombat_allow_suppressive_fire
			// Not alongside a reactive task or a burst still running; an initiative task is ended below.
			&& { [_unit, bcombat_owner_prio_reaction, "fire"] call bcombat_fnc_owner_may_act }
			// An initiative fire task on this shooter already lays the same burst (task_fire_engage, mode 1).
			&& { !([_unit, _shooter] call bcombat_fnc_task_fires_at) }
			&& { _ang < 75 || { _speed == 0 } }
			&& { [_unit, _shooter] call bcombat_fnc_knprec < 10 }
			&& { _level <= 50 }
			&& { _dist > (bcombat_suppressive_fire_distance select 0) }
			&& { _dist < (bcombat_suppressive_fire_distance select 1) }
		) then {
			private _duration = if ([currentWeapon _unit] call bcombat_fnc_is_mgun) then {
				bcombat_suppressive_fire_duration select 1
			} else {
				bcombat_suppressive_fire_duration select 0
			};
			// Standalone suppression issues its own commands, so an initiative action steps aside first.
			[_unit] call bcombat_fnc_task_yield_initiative;
			if ([_unit, _shooter, _duration] call bcombat_fnc_suppress) then {
				"bcombat_stats_suppress" call bcombat_fnc_increment_player_stat;
			};
			_unit setVariable ["bcombat_return_fire_checktime", time];
		};
	};
};

bcombat_fnc_react_watch_six = {
	params [
		["_unit", objNull, [objNull]],
		["_shooter", objNull, [objNull]],
		["_isSilenced", false, [false]]
	];

	if (
		!bcombat_allow_fire_back_group
		|| { _isSilenced }
		|| { [_unit, _shooter] call bcombat_fnc_knprec >= 2 }
	) exitWith {};

	{
		if (
			local _x
			&& { !isPlayer _x }
			&& { _x != _unit }
			&& { _x != _shooter }
			&& { time - (_x getVariable ["bcombat_return_fire_checktime", 0]) > 1 }
			&& { !([_x] call bcombat_fnc_is_command_busy) }
			&& { !(captive _x) }
			&& { !(fleeing _x) }
			&& { canFire _x }
			&& { [_x] call bcombat_fnc_may_open_fire }
			&& { random 1 <= (_x skill "general") || { isPlayer (leader _x) } }
			&& { [_x] call bcombat_fnc_is_active }
			&& { _unit distance _x < bcombat_fire_back_group_max_friend_distance }
			&& { _x distance _shooter < bcombat_fire_back_group_max_enemy_distance }
			&& { _x distance _shooter < ([_x] call bcombat_fnc_weapon_max_range) }
			&& { (_x getVariable ["bcombat_suppression_level", 0]) <= 50 }
			&& { time - (_x getVariable ["bcombat_suppression_time", 1]) > bcombat_incoming_bullet_timeout }
			&& { !([_x] call bcombat_fnc_has_reactive_task) }
			&& { random 100 > (_x getVariable ["bcombat_suppression_level", 0]) }
			&& { _x ammo (currentWeapon _x) > 0 }
		) then {
			private _helperSpeed = vectorMagnitude (velocity _x);

			if (
				_helperSpeed < 3.5
				&& { [_x, _shooter] call bcombat_fnc_relativeDirTo < 60 || { _helperSpeed < 1 } }
				&& { [_x, _shooter] call bcombat_fnc_is_visible }
				&& { [_x, _shooter, false] call bcombat_fnc_lof_can_dispatch }
			) then {
				"bcombat_stats_watch_six" call bcombat_fnc_increment_player_stat;
				[_x, "bcombat_fnc_task_fire", bcombat_task_prio_watch_six, [_shooter, 1]] call bcombat_fnc_task_set;
				_x setVariable ["bcombat_return_fire_checktime", time];

				if (bcombat_debug_enable && { 8 in bcombat_debug_levels }) then {
					private _msg = format [
						"bcombat_fnc_bullet_incoming() - HELP: helper unit=%1, suppressed unit=%2, enemy=%3, distance=%4, angle=%5",
						_x,
						_unit,
						_shooter,
						_x distance _shooter,
						[_x, _shooter] call bcombat_fnc_relativeDirTo
					];
					[_msg, 8] call bcombat_fnc_debug;
				};
			};
		};
	} forEach units (group _unit);
};

bcombat_fnc_bullet_incoming = {
	if (canSuspend) exitWith { [bcombat_fnc_bullet_incoming, _this] call CBA_fnc_directCall };
	params [
		["_unit", objNull, [objNull]],
		["_shooter", objNull, [objNull]],
		["_dangerPos", [0, 0, 0], [[]]],
		["_measuredProximity", -1, [0]],
		["_projectile", objNull, [objNull]]
	];

	if !(
		[_unit] call bcombat_fnc_is_ai_unit
		&& { [_unit] call bcombat_fnc_is_in_detail_range }
		&& { _unit != _shooter }
		&& { [_unit, _shooter] call bcombat_fnc_is_enemy }
	) exitWith {};

	"bcombat_stats_incoming_bullets1" call bcombat_fnc_increment_player_stat;

	// Cause 9's _dangerPos is the shooter's position, not the pass point, so its proximity stays unknown (-1).
	private _dist = _unit distance _shooter;
	// Roadmap A3: each round the Suppressed EH delivers refreshes where the fire came from, before the window below
	// reacts to it. A Cause 9 has no projectile.
	if (!isNull _projectile) then { [_unit, _shooter, _projectile, _dist] call bcombat_fnc_fire_bearing_record; };
	private _penalty = 0;
	private _lastSupTime = _unit getVariable ["bcombat_suppression_time", -999];
	private _now = time;

	if (_now - _lastSupTime > bcombat_incoming_bullet_timeout) then {
		// An earlier Cause-9 window waiting on its proximity grace (0.25 s > 0.10 s timeout)
		// would be invalidated and starved under a sustained Cause-9-only burst when this new
		// window overwrites bcombat_bullet_last_window. Resolve it before replacing it (a measured
		// pass reacts synchronously below, so it supersedes the unmeasured window instead).
		if (_measuredProximity < 0) then {
			private _prevWin = _unit getVariable ["bcombat_bullet_last_window", []];
			if (count _prevWin >= 14 && { !(_prevWin select 12) }) then {
				[_unit, _prevWin select 11] call bcombat_fnc_bullet_react;
			};
		};

		"bcombat_stats_incoming_bullets2" call bcombat_fnc_increment_player_stat;
		_unit setVariable ["bcombat_suppression_time", _now];
		_unit setVariable ["bcombat_suppression_threat", [_shooter, _now]];

		// Unified three-tier cover classification ("hard" FIRE-occluded, "soft" smoke/foliage, "exposed").
		([_unit, _shooter] call bcombat_fnc_classify_cover) params ["_coverTier", "_visible"];
		private _speed = vectorMagnitude (velocity _unit);
		private _ang = [_unit, _shooter] call bcombat_fnc_relativeDirTo;
		private _hdiff = ((getPosASL _shooter) select 2) - ((getPosASL _unit) select 2);
		private _isSilenced = [_shooter, currentWeapon _shooter] call bcombat_fnc_weapon_is_silenced;

		_penalty = [_unit, _shooter, _coverTier, _dist, _ang, _hdiff, _measuredProximity] call bcombat_fnc_calc_bullet_penalty;

		private _levelBefore = _unit getVariable ["bcombat_suppression_level", 0];
		private _distant = _dist > bcombat_danger_distance && { _levelBefore < 10 };
		private _min = _now + (if (_distant) then { [5, 0] select (_speed > 3.5) } else { 5 + random 5 });
		private _mid = _now + 10 + (if (_distant) then { random 10 } else { random 5 });
		private _max = _now + 15 + random 15;
		private _suppressed = [_unit, _penalty, _min, _mid, _max] call bcombat_fnc_suppression_accumulate;
		private _levelAfterAccum = _unit getVariable ["bcombat_suppression_level", 0];
		bcombat_bullet_window_seq = bcombat_bullet_window_seq + 1;
		private _windowId = bcombat_bullet_window_seq;
		// [time, shooter, proximity, levelBefore, levelAfterAccum, penalty, coverTier, dist, ang, hdiff, suppressed, id, reacted, [visible, speed, silenced]]
		_unit setVariable [
			"bcombat_bullet_last_window",
			[_now, _shooter, _measuredProximity, _levelBefore, _levelAfterAccum, _penalty, _coverTier, _dist, _ang, _hdiff, _suppressed, _windowId, false, [_visible, _speed, _isSilenced]]
		];
		[_unit, _shooter, true] call bcombat_fnc_react_safe_ambush;
		if (_penalty > 5) then { [_unit, _shooter] call bcombat_fnc_danger; };

		if (!_isSilenced) then {
			[_unit, _shooter] call bcombat_fnc_reveal;
		};

		// Choose the window's single reaction from its best proximity estimate. A measured pass reacts now.
		// An unknown-proximity Cause 9 waits for the Suppressed refinement that normally follows a frame later,
		// or for the grace to expire, so callback order cannot change smoke/cover/return-fire choices.
		if (_measuredProximity >= 0) then {
			[_unit, _windowId] call bcombat_fnc_bullet_react;
		} else {
			[bcombat_fnc_bullet_react, [_unit, _windowId], bcombat_bullet_proximity_grace] call CBA_fnc_waitAndExecute;
		};
	} else {
		private _win = _unit getVariable ["bcombat_bullet_last_window", []];
		if (_measuredProximity >= 0 && { count _win >= 14 } && { (_win select 0) == _lastSupTime }) then {
			_win params [
				"_winTime", "_winShooter", "_winProx", "_levelBefore", "_levelAfterAccum",
				"_prevPenalty", "_winCoverTier", "_winDist", "_winAng", "_winHdiff", "_winSuppressed", "_windowId"
			];
			if (
				_winSuppressed
				&& { _winProx < 0 || { _measuredProximity < _winProx } }
			) then {
				private _useCover = _winCoverTier;
				private _useDist = _winDist;
				private _useAng = _winAng;
				private _useHdiff = _winHdiff;
				if (_shooter != _winShooter) then {
					_useCover = ([_unit, _shooter] call bcombat_fnc_classify_cover) select 0;
					_useDist = _dist;
					_useAng = [_unit, _shooter] call bcombat_fnc_relativeDirTo;
					_useHdiff = ((getPosASL _shooter) select 2) - ((getPosASL _unit) select 2);
				};
				_penalty = [_unit, _shooter, _useCover, _useDist, _useAng, _useHdiff, _measuredProximity] call bcombat_fnc_calc_bullet_penalty;
				private _replaceExact = (_winProx < 0 && { _winShooter == _shooter });
				if (_replaceExact || { _penalty > _prevPenalty }) then {
					private _desiredAccum = ((ceil (_levelBefore + ((100 - _levelBefore) * _penalty / 100))) max 0) min 100;
					private _curLevel = _unit getVariable ["bcombat_suppression_level", 0];
					private _newLevel = if (_curLevel == _levelAfterAccum) then {
						if (_replaceExact) then { _desiredAccum } else { _curLevel max _desiredAccum }
					} else {
						(_curLevel + ((_desiredAccum - _levelAfterAccum) max 0)) min 100
					};
					_unit setVariable ["bcombat_suppression_level", _newLevel];
					[_unit, _newLevel] call bcombat_fnc_suppression;
					if (_penalty > 5 && { _prevPenalty <= 5 }) then {
						[_unit, _shooter] call bcombat_fnc_danger;
					};
					_win set [2, _measuredProximity];
					_win set [4, _desiredAccum];
					_win set [5, _penalty];
				};
			};

			// The measured pass is the best estimate this window will get: resolve a pending Cause-9 reaction now.
			[_unit, _windowId] call bcombat_fnc_bullet_react;
		};
	};

	if (bcombat_debug_enable && { 9 in bcombat_debug_levels }) then {
		private _msg = format [
			"bcombat_fnc_bullet_incoming() - Unit=%1, shooter=%2, proximity=%3, distance=%4, penalty=%5, skill=%6",
			_unit,
			_shooter,
			_measuredProximity,
			_dist,
			_penalty,
			_unit getVariable "bcombat_skill"
		];
		[_msg, 9] call bcombat_fnc_debug;
	};
};

// Runs the window's single reaction (smoke -> cover -> return fire, stance dive, group support) once per
// bullet window, reading the refined suppression level. Stale, superseded, or already-resolved windows are ignored.
bcombat_fnc_bullet_react = {
	params [["_unit", objNull, [objNull]], ["_windowId", -1, [0]]];

	if (isNull _unit) exitWith {};
	private _win = _unit getVariable ["bcombat_bullet_last_window", []];
	if (count _win < 14 || { (_win select 11) != _windowId } || { _win select 12 }) exitWith {};
	_win set [12, true];

	if !([_unit] call bcombat_fnc_is_ai_unit) exitWith {};

	_win params ["", "_shooter", "_proximity", "", "", "", "", "_dist", "_ang", "", "_suppressed", "", "", "_ctx"];
	_ctx params ["_visible", "_speed", "_isSilenced"];
	if (isNull _shooter) exitWith {};

	if (alive _shooter) then {
		// Close shelter is compared first. Smoke is left for when no cover answer applies,
		// or for a longer exposed run that evasive_cover hands back as "smoke".
		private _cover = [_unit, _shooter, true, false, _dist, "", _proximity] call bcombat_fnc_evasive_cover;
		private _throwSmoke = _cover == ""
			&& { !([_unit] call bcombat_fnc_is_command_busy) }
			&& { [_unit, _shooter, _dist] call bcombat_fnc_react_smoke };

		if (!_throwSmoke && { _cover in ["", "stay", "press"] }) then {
			[_unit, _shooter, _visible, _dist, _speed, _ang, _isSilenced] call bcombat_fnc_react_return_fire;
		};
	};

	if (_suppressed) then { [_unit, 1, _shooter] call bcombat_fnc_suppression_react; };
	[_unit, _shooter, _isSilenced] call bcombat_fnc_react_watch_six;
};

bcombat_fnc_suppression_is_active = {
	params [["_unit", objNull, [objNull]]];

	!isNull _unit && { _unit getVariable ["bcombat_suppression_active", false] }
};

// Shared exit guard for pure-SQF suppression tracking.
bcombat_fnc_suppression_can_run = {
	params [["_unit", objNull, [objNull]]];

	!isNull _unit
		&& { alive _unit }
		&& { !isNil "bcombat_init_done" }
		&& { _unit checkAIFeature "SUPPRESSION" }
		&& { [_unit] call bcombat_fnc_is_ai_unit }
};

// Synchronous suppression step handler (invoked on trigger and on 1 Hz recovery ticks).
// Computes head visibility lazily ONLY on bullet/hit events (1, 11) so recovery ticks run zero raycasts.
bcombat_fnc_suppression_step = {
	params [
		["_unit", objNull, [objNull]],
		["_event", 0, [0]],
		["_enemy", objNull, [objNull]]
	];

	private _level = _unit getVariable ["bcombat_suppression_level", 0];
	private _timeoutMin = _unit getVariable ["bcombat_suppression_timeout_min", 0];
	private _timeoutMid = _unit getVariable ["bcombat_suppression_timeout_mid", 0];
	private _timeoutMax = _unit getVariable ["bcombat_suppression_timeout_max", 0];
	private _timeoutStanceAnim = _unit getVariable ["bcombat_suppression_stance_anim", -3];
	private _timeoutStanceWait = _unit getVariable ["bcombat_suppression_stance_wait", 0];
	private _priority = [_event] call bcombat_fnc_suppression_event_priority;
	private _previousPriority = _unit getVariable ["bcombat_suppression_stance_priority", 0];

	private _droppedPeek = false;
	if ((_event == 11 || { _level > 65 }) && { (_unit getVariable ["bcombat_peek_stance", ""]) != "" }) then {
		_unit setVariable ["bcombat_peek_stance", nil];
		_droppedPeek = true;
	};

	if (
		[_unit] call bcombat_fnc_is_on_foot
		&& { _droppedPeek || { time >= _timeoutStanceWait } || { _priority >= _previousPriority } }
	) then {
		private _st = [_unit, _timeoutMin, _timeoutMid, _timeoutMax] call bcombat_fnc_stance_set;
		private _evasive = _unit getVariable ["bcombat_evasive_cover", []];
		private _maintainMove = (_evasive param [0, ""]) == "continue"
			&& { time < (_evasive param [3, 0]) };
		if (_droppedPeek && { _st == "" }) then {
			_st = [_unit] call bcombat_fnc_stance_get;
		};
		private _isHighEvent = _event in [1, 11];
		private _movingToCover = [_unit] call bcombat_fnc_cover_moving;
		private _hopping = [_unit] call bcombat_fnc_hop_active;
		private _throwing = ([_unit] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_throw";

		if (_st != "" && { !_throwing }) then {
			if (_droppedPeek || { _isHighEvent } || { time > _timeoutStanceWait }) then {
				// Both forced animations below are rifle poses. A weaponless unit cannot hold one and stands up.
				if (
					!_movingToCover
					&& { !_hopping }
					&& { _isHighEvent }
					&& { _st == "Down" }
					&& { stance _unit != "PRONE" }
					&& { primaryWeapon _unit != "" } && { currentWeapon _unit == primaryWeapon _unit }
					&& { time - _timeoutStanceAnim > 5 }
					&& { !isNull _enemy }
					&& { [_unit, _enemy] call bcombat_fnc_is_visible_head }
				) then {
					_timeoutStanceAnim = time;
					_unit playMoveNow "AmovPpneMstpSrasWrflDnon";
				};

				// Re-asserting the same stance every tick mid-hop is wasted work on an animation-driven run.
				if (!([_unit] call bcombat_fnc_hop_active) || { (_unit getVariable ["bcombat_stance", ""]) != _st }) then {
					_unit setUnitPosWeak _st;
				};
				_unit setVariable ["bcombat_stance", _st];
				if (!_movingToCover) then {
					_timeoutStanceWait = time + 3;
					_unit setVariable ["bcombat_suppression_stance_priority", _priority];
				};
			};
		} else {
			if (
				!_movingToCover
				&& { !_hopping }
				&& { !_maintainMove }
				&& { !_throwing }
				&& { bcombat_allow_prone_rolls }
				&& { _isHighEvent }
				&& { !isPlayer _unit }
				&& { [_unit] call bcombat_fnc_can_reposition }
				&& { !([_unit, "move"] call bcombat_fnc_owner_holds) }
				&& { random 1 < bcombat_prone_roll_chance }
				&& { primaryWeapon _unit != "" } && { currentWeapon _unit == primaryWeapon _unit }
				&& { vectorMagnitude (velocity _unit) < 1 }
				&& { time - _timeoutStanceAnim > 3 }
				&& { stance _unit == "PRONE" }
				&& { !isNull _enemy }
				&& { [_unit, _enemy] call bcombat_fnc_is_visible_head }
			) then {
				// Never roll out from behind nearby hard cover or clip sideways into solid obstacles.
				private _rollAnchor = [_unit, _enemy] call bcombat_fnc_get_threat_anchor;
				private _inCover = (_rollAnchor select 0) && { ([_unit, _rollAnchor select 1, _enemy] call bcombat_fnc_unit_in_cover) select 0 };
				if (!_inCover) then {
					private _uASL = getPosASL _unit;
					private _originASL = [_uASL select 0, _uASL select 1, (_uASL select 2) + 0.30];
					private _fwd = vectorDir _unit;
					private _right = [_fwd select 1, -(_fwd select 0), 0];
					private _left = [-(_fwd select 1), _fwd select 0, 0];
					private _rightClear = !([_originASL vectorAdd (_right vectorMultiply 2.2), _originASL, _unit, _enemy] call bcombat_fnc_is_hard_occluded);
					private _leftClear = !([_originASL vectorAdd (_left vectorMultiply 2.2), _originASL, _unit, _enemy] call bcombat_fnc_is_hard_occluded);

					private _rollAnim = "";
					if (_leftClear && { _rightClear }) then {
						_rollAnim = ["amovppnemstpsraswrfldnon_amovppnemevaslowwrfldr", "amovppnemstpsraswrfldnon_amovppnemevaslowwrfldl"] select (random 1 > 0.5);
					} else {
						if (_leftClear) then { _rollAnim = "amovppnemstpsraswrfldnon_amovppnemevaslowwrfldl"; };
						if (_rightClear) then { _rollAnim = "amovppnemstpsraswrfldnon_amovppnemevaslowwrfldr"; };
					};

					if (_rollAnim != "") then {
						_timeoutStanceAnim = time;
						_unit playMoveNow _rollAnim;
						if (random 1 > 0.5) then {
							_unit playMove _rollAnim;
						};
					};
				};
			};
		};

		_unit setVariable ["bcombat_suppression_stance_anim", _timeoutStanceAnim];
		_unit setVariable ["bcombat_suppression_stance_wait", _timeoutStanceWait];

		if (bcombat_debug_enable && { 1 in bcombat_debug_levels }) then {
			private _msg = format [
				"[%1] suppression step - level=%2, event=%3, stance=%4, timeout=%5, enemy=%6, skill=%7",
				_unit,
				_level,
				_event,
				_st,
				_timeoutMax,
				_enemy,
				_unit getVariable "bcombat_skill"
			];
			[_msg, 1] call bcombat_fnc_debug;
		};

	};

	[_unit, _level] call bcombat_fnc_suppression;
};

// Lightweight idle-cooldown stance refresh (runs when _level == 0 and time < timeout_max).
// Performs zero raycasts and zero skill updates.
bcombat_fnc_suppression_refresh_stance = {
	params [
		["_unit", objNull, [objNull]],
		["_timeoutMin", 0, [0]],
		["_timeoutMid", 0, [0]],
		["_timeoutMax", 0, [0]],
		["_timeoutStanceWait", 0, [0]]
	];

	if ([_unit] call bcombat_fnc_is_on_foot && { time > _timeoutStanceWait }) then {
		private _st = [_unit, _timeoutMin, _timeoutMid, _timeoutMax] call bcombat_fnc_stance_set;
		if (_st != "") then {
			if (!([_unit] call bcombat_fnc_hop_active) || { (_unit getVariable ["bcombat_stance", ""]) != _st }) then {
				_unit setUnitPosWeak _st;
			};
			_unit setVariable ["bcombat_stance", _st];
			if (!([_unit] call bcombat_fnc_cover_moving)) then {
				_timeoutStanceWait = time + 3;
			};
		};
	};

	_timeoutStanceWait
};

// True when nearby hard cover protects _unit's current posture from _threatASL. Full-height cover always does;
// low cover only does when the aim-height ray (the same ray incoming fire is classified with) is occluded,
// so a soldier standing behind a waist-high wall is exposed for both suppression and recovery.
bcombat_fnc_recovery_cover_protects = {
	params [["_unit", objNull, [objNull]], ["_threatASL", [], [[]]], ["_enemy", objNull, [objNull]]];

	([_unit, _threatASL, _enemy] call bcombat_fnc_unit_in_cover) params ["_inCover", "_fullHeight"];
	_inCover && { _fullHeight || { [_threatASL, aimPos _unit, _unit, _enemy] call bcombat_fnc_is_hard_occluded } }
};

// Evaluates cover-sensitive recovery multiplier from perceived threat context only (1.35 hard cover, 1.0 soft/unknown, 0.75 exposed).
bcombat_fnc_suppression_recovery_factor = {
	params [["_unit", objNull, [objNull]]];
	if (isNull _unit) exitWith { 1.0 };

	private _threatEnemy = objNull;
	private _threatASL = [];
	private _nearestInCover = nil;

	private _nearest = _unit findNearestEnemy _unit;
	if (!isNull _nearest && { alive _nearest }) then {
		private _nAnchor = [_unit, _nearest] call bcombat_fnc_get_threat_anchor;
		if (_nAnchor select 0) then {
			_threatEnemy = _nearest;
			_threatASL = _nAnchor select 1;
		};
	};

	private _retained = _unit getVariable ["bcombat_suppression_threat", []];
	if (count _retained >= 2) then {
		_retained params [["_rEnemy", objNull], ["_rTime", -999]];
		if (!isNull _rEnemy && { alive _rEnemy } && { (time - _rTime) <= 15 }) then {
			if (isNull _threatEnemy) then {
				private _rAnchor = [_unit, _rEnemy] call bcombat_fnc_get_threat_anchor;
				if (_rAnchor select 0) then {
					_threatEnemy = _rEnemy;
					_threatASL = _rAnchor select 1;
				};
			} else {
				if (_rEnemy != _threatEnemy) then {
					private _rAnchor = [_unit, _rEnemy] call bcombat_fnc_get_threat_anchor;
					if (_rAnchor select 0) then {
						private _rCov = [_unit, _rAnchor select 1, _rEnemy] call bcombat_fnc_recovery_cover_protects;
						if (!_rCov) then {
							_threatEnemy = _rEnemy;
							_threatASL = _rAnchor select 1;
							_nearestInCover = false;
						};
					};
				};
			};
		};
	};

	if (_threatASL isEqualTo []) then {
		private _meta = _unit getVariable ["bcombat_cover_meta", []];
		if (
			count _meta >= 6
			&& { time - (_meta select 5) <= 20 }
			&& { (getPosASL _unit) distance2D (_meta select 0) <= 2.5 }
			&& { (_meta select 4) isNotEqualTo [] }
		) then {
			_threatASL = _meta select 4;
		};
	};

	if (_threatASL isEqualTo []) exitWith { 1.0 };

	private _inHardCover = if (!isNil "_nearestInCover") then {
		_nearestInCover
	} else {
		[_unit, _threatASL, _threatEnemy] call bcombat_fnc_recovery_cover_protects
	};
	if (_inHardCover) exitWith { 1.35 };
	if (!isNull _threatEnemy && { !([_unit, _threatEnemy] call bcombat_fnc_is_visible) }) exitWith { 1.0 };
	0.75
};

// Active suppression decay step (called ONLY while _level > 0).
bcombat_fnc_suppression_recover = {
	params [["_unit", objNull, [objNull]]];

	private _level = _unit getVariable ["bcombat_suppression_level", 0];
	if (_level <= 0) exitWith { 0 };
	if (bcombat_penalty_recovery <= 0) exitWith { _level };

	// Pre-T9 pacing (proportional term floored at 1 point/s, so 100 -> 0 in ~100s at defaults), scaled only by
	// cover context. The floor tapers to 0 with the rate so bcombat_penalty_recovery == 0 freezes the level.
	private _coverMult = [_unit] call bcombat_fnc_suppression_recovery_factor;
	private _skill = _unit getVariable ["bcombat_skill", skill _unit];
	private _proportional = bcombat_penalty_recovery * ((100 - _level) / 100) * _skill * (1 - (damage _unit / 2));
	private _raw = (_proportional max (bcombat_penalty_recovery min 1)) * _coverMult;
	private _acc = (_unit getVariable ["bcombat_suppression_recover_rem", 0]) + _raw;
	private _drop = floor _acc;
	private _newLevel = (_level - _drop) max 0;
	_unit setVariable ["bcombat_suppression_level", _newLevel];
	_unit setVariable ["bcombat_suppression_recover_rem", [0, _acc - _drop] select (_newLevel > 0)];

	if (bcombat_debug_enable && { 1 in bcombat_debug_levels }) then {
		private _msg = format ["[%1] suppression recovery - recovered %2 (raw=%5 cover=%6), was %3, now=%4", _unit, _drop, _level, _newLevel, _raw, _coverMult];
		[_msg, 1] call bcombat_fnc_debug;
	};

	_newLevel
};

// Applies composed aimingAccuracy and spotDistance for the given suppression level (0..100).
// Shared by bcombat_fnc_suppression (1s tick), maintenance.sqf (3s tick), locality setup, and suppression_end.
bcombat_fnc_suppression_apply_skills = {
	params [["_unit", objNull, [objNull]], ["_level", 0, [0]]];

	if (isNull _unit || { !local _unit } || { !alive _unit } || { isPlayer _unit }) exitWith {};

	private _baseAc = _unit getVariable "bcombat_skill_ac";
	private _baseSd = _unit getVariable "bcombat_skill_sd";
	if (isNil "_baseAc" || { isNil "_baseSd" }) exitWith {};

	// A skill the mission, Eden or Zeus changed since bCombat's last write becomes the new baseline (roadmap D3).
	(_unit getVariable ["bcombat_skill_applied", []]) params ["_lastAc", "_lastSd"];
	if (!isNil "_lastSd") then {
		private _curAc = _unit skill "aimingAccuracy";
		private _curSd = _unit skill "spotDistance";
		private _acChanged = abs (_curAc - _lastAc) > 0.001;
		private _sdChanged = abs (_curSd - _lastSd) > 0.001;
		if (_acChanged || _sdChanged) then {
			if (_acChanged) then { _baseAc = _curAc; _unit setVariable ["bcombat_skill_ac", _baseAc]; };
			if (_sdChanged) then { _baseSd = _curSd; _unit setVariable ["bcombat_skill_sd", _baseSd]; };
			// Republish so a new owner restores the mission's values, not the old ones.
			private _orig = +(_unit getVariable ["bcombat_skill_orig", []]);
			if (count _orig == count bcombat_skill_subskills) then {
				_orig set [bcombat_skill_subskills find "aimingAccuracy", _baseAc];
				_orig set [bcombat_skill_subskills find "spotDistance", _baseSd];
				_unit setVariable ["bcombat_skill_orig", _orig, true];
			};
		};
	};

	_level = (_level max 0) min 100;
	private _k = ((100 - _level) / 100) ^ 1.33;
	private _nativeSup = ((getSuppression _unit) max 0) min 1;
	private _kAc = 1 - ((1 - _k) * (1 - (0.5 * _nativeSup)));
	// spotDistance is not scaled for night or fog: the engine already models both (roadmap D3).
	_unit setSkill ["aimingAccuracy", (_baseAc * _kAc) max (0.1 min _baseAc)];
	_unit setSkill ["spotDistance", (_baseSd * _k) max (0.1 min _baseSd)];
	_unit setVariable ["bcombat_skill_applied", [_unit skill "aimingAccuracy", _unit skill "spotDistance"]];
};

bcombat_fnc_suppression_reset = {
	params ["_unit"];

	_unit setVariable ["bcombat_suppression_active", nil];
	_unit setVariable ["bcombat_suppression_level", 0];
	_unit setVariable ["bcombat_suppression_timeout_min", nil];
	_unit setVariable ["bcombat_suppression_timeout_mid", nil];
	_unit setVariable ["bcombat_suppression_timeout_max", nil];
	_unit setVariable ["bcombat_suppression_stance_anim", nil];
	_unit setVariable ["bcombat_suppression_stance_wait", nil];
	_unit setVariable ["bcombat_suppression_stance_priority", nil];
	_unit setVariable ["bcombat_suppression_next_recover", nil];
	_unit setVariable ["bcombat_suppression_next_stance", nil];
	_unit setVariable ["bcombat_suppression_recover_rem", nil];
	_unit setVariable ["bcombat_suppression_threat", nil];
	_unit setVariable ["bcombat_bullet_last_window", nil];
	_unit setVariable ["bcombat_evasive_cover", nil];
	_unit setVariable ["bcombat_fire_bearing", nil];
	_unit setVariable ["bcombat_fire_bearing_draws", nil];
};

// Exit-safe cleanup invoked when suppression ends or unit becomes ineligible.
// Intentionally NOT gated on bcombat_fnc_is_ai_unit so exits caused by bcombat_enable = false,
// vehicle mount, captive, fleeing, or Zeus takeover still restore baseline skills and weak stance.
bcombat_fnc_suppression_end = {
	params [["_unit", objNull, [objNull]]];

	if (isNull _unit) exitWith {};

	if (bcombat_debug_enable && { 1 in bcombat_debug_levels }) then {
		private _msg = format ["[%1] suppression end", _unit];
		[_msg, 1] call bcombat_fnc_debug;
	};

	[_unit] call bcombat_fnc_suppression_reset;

	if (local _unit && { alive _unit } && { !isPlayer _unit }) then {
		[_unit, 0] call bcombat_fnc_suppression_apply_skills;
		if (!([_unit] call bcombat_fnc_cover_moving) && { !([_unit] call bcombat_fnc_hop_active) } && { (_unit getVariable ["bcombat_peek_stance", ""]) == "" }) then {
			_unit setUnitPosWeak "AUTO";
			_unit setVariable ["bcombat_stance", nil];
		};
	};
};

bcombat_fnc_suppression = {
	params [["_unit", objNull, [objNull]], ["_level", 0, [0]]];

	if ([_unit] call bcombat_fnc_is_ai_unit) then {
		[_unit, _level] call bcombat_fnc_suppression_apply_skills;

		if (bcombat_debug_enable && { 9 in bcombat_debug_levels }) then {
			private _msg = format [
				"bcombat_fnc_suppression() - Unit=%1, suppression=%2, aimingAccuracy=[%3/%4], fleeing=%5",
				_unit,
				_level,
				_unit skill "aimingAccuracy",
				_unit getVariable "bcombat_skill_ac",
				fleeing _unit
			];
			[_msg, 9] call bcombat_fnc_debug;
		};
	};
};

bcombat_fnc_suppression_pfh_tick = {
	if (bcombat_suppression_units isEqualTo []) exitWith {
		if (bcombat_suppression_pfh != -1) then {
			[bcombat_suppression_pfh] call CBA_fnc_removePerFrameHandler;
			bcombat_suppression_pfh = -1;
		};
	};

	private _now = time;
	private _remaining = [];

	{
		private _unit = _x;
		if (isNull _unit || { !(_unit getVariable ["bcombat_suppression_active", false]) }) then {
			continue;
		};

		if !([_unit] call bcombat_fnc_suppression_can_run) then {
			[_unit] call bcombat_fnc_suppression_end;
			continue;
		};

		private _level = _unit getVariable ["bcombat_suppression_level", 0];
		private _timeoutMax = _unit getVariable ["bcombat_suppression_timeout_max", 0];

		if (_level <= 0 && { _now > _timeoutMax }) then {
			[_unit] call bcombat_fnc_suppression_end;
			continue;
		};

		if (_level > 0) then {
			private _nextRecover = _unit getVariable ["bcombat_suppression_next_recover", 0];
			if (_now >= _nextRecover) then {
				_level = [_unit] call bcombat_fnc_suppression_recover;
				[_unit, 0] call bcombat_fnc_suppression_step;
				_unit setVariable ["bcombat_suppression_next_recover", _now + 1];
				private _stanceWait = _unit getVariable ["bcombat_suppression_stance_wait", 0];
				_unit setVariable ["bcombat_suppression_next_stance", _stanceWait max (_now + 3)];

				if (_level <= 0 && { _now > _timeoutMax }) then {
					[_unit] call bcombat_fnc_suppression_end;
					continue;
				};
			};
		} else {
			private _nextStance = _unit getVariable ["bcombat_suppression_next_stance", 0];
			if (_now >= _nextStance) then {
				private _timeoutMin = _unit getVariable ["bcombat_suppression_timeout_min", 0];
				private _timeoutMid = _unit getVariable ["bcombat_suppression_timeout_mid", 0];
				private _stanceWait = _unit getVariable ["bcombat_suppression_stance_wait", 0];
				private _newWait = [_unit, _timeoutMin, _timeoutMid, _timeoutMax, _stanceWait] call bcombat_fnc_suppression_refresh_stance;
				_unit setVariable ["bcombat_suppression_stance_wait", _newWait];
				_unit setVariable ["bcombat_suppression_next_stance", _newWait max (_now + 3)];
			};
		};

		_remaining pushBack _unit;
	} forEach bcombat_suppression_units;

	bcombat_suppression_units = _remaining;

	if (_remaining isEqualTo [] && { bcombat_suppression_pfh != -1 }) then {
		[bcombat_suppression_pfh] call CBA_fnc_removePerFrameHandler;
		bcombat_suppression_pfh = -1;
	};
};

bcombat_fnc_suppression_ensure_pfh = {
	if (bcombat_suppression_pfh == -1 && { bcombat_suppression_units isNotEqualTo [] }) then {
		bcombat_suppression_pfh = [bcombat_fnc_suppression_pfh_tick, 0.1] call CBA_fnc_addPerFrameHandler;
	};
};

bcombat_fnc_lof_ensure_pfh = {
	if (bcombat_lof_pfh == -1 && { bcombat_lof_units isNotEqualTo [] }) then {
		bcombat_lof_pfh = [bcombat_fnc_lof_pfh_tick, 0.2] call CBA_fnc_addPerFrameHandler;
	};
};

// True while _unit may keep laying its bCombat-owned suppressive burst on _enemy.
// Shared by the always-on burst monitor and the opt-in T7 LOF watcher.
bcombat_fnc_suppress_burst_owned = {
	params [["_unit", objNull, [objNull]], ["_enemy", objNull, [objNull]]];

	if (
		!bcombat_allow_suppressive_fire
		|| { isNull _enemy }
		|| { !alive _enemy }
		|| { !([_unit] call bcombat_fnc_is_ai_unit) }
		|| { !canFire _unit }
		|| { !([_unit] call bcombat_fnc_may_open_fire) }
		|| { [_unit] call bcombat_fnc_is_command_busy }
	) exitWith { false };

	private _asg = assignedTarget _unit;
	if (!isNull _asg && { _asg != _enemy }) exitWith { false };

	!([_unit, _enemy] call bcombat_fnc_lof_is_protected)
		&& { isNull (objectParent _enemy) || { !([_unit, objectParent _enemy] call bcombat_fnc_lof_is_protected) } }
};

// Retires _unit's owned burst for good: stops suppressFor, drops the burst record, prevents a T7 re-arm,
// and releases the task_fire hold that waits on the burst.
bcombat_fnc_suppress_burst_end = {
	params [["_unit", objNull, [objNull]], ["_reason", "", [""]]];

	if (isNull _unit) exitWith {};
	[_unit] call bcombat_fnc_lof_retire_suppress;

	private _watch = _unit getVariable "bcombat_lof_watch";
	if (!isNil "_watch" && { _watch isEqualType [] } && { count _watch >= 5 } && { _watch select 1 }) then {
		_watch set [1, false];
		_watch set [2, -1];
	};

	private _fState = _unit getVariable "bcombat_fire_state";
	if (!isNil "_fState") then { _fState set ["suppressActiveUntil", 0]; };

	[{ format ["T9 suppress burst-end unit=%1 reason=%2 asg=%3", _unit, _reason, assignedTarget _unit] }, 40] call bcombat_fnc_debug;
};

// Owner-local 0.1s monitor for owned suppressive bursts. Runs whether or not T7 LOF safety is enabled, so
// a reassigned target or withdrawn firing permission ends the burst promptly instead of at its deadline.
bcombat_fnc_suppress_burst_tick = {
	private _now = time;
	private _remaining = [];

	{
		private _unit = _x;
		if (isNull _unit) then { continue };
		private _burst = _unit getVariable "bcombat_suppress_burst";
		if (isNil "_burst") then { continue };
		if (!local _unit) then {
			_unit setVariable ["bcombat_suppress_burst", nil];
			continue;
		};

		_burst params ["_enemy", "_endTime"];
		if (_now >= _endTime) then {
			_unit setVariable ["bcombat_suppress_burst", nil];
			continue;
		};

		if !([_unit, _enemy] call bcombat_fnc_suppress_burst_owned) then {
			[_unit, "ownership"] call bcombat_fnc_suppress_burst_end;
			continue;
		};

		_remaining pushBack _unit;
	} forEach bcombat_suppress_burst_units;

	bcombat_suppress_burst_units = _remaining;
	if (_remaining isEqualTo [] && { bcombat_suppress_burst_pfh != -1 }) then {
		[bcombat_suppress_burst_pfh] call CBA_fnc_removePerFrameHandler;
		bcombat_suppress_burst_pfh = -1;
	};
};

bcombat_fnc_suppress_burst_ensure_pfh = {
	if (bcombat_suppress_burst_pfh == -1 && { bcombat_suppress_burst_units isNotEqualTo [] }) then {
		bcombat_suppress_burst_pfh = [bcombat_fnc_suppress_burst_tick, 0.1] call CBA_fnc_addPerFrameHandler;
	};
};

// Registers or updates the unit-owned LOF engagement monitor without resetting active inhibit state.
// Watch tuple: [_enemy, _isSuppress, _endTime, _directFired, _clearSince]
bcombat_fnc_lof_watch_set = {
	params [
		["_unit", objNull, [objNull]],
		["_enemy", objNull, [objNull]],
		["_isSuppress", false, [false]],
		["_endTime", -1, [0]],
		["_directFired", false, [false]],
		["_resetClear", false, [false]]
	];

	if (isNull _unit || { !local _unit } || { !alive _unit }) exitWith {};

	private _prev = _unit getVariable "bcombat_lof_watch";
	private _hasPrev = !isNil "_prev" && { _prev isEqualType [] } && { count _prev >= 5 };
	private _keepDirect = _directFired || { _hasPrev && { _prev select 3 } };
	private _clearSince = if (!_resetClear && { _hasPrev } && { _unit getVariable ["bcombat_lof_blocked", false] }) then {
		_prev select 4
	} else {
		-1
	};

	_unit setVariable ["bcombat_lof_watch", [_enemy, _isSuppress, _endTime, _keepDirect, _clearSince, -1]];
	bcombat_lof_units pushBackUnique _unit;
	call bcombat_fnc_lof_ensure_pfh;
};

// Stops active LOF engagement monitoring. When _forceRelease is false (normal task exit),
// retains a bounded post-task watcher only while an outstanding bCombat direct-fire order is still LOF-inhibited.
bcombat_fnc_lof_watch_stop = {
	params [["_unit", objNull, [objNull]], ["_forceRelease", false, [false]]];

	if (isNull _unit) exitWith {};
	[_unit] call bcombat_fnc_lof_retire_suppress;

	private _watch = _unit getVariable "bcombat_lof_watch";
	private _hasDirectOrder = !isNil "_watch" && { _watch isEqualType [] } && { count _watch >= 5 } && { _watch select 3 };

	if (
		!_forceRelease
		&& { _hasDirectOrder }
		&& { _unit getVariable ["bcombat_lof_blocked", false] }
		&& { local _unit }
		&& { alive _unit }
		&& { bcombat_enable }
		&& { bcombat_allow_lof_safety }
		&& { [_unit] call bcombat_fnc_is_ai_unit }
	) exitWith {
		_watch set [1, false];
		_watch set [2, -1];
		if ((_watch param [5, -1]) < 0) then {
			_watch set [5, time + 6.0];
		};
		bcombat_lof_units pushBackUnique _unit;
		call bcombat_fnc_lof_ensure_pfh;
	};

	_unit setVariable ["bcombat_lof_watch", nil];
	[_unit] call bcombat_fnc_lof_inhibit_clear;
};

// Auto-stopping 0.2s owner-local PFH monitoring active direct/suppressive fire orders and blocked holds.
bcombat_fnc_lof_pfh_tick = {
	if (bcombat_lof_units isEqualTo []) exitWith {
		if (bcombat_lof_pfh != -1) then {
			[bcombat_lof_pfh] call CBA_fnc_removePerFrameHandler;
			bcombat_lof_pfh = -1;
		};
	};

	private _now = time;
	private _remaining = [];

	{
		private _unit = _x;
		if (isNull _unit) then { continue };
		private _watch = _unit getVariable "bcombat_lof_watch";
		if (isNil "_watch" || { !(_watch isEqualType []) } || { count _watch < 5 }) then {
			if (local _unit && { _unit getVariable ["bcombat_lof_blocked", false] }) then {
				[_unit] call bcombat_fnc_lof_inhibit_clear;
			};
			continue;
		};

		if (!local _unit) then {
			_unit setVariable ["bcombat_lof_watch", nil];
			continue;
		};

		if (
			!alive _unit
			|| { isPlayer _unit }
			|| { !bcombat_enable }
			|| { !bcombat_allow_lof_safety }
			|| { !([_unit] call bcombat_fnc_is_ai_unit) }
		) then {
			if (!bcombat_allow_lof_safety && { alive _unit } && { [_unit] call bcombat_fnc_is_ai_unit }) then {
				_unit setVariable ["bcombat_lof_watch", nil];
				[_unit] call bcombat_fnc_lof_inhibit_clear;
			} else {
				[_unit, true] call bcombat_fnc_lof_watch_stop;
			};
			continue;
		};

		_watch params ["_enemy", "_isSuppress", "_endTime", "_directFired", "_clearSince"];
		private _fState = _unit getVariable "bcombat_fire_state";
		private _inFireTask = !isNil "_fState" && { ([_unit] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_fire" };
		if (_inFireTask && { _fState getOrDefault ["sidestepActive", false] }) then {
			_remaining pushBack _unit;
			continue;
		};

		private _wasBlocked = _unit getVariable ["bcombat_lof_blocked", false];
		private _mayFire = [_unit] call bcombat_fnc_may_open_fire;

		// 1. Active suppressFor lifecycle & T8 memory-expiry retirement
		private _supASL = [];
		if (_isSuppress && { _endTime > 0 }) then {
			private _supValid = false;
			if (_now < _endTime && { [_unit, _enemy] call bcombat_fnc_suppress_burst_owned }) then {
				([_unit, _enemy, true] call bcombat_fnc_lof_resolve_endpoint) params ["_v", "_asl"];
				_supValid = _v;
				_supASL = _asl;
			};
			if (!_supValid) then {
				[_unit] call bcombat_fnc_lof_retire_suppress;
				_isSuppress = false;
				_endTime = -1;
				_watch set [1, false];
				_watch set [2, -1];
				if (_inFireTask) then { _fState set ["suppressActiveUntil", 0]; };
				if (!_directFired && { _wasBlocked }) then {
					[_unit] call bcombat_fnc_lof_inhibit_clear;
					_wasBlocked = false;
					_watch set [4, -1];
				};
				if (!_wasBlocked && { !_inFireTask }) then {
					_unit setVariable ["bcombat_lof_watch", nil];
					continue;
				};
			};
		};

		if (!_inFireTask && { !_isSuppress || { _endTime <= 0 } } && { !_wasBlocked || { !_directFired } }) then {
			_unit setVariable ["bcombat_lof_watch", nil];
			if (_wasBlocked) then {
				[_unit] call bcombat_fnc_lof_inhibit_clear;
			};
			continue;
		};

		// Bounded post-task hold: release if timeout expires, watched target becomes protected, or unit moves on to a new order/target.
		if (!_inFireTask && { !_isSuppress || { _endTime <= 0 } } && { _wasBlocked } && { _directFired } && { _mayFire }) then {
			private _postUntil = _watch param [5, -1];
			private _postRelease = (_postUntil > 0 && { _now >= _postUntil })
				|| {
					!isNull _enemy && { alive _enemy } && {
						([_unit, _enemy] call bcombat_fnc_lof_is_protected)
							|| { !isNull (objectParent _enemy) && { [_unit, objectParent _enemy] call bcombat_fnc_lof_is_protected } }
					}
				}
				|| {
					private _cmd = currentCommand _unit;
					private _atk = getAttackTarget _unit;
					private _asg = assignedTarget _unit;
					(_cmd in ["MOVE", "ATTACK", "ATTACKFIRE", "ATTACK AND FIRE"] && { _atk != _enemy } && { _asg != _enemy })
						|| { !isNull _asg && { _asg != _enemy } && { alive _asg } }
				};
			if (_postRelease) then {
				if (!isNull _enemy && { alive _enemy }) then {
					[_unit, _enemy] call bcombat_fnc_lof_cancel_fire_order;
				};
				_unit setVariable ["bcombat_lof_watch", nil];
				[_unit] call bcombat_fnc_lof_inhibit_clear;
				[{ format ["T7 lof post-task-release unit=%1 enemy=%2 cmd=%3 atk=%4 asg=%5", _unit, _enemy, currentCommand _unit, getAttackTarget _unit, assignedTarget _unit] }, 8] call bcombat_fnc_debug;
				continue;
			};
		};

		// 2. Ray evaluation (direct, hidden-direct, suppression, post-task hold, resolved alternate getAttackTarget for suppress)
		private _clear = true;
		private _blockers = [];
		private _reason = "";
		private _checkedTarget = _enemy;
		private _wantBlockers = _inFireTask
			&& { !_isSuppress }
			&& { bcombat_allow_lof_sidestep }
			&& { !(_fState getOrDefault ["sidestepAttempted", false]) };

		if (_isSuppress && { _endTime > 0 }) then {
			([_unit, _supASL, true, _enemy] call bcombat_fnc_lof_eval) params ["_c", "_b", "_r"];
			_clear = _c;
			_blockers = _b;
			_reason = _r;
			if (_clear && { !([_unit, _enemy, true] call bcombat_fnc_lof_is_attack_target_clear) }) then {
				_clear = false;
				_reason = "alternate_attack_target";
				_checkedTarget = getAttackTarget _unit;
			};
		} else {
			if (!isNull _enemy && { alive _enemy }) then {
				private _vis = if (_inFireTask) then { _fState getOrDefault ["visible", false] } else { [_unit, _enemy] call bcombat_fnc_is_visible };
				if (_vis) then {
					([_unit, _enemy, false, _enemy, _wantBlockers] call bcombat_fnc_lof_eval) params ["_c", "_b", "_r"];
					_clear = _c;
					_blockers = _b;
					_reason = _r;
				} else {
					private _targeted = (getAttackTarget _unit) == _enemy || { (assignedTarget _unit) == _enemy };
					if (_directFired || { _targeted }) then {
						([_unit, _enemy, true, false] call bcombat_fnc_lof_resolve_endpoint) params ["_mValid", "_mASL"];
						if (_mValid) then {
							([_unit, _mASL, false, _enemy] call bcombat_fnc_lof_eval) params ["_c", "_b", "_r"];
							_clear = _c;
							_blockers = _b;
							_reason = _r;
						};
					};
				};
			};
			if (_clear && { _wasBlocked } && { _directFired } && { !_mayFire } && { !isNull _enemy } && { alive _enemy }) then {
				_clear = false;
			};
		};

		// 3. Unified inhibit / 0.2s clear-hysteresis transition
		if (!_clear) then {
			[_unit] call bcombat_fnc_lof_inhibit_set;
			if (!_wasBlocked) then {
				[{ format ["T7 lof watch-blocked unit=%1 target=%2 suppress=%3 reason=%4 blockers=%5", _unit, _checkedTarget, _isSuppress, _reason, _blockers] }, 8] call bcombat_fnc_debug;
			};
			[_unit] call bcombat_fnc_peek_clear;
			_watch set [4, -1];
			if (_wantBlockers && { _inFireTask } && { _fState getOrDefault ["visible", false] }) then {
				[_unit, _fState, _blockers] call bcombat_fnc_task_fire_try_sidestep;
			};
		} else {
			if (_wasBlocked) then {
				if (_clearSince < 0) then {
					_watch set [4, _now];
				} else {
					if ((_now - _clearSince) >= 0.2) then {
						[_unit] call bcombat_fnc_lof_inhibit_clear;
						_watch set [4, -1];
						if (_isSuppress && { _endTime > _now }) then {
							private _rem = _endTime - _now;
							if (_rem > 0.1 && { _supASL isNotEqualTo [] }) then {
								_unit suppressFor _rem;
								_unit setVariable ["bcombat_lof_suppress_until", _endTime];
							};
						} else {
							if (_inFireTask && { _fState getOrDefault ["visible", false] }) then {
								[_unit, _fState] call bcombat_fnc_task_fire_engage;
							};
						};
						if (!_inFireTask && { !_isSuppress || { _endTime <= _now } }) then {
							_unit setVariable ["bcombat_lof_watch", nil];
							continue;
						};
					};
				};
			};
		};

		_remaining pushBack _unit;
	} forEach bcombat_lof_units;

	bcombat_lof_units = _remaining;
	if (_remaining isEqualTo [] && { bcombat_lof_pfh != -1 }) then {
		[bcombat_lof_pfh] call CBA_fnc_removePerFrameHandler;
		bcombat_lof_pfh = -1;
	};
};

bcombat_fnc_suppress = {
	params [["_unit", objNull, [objNull]], ["_enemy", objNull, [objNull]], ["_duration", -1, [0]]];

	if (!([_unit] call bcombat_fnc_is_ai_unit) || { isNull _enemy } || { !canFire _unit }
		|| { !([_unit] call bcombat_fnc_may_open_fire) } || { [_unit] call bcombat_fnc_is_command_busy }
		|| { [_unit, _enemy] call bcombat_fnc_is_target_ignored }
	) exitWith { false };

	if (_duration < 0) then {
		_duration = bcombat_suppressive_fire_duration select ([currentWeapon _unit] call bcombat_fnc_is_mgun);
	};
	if (_duration <= 0) exitWith { false };

	if (
		([_unit, _enemy] call bcombat_fnc_lof_is_protected)
		|| { !isNull (objectParent _enemy) && { [_unit, objectParent _enemy] call bcombat_fnc_lof_is_protected } }
	) exitWith { false };

	private _assigned = assignedTarget _unit;
	if (!isNull _assigned && { _assigned != _enemy }) exitWith { false };

	private _knowledge = [_unit, _enemy] call bcombat_fnc_get_target_knowledge;
	_knowledge params ["_known", "_age", "_error", "_posASL"];
	private _fresh = _known && { _age >= 0 && _age < bcombat_target_memory_seconds };
	[{ format ["T8 suppress unit=%1 enemy=%2 fresh=%3 age=%4 error=%5 posASL=%6", _unit, _enemy, _fresh, _age, _error, _posASL] }, 3] call bcombat_fnc_debug;
	if (!_fresh) exitWith { false };

	private _visible = [_unit, _enemy] call bcombat_fnc_is_visible;
	private _targetASL = if (_visible) then {
		aimPos _enemy
	} else {
		if (_posASL isEqualTo [] || { _posASL isEqualTo [0, 0, 0] }) then {
			[]
		} else {
			[_posASL select 0, _posASL select 1, (_posASL select 2) max ((getTerrainHeightASL _posASL) + 1.0)]
		}
	};

	if (_targetASL isEqualTo []) exitWith { false };

	if !([_unit, _targetASL, true, _enemy] call bcombat_fnc_is_lof_clear) exitWith {
		"bcombat_stats_lof_blocked" call bcombat_fnc_increment_player_stat;
		[{ format ["T7 lof suppress-blocked unit=%1 enemy=%2 visible=%3", _unit, _enemy, _visible] }, 8] call bcombat_fnc_debug;
		false
	};

	// suppressFor takes no target operand: if engine attack target differs and is resolved, verify its ray is clear.
	if !([_unit, _enemy, true] call bcombat_fnc_lof_is_attack_target_clear) exitWith {
		"bcombat_stats_lof_blocked" call bcombat_fnc_increment_player_stat;
		[{ format ["T7 lof suppress-attackTarget-blocked unit=%1 enemy=%2 attackTarget=%3", _unit, _enemy, getAttackTarget _unit] }, 8] call bcombat_fnc_debug;
		false
	};

	if (_visible) then {
		if (isNull _assigned && { [_unit] call bcombat_fnc_can_auto_target }) then {
			_unit doTarget _enemy;
		} else {
			if (isNull _assigned) then { _unit doWatch (ASLToAGL _targetASL); };
		};
	} else {
		_unit doWatch (ASLToAGL _targetASL);
	};

	private _endTime = time + _duration;
	_unit setVariable ["bcombat_lof_suppress_until", _endTime];
	_unit suppressFor _duration;

	_unit setVariable ["bcombat_suppress_burst", [_enemy, _endTime]];
	bcombat_suppress_burst_units pushBackUnique _unit;
	call bcombat_fnc_suppress_burst_ensure_pfh;

	if (
		bcombat_allow_lof_safety
		&& {
			_duration > 0.2
			|| { _unit getVariable ["bcombat_lof_blocked", false] }
			|| { ([_unit] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_fire" }
		}
	) then {
		[_unit, _enemy, true, _endTime, false, false] call bcombat_fnc_lof_watch_set;
	};

	[{ format ["bcombat_fnc_suppress() - unit=%1, enemy=%2, duration=%3", _unit, _enemy, _duration] }, 40] call bcombat_fnc_debug;
	true
};

// Clears any active T6 firing-peek posture override and immediately restores suppression or default stance.
bcombat_fnc_peek_clear = {
	params [["_unit", objNull, [objNull]]];
	if (isNull _unit) exitWith {};

	private _wasPeek = _unit getVariable ["bcombat_peek_stance", ""];
	if (_wasPeek == "") exitWith {};
	_unit setVariable ["bcombat_peek_stance", nil];

	if (!local _unit || { !alive _unit } || { isPlayer _unit }) exitWith {};
	if ([_unit] call bcombat_fnc_cover_moving || { [_unit] call bcombat_fnc_hop_active }) exitWith {};

	if ([_unit] call bcombat_fnc_suppression_is_active) then {
		private _tMin = _unit getVariable ["bcombat_suppression_timeout_min", 0];
		private _tMid = _unit getVariable ["bcombat_suppression_timeout_mid", 0];
		private _tMax = _unit getVariable ["bcombat_suppression_timeout_max", 0];
		private _st = [_unit, _tMin, _tMid, _tMax] call bcombat_fnc_stance_set;
		if (_st == "") then { _st = [_unit] call bcombat_fnc_stance_get; };
		if (_st != "") then {
			_unit setUnitPosWeak _st;
			_unit setVariable ["bcombat_stance", _st];
		};
	} else {
		if ((_unit getVariable ["bcombat_stance", ""]) == _wasPeek) then {
			_unit setUnitPosWeak "AUTO";
			_unit setVariable ["bcombat_stance", nil];
		};
	};

	[{ format ["T6 peek clear unit=%1 was=%2", _unit, _wasPeek] }, 7] call bcombat_fnc_debug;
};

bcombat_fnc_stance_set = {
	params [
		["_unit", objNull, [objNull]],
		["_timeout_min", 0, [0]],
		["_timeout_mid", 0, [0]],
		["_timeout_max", 0, [0]]
	];

	if (
		!([_unit] call bcombat_fnc_is_ai_unit)
		|| { ([_unit] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_throw" }
	) exitWith { "" };

	private _stance = [_unit] call bcombat_fnc_stance_get;
	private _speed = vectorMagnitude (velocity _unit);
	private _st = "";
	private _time = time;
	private _peek = _unit getVariable ["bcombat_peek_stance", ""];
	(_unit getVariable ["bcombat_evasive_cover", []]) params [
		["_choice", ""], "_coverShooter", ["_coverASL", []], ["_coverUntil", 0], ["_duck", ""], ["_protectedDest", []], ["_duckUntil", 0]
	];

	switch (true) do {
		// A direct hop holds its gait's stance: anything else would fight its animation.
		case ([_unit] call bcombat_fnc_hop_active): {
			_st = [_unit] call bcombat_fnc_hop_stance;
		};

		// move to cover stance override: keep the hop's gait stance across the gap between hop_end
		// and task_move_to_cover waking up, and keep the requested moveStance ("Middle" on short post-launch runs).
		case (
			[_unit] call bcombat_fnc_cover_moving
		): {
			_st = if ([_unit, "inHop", false] call bcombat_fnc_cover_field) then {
				[_unit, "hopStance", "Up"] call bcombat_fnc_cover_field
			} else {
				[_unit, "moveStance", "Up"] call bcombat_fnc_cover_field
			};
		};

		// T6 active-fire peek posture (held while firing under moderate suppression <= 65)
		case (
			_peek != ""
			&& { (_unit getVariable ["bcombat_suppression_level", 0]) <= 65 }
			&& { ([_unit] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_fire" }
		): {
			_st = _peek;
		};

		case (
			_choice == "continue" && { _time < _coverUntil }
			&& { ((expectedDestination _unit) param [0, []]) isEqualTo _protectedDest }
		): {};
		case (
			_choice == "stay" && { _duck != "" } && { _time < _duckUntil }
			&& { currentCommand _unit != "MOVE" } && { _speed < 1.5 }
			&& { (getPosASL _unit) distance _coverASL <= 1.25 }
			&& { _unit checkAIFeature "COVER" } && { bcombat_allow_cover }
			&& { !([_unit] call bcombat_fnc_is_command_busy) }
			&& { unitPos _unit == "AUTO" || { toUpper (unitPos _unit) == toUpper (_unit getVariable ["bcombat_stance", ""]) } }
		): {
			_st = _duck;
		};

		case (_time > _timeout_mid && { _speed >= 2.75 }): { // sprint
			_st = "Up";
		};

		case (_time > _timeout_mid && { _stance in ["Middle", "Down", "Up"] && { unitPos _unit != "Auto" } }): {
			_st = "Middle";
		};

		case (_time > _timeout_min && { _speed >= 0.8 }): {
			_st = "Middle";
		};

		case (_time < _timeout_min): {
			if ((getPosATL _unit) select 2 > 0.25) then {
				_st = "Middle";
			} else {
				private _enemy = _unit findNearestEnemy _unit;

				if (!(isNull _enemy) && { _unit distance _enemy < bcombat_stance_prone_min_distance }) then {
					_st = "Middle";
				} else {
					// T6 low-cover prone guard: stay crouched behind low cover/walls/crests where the prone muzzle is blocked.
					private _threatASL = [];
					if (!isNull _enemy) then {
						private _anchor = [_unit, _enemy] call bcombat_fnc_get_threat_anchor;
						if (_anchor select 0) then { _threatASL = _anchor select 1; };
					};
					if (_threatASL isEqualTo []) then {
						private _meta = _unit getVariable ["bcombat_cover_meta", []];
						if (
							count _meta >= 6
							&& { time - (_meta select 5) <= 20 }
							&& { (getPosASL _unit) distance2D (_meta select 0) <= 2.5 }
						) then {
							_threatASL = _meta select 4;
						};
					};

					private _proneClear = [_unit, _threatASL, (bcombat_stance_heights get "Down") select 0, _enemy, 2.5] call bcombat_fnc_muzzle_probe_clear;
					_st = ["Middle", "Down"] select _proneClear;
				};
			};
		};

		case (_time < _timeout_max): {
			_st = "Middle";
		};

		case (_time > _timeout_max): {
			_st = "Auto";
		};
	};

	if (bcombat_debug_enable && { 7 in bcombat_debug_levels }) then {
		private _msg = format [
			"bcombat_fnc_stance_set() - unit=%1, stance=%2 (is=%5), current h=%3, speed=%4",
			_unit,
			_st,
			((aimPos _unit) select 2) - ((getPosASL _unit) select 2),
			_speed,
			_stance
		];
		[_msg, 7] call bcombat_fnc_debug;
	};

	// Skip a redundant command. A different explicit posture still needs correcting while the body
	// has not left the wanted stance yet, for example prone units already rising to a crouch.
	if (_st == _stance && { toUpper (unitPos _unit) in [toUpper _st, "AUTO"] }) then {
		_st = "";
	};

	_st
};
