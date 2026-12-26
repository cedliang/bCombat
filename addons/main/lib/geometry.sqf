// ----------------------------------------
// bCombat Library: geometry.sqf
// ----------------------------------------
// Visibility raycasts, bearings, perception, and reveal helpers.

// VIEW attenuation is continuous, even inside a smoke cloud.
bcombat_visibility_threshold = 0.5;
bcombat_target_memory_seconds = 12;

// Group reports and scripted reveal can give a position without a personal sighting or incoming fire.
// Age -1 means the engine has no sighting or threat timestamp. Positions from targetKnowledge are ASL.
bcombat_fnc_get_target_knowledge = {
	params [["_unit", objNull, [objNull]], ["_enemy", objNull, [objNull]]];
	if (isNull _unit || { isNull _enemy }) exitWith { [false, -1, 1000, []] };
	[_unit targetKnowledge _enemy, time] call bcombat_fnc_knowledge_from_raw
};

// Compatibility for defensive readers. A newer danger clock can date a threat,
// but says nothing about when the reported position was observed.
bcombat_fnc_knowledge_from_raw = {
	params ["_knowledge", "_now"];
	_knowledge params ["_groupKnows", "_unitKnows", "_lastSeen", "_lastEndangered", "", "_error", "_posASL"];
	private _known = _groupKnows || { _unitKnows };
	private _lastContact = _lastSeen;
	if (_lastEndangered > 0 && { _lastEndangered > _lastContact }) then {
		_lastContact = _lastEndangered;
	};
	[
		_known,
		if (_lastContact < 0) then { -1 } else { (_now - _lastContact) max 0 },
		[1000, _error] select _known,
		_posASL
	]
};

bcombat_fnc_knprec = {
	params [["_unit", objNull, [objNull]], ["_enemy", objNull, [objNull]], ["_evidence", false]];
	if (isNull _unit || { isNull _enemy }) exitWith { 1000 };
	private _knowledge = _unit targetKnowledge _enemy;
	// On a visible opening pass share this pre-reveal read with the smoke decision.
	if (_evidence isEqualType []) then { _evidence append [_enemy, _knowledge, true]; };
	if !((_knowledge select 0) || { _knowledge select 1 }) exitWith { 1000 };
	_knowledge select 5
};

bcombat_fnc_visibility = {
	params [["_observer", objNull, [objNull]], ["_target", objNull, [objNull]]];
	if (isNull _observer || { isNull _target }) exitWith { 0 };
	private _view = [_observer, "VIEW", _target];
	private _score = _view checkVisibility [eyePos _observer, eyePos _target];
	if (_score <= bcombat_visibility_threshold && { _observer distanceSqr _target < 22500 }) then {
		_score = _score max (_view checkVisibility [aimPos _observer, aimPos _target]);
	};
	_score
};

bcombat_fnc_is_visible = {
	(_this call bcombat_fnc_visibility) > bcombat_visibility_threshold
};

bcombat_fnc_is_visible_head = {
	params [["_observer", objNull, [objNull]], ["_target", objNull, [objNull]]];
	!isNull _observer && { !isNull _target } && {
		([_observer, "VIEW", _target] checkVisibility [eyePos _observer, aimPos _target]) > bcombat_visibility_threshold
	}
};

// Resolves the soldier's perceived threat eye position (ASL) without ever reading ground-truth enemy coordinates.
// Returns [_hasAnchor, _threatEyeASL, _error].
bcombat_fnc_get_threat_anchor = {
	params [["_unit", objNull, [objNull]], ["_enemy", objNull, [objNull]], ["_evidence", []]];
	if (isNull _unit) exitWith { [false, [], 1000] };

	private _target = _enemy;
	if (isNull _target) then {
		_target = _unit findNearestEnemy _unit;
	};
	if (isNull _target) exitWith { [false, [], 1000] };

	private _knowledge = [_unit, _target] call bcombat_fnc_get_target_knowledge;
	_evidence append [_target, _knowledge select 1];
	[_unit, _knowledge] call bcombat_fnc_anchor_from_knowledge
};

bcombat_fnc_anchor_from_knowledge = {
	params ["_unit", "_knowledge", ["_anyAge", false]];
	_knowledge params ["_known", "_age", "_error", "_posASL"];
	if (!_known || { _posASL isEqualTo [] } || { _posASL isEqualTo [0, 0, 0] }) exitWith { [false, [], 1000] };
	if (_age > 60 && { !_anyAge }) exitWith { [false, [], _error] };

	private _unitASL = getPosASL _unit;
	private _dist2D = _unitASL distance2D _posASL;
	// Accept tight perceived precision (< 15m) or a credible distant bearing (< ~25 deg uncertainty).
	if (_error >= 15 && { _error >= 75 || { _dist2D < 25 } || { (_error / _dist2D) >= 0.45 } }) exitWith {
		[false, [], _error]
	};

	// targetKnowledge posASL is already at aim/torso height; clamp only against noisy underground Z.
	private _z = (_posASL select 2) max ((getTerrainHeightASL _posASL) + 1.5);
	[true, [_posASL select 0, _posASL select 1, _z], _error]
};

// A decision made without a new incoming event needs recent, precise, hostile knowledge.
bcombat_fnc_perceived_contact = {
	params ["_unit", "_enemy"];
	private _none = [false, objNull, [], -1, -1];
	if (isNull _unit || { isNull _enemy } || { !alive _enemy } || { !([_unit, _enemy] call bcombat_fnc_is_enemy) }
		|| { [_unit, _enemy] call bcombat_fnc_is_target_ignored }) exitWith { _none };
	private _evidence = [];
	([_unit, _enemy, _evidence] call bcombat_fnc_get_threat_anchor) params ["_valid", "_point", "_error"];
	private _age = _evidence param [1, -1];
	if (!_valid || { _age < 0 } || { _error < 0 }) exitWith { _none };
	[true, _enemy, _point, _age, _error]
};

bcombat_fnc_precise_fix = {
	params ["_age", "_error", "_range"];
	_age >= 0 && { _age < 10 } && { _error >= 0 } && { _error <= (2 max (0.2 * _range)) }
};

bcombat_fnc_fresh_contact = {
	params ["_unit", "_enemy", ["_maxRange", -1]];
	([_unit, _enemy] call bcombat_fnc_perceived_contact) params ["_valid", "", "_point", "_age", "_error"];
	if (!_valid) exitWith { false };
	private _range = _unit distance2D _point;
	(_maxRange < 0 || { _range <= _maxRange }) && { [_age, _error, _range] call bcombat_fnc_precise_fix }
};

// A raw estimate can keep drifting after sight loss with tiny reported
// error. Date this point by personal sight only, never by danger or receipt.
bcombat_fnc_sight_fix = {
	params ["_unit", "_raw", "_now"];
	if !(_raw isEqualTypeParams [false, false, 0, 0, sideUnknown, 0, [], false]) exitWith { [] };
	_raw params ["", "_personal", "_seen", "", "_side", "_error", "_point", "_ignored"];
	if (!_personal || { _ignored } || { _seen <= 0 } || { _seen > _now } || { _now - _seen > 1 }
		|| { _side == sideUnknown } || { side _unit getFriend _side >= 0.6 }
		|| { _error >= 1000 } || { !(_point isEqualTypeArray [0, 0, 0]) } || { _point isEqualTo [0, 0, 0] }
		|| { !([_now - _seen, _error, _unit distance2D _point] call bcombat_fnc_precise_fix) }) exitWith { [] };
	[_seen, +_point, _error]
};

// A firing angle needs a place to look, not permission to pursue it.
// Keep the original personal point through a STOP or temporary movement
// lock. Neither a later report nor a geometry query can change its date.
bcombat_fnc_position_observe = {
	if (canSuspend) exitWith { [bcombat_fnc_position_observe,_this] call CBA_fnc_directCall };
	params ["_unit", "_target", "_raw", ["_view", -1]];
	if (!bcombat_allow_initiative || { !bcombat_allow_cover } || { isNull _target }
		|| { !local _unit || { !local group _unit } } || { !([_unit] call bcombat_fnc_is_ai_unit) }) exitWith {};
	// A soldier whom a player leads repositions on the player's word alone and needs no angle, but he remembers what he saw.
	private _led = [_unit] call bcombat_fnc_is_player_led;
	if (_led && { !bcombat_dev_body }) exitWith {};
	private _fix = [_unit,_raw,time] call bcombat_fnc_sight_fix;
	if (_fix isEqualTo [] || { _fix select 2 > 2 }) exitWith {};
	private _old = _unit getVariable ["bcombat_position_sight",[]];
	if ((_old param [2,-1]) >= (_fix select 0)) exitWith {};
	if (_view < 0) then { _view = [_unit,"VIEW",_target] checkVisibility [eyePos _unit, _fix select 1]; };
	if (_view > bcombat_visibility_threshold) then {
		if (!_led) then { _unit setVariable ["bcombat_position_sight", [_target,group _unit] + _fix]; };
		[_unit, _target, _fix select 1, _fix select 0, _raw select 4] call bcombat_fnc_memory_note;
	};
};

// Use the sampled place in preference to a drifting estimate for the
// same focus. The engine timestamp can keep advancing behind a
// closed wall. Only a corroborated observation replaces our sample.
bcombat_fnc_position_evidence = {
	params ["_unit","_target","_raw","_point"];
	private _age = [_unit,_raw] call bcombat_fnc_opening_age;
	private _old = _unit getVariable ["bcombat_position_sight",[]];
	if (_old isNotEqualTo [] && { _old select 0 == _target && { _old select 1 == group _unit } }
		&& { time - (_old select 2) < bcombat_initiative_memory_seconds }
		&& { !(_raw select 7) }) exitWith {
		private _p = +(_old select 3);
		_p set [2, (_p select 2) max (getTerrainHeightASL _p + 1.5)];
		[time - (_old select 2), _p, _old select 2, "sample"]
	};
	[_age, _point, _raw select 2, ["report","personal"] select (_age >= 0)]
};

// One local slot [actor, group, original sight time, ASL, error, spent].
// A reset carries no location. Prevent an immediate round trip through a
// control change from rearming a sight that is still inside the 1 s gate.
bcombat_fnc_reset_sight = {
	params ["_unit"];
	_unit setVariable ["bcombat_last_sight", [objNull, grpNull, time, [], -1, true]];
};

// Called only by maintenance and a committed engagement. The latter already
// measured VIEW. Don't warm the slot from a getter, overlay or candidate.
bcombat_fnc_observe_focus = {
	if (canSuspend) exitWith { [bcombat_fnc_observe_focus, _this] call CBA_fnc_directCall };
	params ["_unit", ["_engaged", objNull], ["_view", -1]];
	if (!local _unit) exitWith {};
	private _old = _unit getVariable ["bcombat_last_sight", []];
	private _target = assignedTarget _unit;
	if (_old isEqualTo [] && { isNull _target && { isNull _engaged } }) exitWith {};
	if (isNull _target) then {
		private _state = _unit getVariable "bcombat_fire_state";
		if (!isNil "_state") then { _target = _state getOrDefault ["enemy", objNull]; };
	};
	private _stamp = _old param [2, -1];
	private _held = (_old param [3, []]) isNotEqualTo [];
	if (!_held && { _old isNotEqualTo [] && { time - _stamp > 1 } }) then {
		_unit setVariable ["bcombat_last_sight", nil];
	};
	if (!bcombat_allow_pursuit || { isNull _target } || { !alive _target } || { captive _target }
		|| { !local group _unit } || { !([_unit] call bcombat_fnc_is_ai_unit) }
		|| { [_unit] call bcombat_fnc_is_player_led } || { !([_unit] call bcombat_fnc_search_order_free) }
		|| { !([_unit, _target] call bcombat_fnc_is_enemy) }
		|| { _held && { (_old select 0) != _target || { (_old select 1) != group _unit } } }) exitWith {
		if (_held) then { [_unit] call bcombat_fnc_reset_sight; };
	};
	// A poll of the old engagement can observe a changed assignment. Retire
	// the old sight above, but never use that poll's VIEW for the new actor.
	if (!isNull _engaged && { _engaged != _target }) exitWith {};
	private _raw = _unit targetKnowledge _target;
	if (_raw param [7, true] || { !((_raw select 0) || { _raw select 1 }) }) exitWith {
		if (_held) then { [_unit] call bcombat_fnc_reset_sight; };
	};
	if (_held && { time - _stamp >= bcombat_target_memory_seconds }) then {
		_unit setVariable ["bcombat_last_sight", nil];
	};
	if (_raw select 2 <= _stamp) exitWith {};
	private _fix = [_unit, _raw, time] call bcombat_fnc_sight_fix;
	if (_fix isEqualTo []) exitWith {};
	if (_view < 0) then { _view = [_unit, _target] call bcombat_fnc_visibility; };
	if (_view > bcombat_visibility_threshold) then {
		_unit setVariable ["bcombat_last_sight", [_target, group _unit] + _fix + [false]];
		[_unit, _target, _fix select 1, _fix select 0, _raw select 4] call bcombat_fnc_memory_note;
	};
};

// Where incoming fire came from, for a shooter the soldier cannot place. A soldier gets it from the
// crack and the thump: the direction from the crack, a rough range from the delay to the thump. Both are perceived
// cues, with the soldier's own error; neither is the shooter's position.
bcombat_fire_bearing_lifetime = 10;
// The perceived range, in metres, is the true one times a factor drawn once per shooter between 1 - this and 1,
// clamped to bcombat_fire_bearing_range. Cover tests aim at a point that far out along the bearing. The point falls
// short of the shooter rather than past it (bar the 2 m floor), because close_cover_probe counts terrain anywhere on
// the ray, and a house's far wall when the soldier is inside it: past the shooter, those would count as cover.
bcombat_fire_bearing_range_noise = 0.3;
bcombat_fire_bearing_range = [2, 300];
// How many shooters' draws a soldier remembers, least recently heard first out, so fire that alternates between
// shooters keeps each one's error.
bcombat_fire_bearing_draws_max = 8;

// Records the bearing of a round passing _unit, from the Suppressed EH via bullet_incoming. Runs per bullet: no
// raycasts, no config lookups. The reversed velocity is the line of fire: on 2.22 it matched the true line within
// 0.14 deg on the server and on an HC (a ricochet's points back to where it deflected). The soldier's errors are an
// angular offset and a range factor drawn once per shooter (decide once). The angular spread grows as skill falls
// and as the distance grows: a distant shot is harder to place.
// bcombat_fire_bearing: [time, passASL, backDir, shooter, offset (-1..1), spread (deg), perceived range (m)].
// bcombat_fire_bearing_draws: [[shooter, offset, range factor], ...], most recently heard last.
bcombat_fnc_fire_bearing_record = {
	params ["_unit", "_shooter", "_projectile", "_dist"];

	if (isNull _projectile) exitWith {};
	private _vel = velocity _projectile;
	private _speed = vectorMagnitude _vel;
	if (_speed < 50) exitWith {};

	private _draws = _unit getVariable ["bcombat_fire_bearing_draws", []];
	private _i = _draws findIf { (_x select 0) isEqualTo _shooter };
	private _draw = [];
	if (_i >= 0) then {
		_draw = _draws deleteAt _i;
		_draws pushBack _draw;
	} else {
		_draw = [_shooter, -1 + random 2, 1 - random bcombat_fire_bearing_range_noise];
		_draws pushBack _draw;
		if (count _draws > bcombat_fire_bearing_draws_max) then { _draws deleteAt 0; };
		_unit setVariable ["bcombat_fire_bearing_draws", _draws];
	};
	_draw params ["", "_offset", "_rangeFactor"];
	private _skill = (_unit getVariable ["bcombat_skill", skill _unit]) min 1 max 0;
	private _spread = (2 + 10 * (1 - _skill)) * (0.5 + (_dist min 300) / 300);
	// The range runs from where the round passed, where the point is projected from, to the shooter's body. Both in
	// ASL: `distance` would read the array as AGL against an object.
	private _passASL = getPosASL _projectile;
	bcombat_fire_bearing_range params ["_rangeMin", "_rangeMax"];
	private _range = ((_passASL vectorDistance (aimPos _shooter)) * _rangeFactor) max _rangeMin min _rangeMax;
	_unit setVariable ["bcombat_fire_bearing", [time, _passASL, _vel vectorMultiply (-1 / _speed), _shooter, _offset, _spread, _range]];
};

// The soldier's fire bearing as a threat anchor, in get_threat_anchor's shape [_has, _pointASL, _error]: the point
// at the perceived range along the perceived bearing, and the error across the bearing there, in metres. Only while
// the bearing is fresh, and only for _enemy's fire (any fire when _enemy is null).
bcombat_fnc_get_fire_bearing = {
	params [["_unit", objNull, [objNull]], ["_enemy", objNull, [objNull]]];

	private _rec = _unit getVariable ["bcombat_fire_bearing", []];
	if (count _rec < 7) exitWith { [false, [], 1000] };
	_rec params ["_time", "_passASL", "_back", "_shooter", "_offset", "_spread", "_range"];
	if (time - _time > bcombat_fire_bearing_lifetime || { !isNull _enemy && { _enemy != _shooter } }) exitWith { [false, [], 1000] };

	// Turn the true bearing by the soldier's error about the vertical.
	private _yaw = _offset * _spread;
	private _c = cos _yaw;
	private _s = sin _yaw;
	_back params ["_bx", "_by", "_bz"];
	private _dir = [_bx * _c + _by * _s, _by * _c - _bx * _s, _bz];
	private _pointASL = _passASL vectorAdd (_dir vectorMultiply _range);
	// Fire from below would otherwise put the point underground.
	_pointASL set [2, (_pointASL select 2) max ((getTerrainHeightASL _pointASL) + 1.5)];
	[true, _pointASL, _range * (tan _spread)]
};

// Casts a FIRE-geometry ray from _targetASL toward _threatASL (closest hard cover to _targetASL first).
// Ignores CAManBase so soldiers never count as hard ballistic cover.
// Returns [_blocked, _hitPosASL, _hitObj].
bcombat_fnc_hard_occlusion_hit = {
	params [
		["_threatASL", [], [[]]],
		["_targetASL", [], [[]]],
		["_ignore1", objNull, [objNull]],
		["_ignore2", objNull, [objNull]]
	];

	if (_threatASL isEqualTo [] || { _targetASL isEqualTo [] }) exitWith { [false, [], objNull] };

	private _hits = lineIntersectsSurfaces [_targetASL, _threatASL, _ignore1, _ignore2, true, 4, "FIRE", "NONE"];
	private _idx = _hits findIf {
		private _obj = _x select 2;
		private _parent = _x select 3;
		(isNull _obj && { isNull _parent })
			|| {
				!(_obj isKindOf "CAManBase")
					&& { !(_parent isKindOf "CAManBase") }
					&& { (toLower ((getModelInfo ([_obj, _parent] select (!isNull _parent))) param [1, ""])) find "\bush\" < 0 }
			}
	};
	if (_idx >= 0) exitWith {
		private _hit = _hits select _idx;
		private _hitObj = _hit select 3;
		if (isNull _hitObj) then { _hitObj = _hit select 2; };
		[true, _hit select 0, _hitObj]
	};

	if (terrainIntersectASL [_targetASL, _threatASL]) exitWith { [true, _targetASL, objNull] };
	[false, [], objNull]
};

bcombat_fnc_is_hard_occluded = {
	(_this call bcombat_fnc_hard_occlusion_hit) select 0
};

// Tests whether a short local muzzle ray (default 2.5m) from _unit at _heightAboveFloor toward _threatASL clears hard cover.
bcombat_fnc_muzzle_probe_clear = {
	params [
		["_unit", objNull, [objNull]],
		["_threatASL", [], [[]]],
		["_heightAboveFloor", 0.85, [0]],
		["_enemy", objNull, [objNull]],
		["_probeDist", 2.5, [0]]
	];

	if (isNull _unit) exitWith { true };

	private _baseASL = getPosASL _unit;
	private _originASL = [_baseASL select 0, _baseASL select 1, (_baseASL select 2) + _heightAboveFloor];
	private _dir = if (_threatASL isNotEqualTo []) then {
		private _v = _threatASL vectorDiff _originASL;
		if ((vectorMagnitude _v) > 0.01) then { vectorNormalized _v } else { vectorDir _unit };
	} else {
		vectorDir _unit
	};

	private _endASL = _originASL vectorAdd (_dir vectorMultiply _probeDist);
	!([_endASL, _originASL, _unit, _enemy] call bcombat_fnc_is_hard_occluded)
};

bcombat_fnc_is_visible_simple = {
	params [["_o1", objNull, [objNull]], ["_o2", objNull, [objNull]]];
	if (isNull _o1 || { isNull _o2 }) exitWith { false };
	!([aimPos _o2, aimPos _o1, _o1, _o2] call bcombat_fnc_is_hard_occluded)
};

// Unified three-tier cover classification against _shooter ("hard" | "soft" | "exposed").
// Returns [_coverTier, _visible, _hardOccluded].
bcombat_fnc_classify_cover = {
	params [["_unit", objNull, [objNull]], ["_shooter", objNull, [objNull]]];
	if (isNull _unit || { isNull _shooter }) exitWith { ["exposed", false, false] };

	private _hardOccluded = [aimPos _shooter, aimPos _unit, _unit, _shooter] call bcombat_fnc_is_hard_occluded;
	private _visible = [_unit, _shooter] call bcombat_fnc_is_visible;
	if (_hardOccluded) exitWith { ["hard", _visible, true] };
	if (!_visible) exitWith { ["soft", false, false] };
	["exposed", true, false]
};

// Signed relative bearing in [-180, 180] degrees using native getRelDir.
bcombat_fnc_relativeDirTo_signed = {
	params ["_from", "_to"];
	private _dir = _from getRelDir _to;
	[_dir, _dir - 360] select (_dir > 180)
};

// Unsigned relative bearing in [0, 180] degrees using native getRelDir.
bcombat_fnc_relativeDirTo = {
	params ["_from", "_to"];
	private _dir = _from getRelDir _to;
	[_dir, 360 - _dir] select (_dir > 180)
};

bcombat_fnc_random_pos = {
	params ["_pos", "_radius"];
	[(_pos select 0) - _radius + random (_radius * 2), (_pos select 1) - _radius + random (_radius * 2), _pos select 2]
};

// Darkness and fog factor (0.1-1) for bCombat's own visible contact confirmation range.
// The engine's spotting already models light and fog, so this never scales spotDistance.
// Ambient brightness is 5120 at noon, about 2.5 under a full moon and 0.1 on a moonless night (VR probe,
// December 2026); sunOrMoon reads 0 under a full moon, so it is not used. Night vision counts only when on.
bcombat_fnc_visibility_multiplier = {
	(getLightingAt _this) params ["", ["_ambient", 0], "", ["_dynamic", 0]];
	private _light = linearConversion [-1, 2, log ((_ambient + _dynamic) max 0.1), 0.5, 1, true];
	// currentVisionMode can still read 1 after the goggles are gone, so both must hold.
	if (currentVisionMode _this == 1 && { hmd _this != "" }) then { _light = _light max 0.8; };

	(_light * (1 - ((fog ^ 2) / 2))) max 0.1
};

// A danger callback can see the precise, dated sight before either knowledge
// flag is set. Confirm only this transition. No attention or position orders.
bcombat_fnc_reveal = {
	if (canSuspend) exitWith { [bcombat_fnc_reveal, _this] call CBA_fnc_directCall };
	params ["_unit", "_enemy"];
	if (!bcombat_allow_reveal || { isNull _enemy } || { !([_unit] call bcombat_fnc_is_ai_unit) }) exitWith {};
	private _raw = _unit targetKnowledge _enemy;
	_raw params ["_group", "_known", "_seen", "", "_side", "_error", "", "_ignored"];
	if (_group || { _known } || { _ignored } || { _seen <= 0 } || { _seen > time } || { time - _seen > 1 }
		|| { _side == sideUnknown } || { side _unit getFriend _side >= 0.6 }
		|| { _error < 0 || { _error >= 2 } } || { !alive _enemy } || { captive _enemy }
		|| { !([_unit, _enemy] call bcombat_fnc_is_enemy) }) exitWith {};
	if ([_unit, _enemy] call bcombat_fnc_is_visible
		&& { [_unit, _enemy] call bcombat_fnc_relativeDirTo < 104 }
		&& { _unit distance _enemy < (150 * (_unit call bcombat_fnc_visibility_multiplier)) }
		&& { !([_enemy, currentWeapon _enemy] call bcombat_fnc_weapon_is_silenced) }) then {
		_unit reveal [_enemy, 4];
	};
};

// ----------------------------------------
// Friendly Line-of-Fire (LOF) Ray Gate & Experimental Micro-Sidestep
// ----------------------------------------

// True when _cand (man or occupied vehicle) must be protected from friendly fire by _unit.
// Intentionally does NOT filter blockers by is_ai_unit so players, remote allies, civilians,
// captives, incapacitated soldiers, and occupied friendly vehicles are all protected.
bcombat_fnc_lof_is_protected = {
	params [["_unit", objNull, [objNull]], ["_cand", objNull, [objNull]]];

	if (isNull _unit || { isNull _cand } || { _cand == _unit } || { !alive _cand }) exitWith { false };

	if (_cand isKindOf "CAManBase") exitWith {
		if (_cand isKindOf "VirtualMan_F") exitWith { false };
		group _cand == group _unit || { [_unit, _cand] call bcombat_fnc_is_friendly }
	};

	private _crew = crew _cand;
	if (_crew isEqualTo []) exitWith { false };

	(_crew findIf {
		_x != _unit
			&& { alive _x }
			&& { !(_x isKindOf "VirtualMan_F") }
			&& { group _x == group _unit || { [_unit, _x] call bcombat_fnc_is_friendly } }
	}) >= 0
};

// Stance-adaptive ASL muzzle estimate (upper torso/shoulder height between aimPos and eyePos; supports virtual feet ASL override).
bcombat_fnc_lof_muzzle_pos = {
	params [["_unit", objNull, [objNull]], ["_overrideFeetASL", [], [[]]]];

	if (isNull _unit) exitWith { [0, 0, 0] };

	private _aim = aimPos _unit;
	private _eye = eyePos _unit;
	private _muzzle = _aim vectorAdd ((_eye vectorDiff _aim) vectorMultiply 0.2);

	if (_overrideFeetASL isNotEqualTo []) exitWith {
		_overrideFeetASL vectorAdd (_muzzle vectorDiff (getPosASL _unit))
	};

	_muzzle
};

// Resolves ASL firing endpoint without ever consulting ground-truth coordinates of an unseen target.
// Returns [_valid, _targetASL, _enemyObj].
bcombat_fnc_lof_resolve_endpoint = {
	params [
		["_unit", objNull, [objNull]],
		["_target", objNull, [objNull, []]],
		["_isSuppress", false, [false]],
		["_visibleHint", -1, [0, false]]
	];

	if (isNull _unit) exitWith { [false, [], objNull] };

	if (_target isEqualType []) exitWith {
		if (count _target < 3 || { _target isEqualTo [0, 0, 0] }) exitWith { [false, [], objNull] };
		[true, _target, objNull]
	};

	if (isNull _target) exitWith { [false, [], objNull] };

	if (!_isSuppress) exitWith {
		[true, aimPos _target, _target]
	};

	private _visible = if (_visibleHint isEqualType true) then {
		_visibleHint
	} else {
		[_unit, _target] call bcombat_fnc_is_visible
	};
	if (_visible) exitWith { [true, aimPos _target, _target] };

	([_unit, _target] call bcombat_fnc_get_target_knowledge) params ["_known", "_age", "", "_posASL"];
	if (
		!_known
		|| { _age < 0 }
		|| { _age >= bcombat_target_memory_seconds }
		|| { _posASL isEqualTo [] }
		|| { _posASL isEqualTo [0, 0, 0] }
	) exitWith { [false, [], _target] };

	private _z = (_posASL select 2) max ((getTerrainHeightASL _posASL) + 1.0);
	[true, [_posASL select 0, _posASL select 1, _z], _target]
};

// Evaluates friendly clearance along _unit's firing line to _target (object or ASL position)
// using native FIRE-LOD raycasts: a full-range center ray plus two short near-muzzle parallel
// side rays (+/-0.25m lateral, capped at 15m) to cover close-range barrel offset and crossers
// without any distance-expanding corridor. Returns [_clear, _blockers, _reason].
bcombat_fnc_lof_eval = {
	params [
		["_unit", objNull, [objNull]],
		["_target", objNull, [objNull, []]],
		["_isSuppress", false, [false]],
		["_enemyObj", objNull, [objNull]],
		["_collectAll", false, [false]],
		["_overrideFeetASL", [], [[]]]
	];

	if (!bcombat_allow_lof_safety) exitWith { [true, [], "disabled"] };
	if (isNull _unit) exitWith { [false, [], "invalid_unit"] };

	private _targetASL = [];
	if (_target isEqualType objNull) then {
		if (isNull _enemyObj) then { _enemyObj = _target; };
		([_unit, _target, _isSuppress] call bcombat_fnc_lof_resolve_endpoint) params ["_valid", "_tASL"];
		if (_valid) then { _targetASL = _tASL; };
	} else {
		if (_target isEqualType [] && { count _target >= 3 } && { _target isNotEqualTo [0, 0, 0] }) then {
			_targetASL = _target;
		};
	};

	if (_targetASL isEqualTo []) exitWith { [false, [], "invalid_target"] };

	// Protect the intended target itself (alliance change, setCaptive, or vehicle carrying protected crew,
	// including an enemy soldier riding in a vehicle with a friendly passenger) BEFORE excluding _enemyObj.
	if (
		!isNull _enemyObj
		&& {
			([_unit, _enemyObj] call bcombat_fnc_lof_is_protected)
			|| { !isNull (objectParent _enemyObj) && { [_unit, objectParent _enemyObj] call bcombat_fnc_lof_is_protected } }
		}
	) exitWith {
		[false, [vehicle _enemyObj], "target_protected"]
	};

	private _muzzleASL = [_unit, _overrideFeetASL] call bcombat_fnc_lof_muzzle_pos;
	private _shotVec = _targetASL vectorDiff _muzzleASL;
	private _dist = vectorMagnitude _shotVec;
	if (_dist < 0.25) exitWith { [true, [], "clear"] };

	private _unitVeh = vehicle _unit;
	private _rayIgnore2 = if (!isNull _enemyObj) then { _enemyObj } else { objNull };
	private _blockers = [];
	private _reason = "";

	private _castRay = {
		params ["_fromASL", "_toASL", "_hitReason"];
		private _hits = lineIntersectsSurfaces [_fromASL, _toASL, _unit, _rayIgnore2, true, 4, "FIRE", "NONE"];
		private _found = false;
		{
			private _hitObj = _x select 2;
			private _hitParent = _x select 3;
			private _resolved = if (!isNull _hitParent) then { vehicle _hitParent } else { vehicle _hitObj };
			if (!isNull _resolved && { _resolved != _unit } && { _resolved != _unitVeh } && { [_unit, _resolved] call bcombat_fnc_lof_is_protected }) then {
				_blockers pushBackUnique _resolved;
				_found = true;
				if (_reason == "") then { _reason = _hitReason; };
			};
			if (!_collectAll && { _found }) exitWith {};
		} forEach _hits;
		_found
	};

	// 1. Full-range center FIRE-LOD ray (maxResults=4 so thin glass/foliage cannot mask a friendly behind it).
	if ([_muzzleASL, _targetASL, "ray_hit"] call _castRay && { !_collectAll }) exitWith {
		[false, _blockers, _reason]
	};

	// 2. Two short near-muzzle parallel side rays (+/-0.25m, capped at 15m) inside shooter shoulder width.
	private _dir = _shotVec vectorMultiply (1 / _dist);
	private _hLen = sqrt (((_dir select 0) ^ 2) + ((_dir select 1) ^ 2));
	private _right2D = if (_hLen > 0.001) then {
		[(_dir select 1) / _hLen, -(_dir select 0) / _hLen, 0]
	} else {
		[1, 0, 0]
	};
	private _nearEndASL = _muzzleASL vectorAdd (_dir vectorMultiply (_dist min 15));
	private _sideOff = _right2D vectorMultiply 0.25;

	if ([_muzzleASL vectorAdd _sideOff, _nearEndASL vectorAdd _sideOff, "near_ray_hit"] call _castRay && { !_collectAll }) exitWith {
		[false, _blockers, _reason]
	};
	if ([_muzzleASL vectorDiff _sideOff, _nearEndASL vectorDiff _sideOff, "near_ray_hit"] call _castRay && { !_collectAll }) exitWith {
		[false, _blockers, _reason]
	};

	if (_blockers isNotEqualTo []) exitWith {
		[false, _blockers, _reason]
	};

	[true, [], "clear"]
};

bcombat_fnc_is_lof_clear = {
	params [
		["_unit", objNull, [objNull]],
		["_target", objNull, [objNull, []]],
		["_isSuppress", false, [false]],
		["_enemyObj", objNull, [objNull]],
		["_overrideFeetASL", [], [[]]]
	];

	([_unit, _target, _isSuppress, _enemyObj, false, _overrideFeetASL] call bcombat_fnc_lof_eval) select 0
};

// Verifies that any distinct live engine attack target, when resolved via perception, has a clear LOF ray.
// Used for suppressFor (which takes no target operand); never fails closed on unseen/stale/radio-only targets.
bcombat_fnc_lof_is_attack_target_clear = {
	params [["_unit", objNull, [objNull]], ["_excludeEnemy", objNull, [objNull]], ["_isSuppress", false, [false]]];

	if (!bcombat_allow_lof_safety || { isNull _unit }) exitWith { true };

	private _atk = getAttackTarget _unit;
	if (isNull _atk || { _atk == _excludeEnemy } || { !alive _atk }) exitWith { true };

	([_unit, _atk, true] call bcombat_fnc_lof_resolve_endpoint) params ["_atkValid", "_atkASL"];
	if (!_atkValid) exitWith { true };

	[_unit, _atkASL, _isSuppress, _atk] call bcombat_fnc_is_lof_clear
};

// Cancels bCombat-owned suppressFor if still active; never touches mission-authored suppressFor.
// _keepBurst retains the owned-burst record across a temporary line-of-fire inhibit so the LOF watcher can re-arm it;
// every other caller ends the burst for good.
bcombat_fnc_lof_retire_suppress = {
	params [["_unit", objNull, [objNull]], ["_keepBurst", false, [false]]];

	if (isNull _unit) exitWith {};
	if ((_unit getVariable ["bcombat_lof_suppress_until", 0]) > time && { local _unit } && { alive _unit }) then {
		_unit suppressFor 0;
	};
	_unit setVariable ["bcombat_lof_suppress_until", nil];
	if (!_keepBurst) then { _unit setVariable ["bcombat_suppress_burst", nil]; };
};

// Idempotently inhibits firing on _unit using a dedicated snapshot key ("bcombat_lof_ai_state")
// so task_ai_state, stop_ai_state, and pre-existing mission FIREWEAPON locks are never clobbered.
bcombat_fnc_lof_inhibit_set = {
	params [["_unit", objNull, [objNull]]];

	if (isNull _unit || { !local _unit } || { !alive _unit }) exitWith {};

	if (isNil { _unit getVariable "bcombat_lof_ai_state" }) then {
		[_unit, "bcombat_lof_ai_state", ["FIREWEAPON"]] call bcombat_fnc_save_ai_state;
	};

	[_unit, true] call bcombat_fnc_lof_retire_suppress;

	if !(_unit getVariable ["bcombat_lof_blocked", false]) then {
		_unit setVariable ["bcombat_lof_blocked", true];
		_unit setVariable ["bcombat_lof_blocked_since", time];
		"bcombat_stats_lof_blocked" call bcombat_fnc_increment_player_stat;
	};

	private _fState = _unit getVariable "bcombat_fire_state";
	if (!isNil "_fState") then { _fState set ["lofBlocked", true]; };
};

// Releases bCombat's LOF fire inhibit, restoring FIREWEAPON only if bCombat disabled it.
bcombat_fnc_lof_inhibit_clear = {
	params [["_unit", objNull, [objNull]]];

	if (isNull _unit) exitWith {};

	_unit setVariable ["bcombat_lof_blocked", nil];
	_unit setVariable ["bcombat_lof_blocked_since", nil];
	private _fState = _unit getVariable "bcombat_fire_state";
	if (!isNil "_fState") then { _fState set ["lofBlocked", false]; };
	[_unit, "bcombat_lof_ai_state"] call bcombat_fnc_restore_ai_state;
};

// Clears bCombat's own forced direct-fire target/watch without disturbing unrelated mission movement.
bcombat_fnc_lof_cancel_fire_order = {
	params [["_unit", objNull, [objNull]], ["_enemy", objNull, [objNull]]];

	if (isNull _unit || { !local _unit } || { !alive _unit }) exitWith {};

	// Clearing a watch also drops assignedTarget. Never cancel a replacement.
	private _assigned = assignedTarget _unit;
	if (!isNull _assigned && { _assigned != _enemy }) exitWith {};
	if (!isNull _assigned || { isNull _enemy } || { !([_unit] call bcombat_fnc_may_open_fire) }) then {
		_unit doTarget objNull;
	};
	if (isNull assignedTarget _unit) then { _unit doWatch objNull; };
};

// True when _unit is eligible to perform an experimental ~2m LOF micro-sidestep.
// Independent of bcombat_allow_cover / engine COVER, while strictly honoring mission/player orders & waypoints.
bcombat_fnc_lof_can_sidestep_unit = {
	params [["_unit", objNull, [objNull]], ["_candPosAGL", [], [[]]]];

	if !(
		bcombat_allow_lof_safety
		&& { bcombat_allow_lof_sidestep }
		&& { [_unit] call bcombat_fnc_is_ai_unit }
		&& { [_unit] call bcombat_fnc_may_open_fire }
		&& { [_unit] call bcombat_fnc_can_reposition }
		&& { !([_unit] call bcombat_fnc_is_command_busy) }
		&& { (_unit getVariable ["bcombat_suppression_level", 0]) <= 10 }
		&& { !([_unit, "move"] call bcombat_fnc_owner_holds) }
		&& { !([_unit] call bcombat_fnc_cover_moving) }
		&& { time >= (_unit getVariable ["bcombat_lof_sidestep_until", 0]) }
	) exitWith { false };

	private _woundLocked = (_unit getVariable ["bcombat_suppression_stance_priority", 0]) >= ([11] call bcombat_fnc_suppression_event_priority)
		&& { time < (_unit getVariable ["bcombat_suppression_stance_wait", 0]) };
	if (_woundLocked) exitWith { false };

	private _cmd = currentCommand _unit;
	if ([_unit] call bcombat_fnc_is_player_led) exitWith {
		(expectedDestination _unit) params [["_planned", []], ["_planMode", ""]];
		private _hasPlanPos = _planned isEqualType [] && { count _planned >= 2 } && { (_planned select [0, 2]) isNotEqualTo [0, 0] };
		_unit != leader _unit
			&& { !(stopped _unit) }
			&& {
				_cmd in ["ATTACK", "ATTACKFIRE", "ATTACK AND FIRE", "FIRE"]
					|| {
						_unit != formLeader _unit
							&& {
								(_cmd == "" && { _planMode in ["DoNotPlanFormation", "FORMATION PLANNED"] || { _planMode == "DoNotPlan" && { _hasPlanPos } } })
									|| { _cmd == "MOVE" && { _planMode in ["DoNotPlanFormation", "FORMATION PLANNED"] } }
							}
					}
			}
	};

	// Do not hijack an explicit non-formation scripted MOVE order.
	if (_cmd == "MOVE" && { !([_unit] call bcombat_fnc_in_formation) }) exitWith { false };

	((group _unit) call bcombat_fnc_group_get_waypoint) params ["_wpPos", "_radius", "_type", "_done"];
	if (_done) exitWith { true };
	if (_type in ["MOVE", "SAD", "DESTROY"]) exitWith { true };
	if !(_type in ["HOLD", "SENTRY", "GUARD"]) exitWith { false };

	private _bound = if (_radius > 0) then { _radius } else { (bcombat_cover_radius select 0) max (bcombat_cover_radius select 1) };
	_candPosAGL isEqualTo [] || { _candPosAGL distance2D _wpPos <= _bound }
};

// Finds a validated ~2m lateral sidestep destination (AGL) when LOF is blocked solely by an adjacent stationary squadmate.
// Returns _destAGL or [] if ineligible or neither side clears safely.
bcombat_fnc_lof_find_sidestep_pos = {
	params [
		["_unit", objNull, [objNull]],
		["_enemy", objNull, [objNull]],
		["_blockers", [], [[]]],
		["_isSuppress", false, [false]]
	];

	if (_isSuppress || { isNull _enemy } || { !alive _enemy } || { count _blockers != 1 }) exitWith { [] };
	if !([_unit] call bcombat_fnc_lof_can_sidestep_unit) exitWith { [] };

	private _blocker = _blockers select 0;
	if !(
		!isNull _blocker
		&& { alive _blocker }
		&& { _blocker isKindOf "CAManBase" }
		&& { isNull objectParent _blocker }
		&& { group _blocker == group _unit }
		&& { _unit distance _blocker <= 3.0 }
		&& { vectorMagnitude (velocity _blocker) < 0.35 }
	) exitWith { [] };

	private _unitASL = getPosASL _unit;
	private _enemyASL = aimPos _enemy;
	private _shot2D = [(_enemyASL select 0) - (_unitASL select 0), (_enemyASL select 1) - (_unitASL select 1), 0];
	private _len2D = vectorMagnitude _shot2D;
	if (_len2D < 1.0) exitWith { [] };

	private _fwd2D = _shot2D vectorMultiply (1 / _len2D);
	private _right2D = [_fwd2D select 1, -(_fwd2D select 0), 0];
	private _left2D = [-(_fwd2D select 1), _fwd2D select 0, 0];

	// Prefer stepping away from the side the blocker is offset toward.
	private _blockerOff = ((getPosASL _blocker) vectorDiff _unitASL) vectorDotProduct _right2D;
	private _dirs = if (_blockerOff >= 0) then { [_left2D, _right2D] } else { [_right2D, _left2D] };

	private _eyeOffsetZ = ((eyePos _unit) select 2) - (_unitASL select 2);
	private _unitTravelASL = [_unitASL select 0, _unitASL select 1, (_unitASL select 2) + 0.6];
	private _grp = group _unit;
	private _reservations = [_grp] call bcombat_fnc_cover_blacklist_purge;
	private _chosenAGL = [];

	{
		private _stepDist = _x;
		{
			private _candXY = _unitASL vectorAdd (_x vectorMultiply _stepDist);
			private _cx = _candXY select 0;
			private _cy = _candXY select 1;
			private _uz = _unitASL select 2;

			if (surfaceIsWater [_cx, _cy]) then { continue };

			// Verify walkable floor support (terrain or building floor) within +/- 0.6m of current elevation.
			private _downHits = lineIntersectsSurfaces [
				[_cx, _cy, _uz + 0.8],
				[_cx, _cy, _uz - 1.2],
				_unit,
				_blocker,
				true,
				1,
				"GEOM",
				"FIRE"
			];
			private _supportZ = if (_downHits isNotEqualTo []) then {
				(_downHits select 0 select 0) select 2
			} else {
				getTerrainHeightASL [_cx, _cy]
			};
			if (abs (_supportZ - _uz) > 0.6) then { continue };

			private _candASL = [_cx, _cy, _supportZ];
			private _candAGL = ASLToAGL _candASL;

			if !([_unit, _candAGL] call bcombat_fnc_lof_can_sidestep_unit) then { continue };
			if !([_candASL, _unit] call bcombat_fnc_cover_pos_clear) then { continue };
			if ([_candASL, _unit] call bcombat_fnc_cover_is_occupied) then { continue };
			if ([_grp, _candASL, _reservations] call bcombat_fnc_cover_is_reserved) then { continue };

			private _candTravelASL = [_cx, _cy, _supportZ + 0.6];
			if ([_candTravelASL, _unitTravelASL, _unit, _blocker] call bcombat_fnc_is_hard_occluded) then { continue };

			if !([_unit, _enemy, false, _enemy, _candASL] call bcombat_fnc_is_lof_clear) then { continue };

			private _candEyeASL = [_cx, _cy, _supportZ + _eyeOffsetZ];
			if (([_unit, "VIEW", _enemy] checkVisibility [_candEyeASL, _enemyASL]) <= bcombat_visibility_threshold) then { continue };

			_chosenAGL = _candAGL;
			if (_chosenAGL isNotEqualTo []) exitWith {};
		} forEach _dirs;
		if (_chosenAGL isNotEqualTo []) exitWith {};
	} forEach [2.0, 2.5];

	_chosenAGL
};

// Shared upstream dispatch gate for fire selectors (danger_handle_queue, return_fire, watch_six, eh_hit).
// Strictly equals is_lof_clear when bcombat_allow_lof_sidestep is false; when true, permits task_fire entry
// only if a valid sole-blocker sidestep destination exists (firing stays inhibited until arrival LOF clears).
bcombat_fnc_lof_can_dispatch = {
	params [
		["_unit", objNull, [objNull]],
		["_enemy", objNull, [objNull]],
		["_isSuppress", false, [false]]
	];

	if (!bcombat_allow_lof_safety) exitWith { true };

	([_unit, _enemy, _isSuppress, _enemy, bcombat_allow_lof_sidestep && { !_isSuppress }] call bcombat_fnc_lof_eval) params ["_clear", "_blockers"];
	if (_clear) exitWith { true };
	if (!bcombat_allow_lof_sidestep || { _isSuppress }) exitWith { false };

	([_unit, _enemy, _blockers, false] call bcombat_fnc_lof_find_sidestep_pos) isNotEqualTo []
};
