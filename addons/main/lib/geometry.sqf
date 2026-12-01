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
	private _knowledge = _unit targetKnowledge _enemy;
	_knowledge params ["_groupKnows", "_unitKnows", "_lastSeen", "_lastEndangered", "", "_error", "_posASL"];
	private _known = _groupKnows || { _unitKnows };
	private _lastContact = _lastSeen;
	if (_lastEndangered > 0 && { _lastEndangered > _lastContact }) then {
		_lastContact = _lastEndangered;
	};
	[
		_known,
		if (_lastContact < 0) then { -1 } else { (time - _lastContact) max 0 },
		[1000, _error] select _known,
		_posASL
	]
};

bcombat_fnc_knprec = {
	params [["_unit", objNull, [objNull]], ["_enemy", objNull, [objNull]]];
	if (isNull _unit || { isNull _enemy }) exitWith { 1000 };
	private _knowledge = _unit targetKnowledge _enemy;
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
	params [["_unit", objNull, [objNull]], ["_enemy", objNull, [objNull]]];
	if (isNull _unit) exitWith { [false, [], 1000] };

	private _target = _enemy;
	if (isNull _target) then {
		_target = _unit findNearestEnemy _unit;
	};
	if (isNull _target) exitWith { [false, [], 1000] };

	([_unit, _target] call bcombat_fnc_get_target_knowledge) params ["_known", "_age", "_error", "_posASL"];
	if (!_known || { _posASL isEqualTo [] } || { _posASL isEqualTo [0, 0, 0] }) exitWith { [false, [], 1000] };
	if (_age > 60) exitWith { [false, [], _error] };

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
			|| { !(_obj isKindOf "CAManBase") && { !(_parent isKindOf "CAManBase") } }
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

bcombat_fnc_visibility_multiplier = {
	private _maxdist = 1;

	if (sunOrMoon == 0) then {
		_maxdist = [0.5, 0.8] select (hmd _this != "");
	};

	(_maxdist * (1 - ((fog ^ 2) / 2))) max 0.1
};

bcombat_fnc_reveal = {
	params [["_unit", objNull, [objNull]], ["_enemy", objNull, [objNull]]];

	if (!bcombat_allow_reveal || { isNull _unit } || { isNull _enemy } || { !local _unit } || { !alive _unit }) exitWith {};

	private _visible = [_unit, _enemy] call bcombat_fnc_is_visible;
	private _p = _unit getHideFrom _enemy;
	private _prc = [_unit, _enemy] call bcombat_fnc_knprec;
	private _dist = _unit distance _enemy;
	private _ang = [_unit, _enemy] call bcombat_fnc_relativeDirTo; // (0-180)
	private _isSilenced = [_enemy, currentWeapon _enemy] call bcombat_fnc_weapon_is_silenced;

	if (
		_prc < 2
		&& { _ang < 104 }
		&& { _visible }
		&& { !_isSilenced }
		&& { _dist < (150 * (_unit call bcombat_fnc_visibility_multiplier)) }
	) then {
		_unit reveal [_enemy, 4];
		_unit glanceAt _enemy;
	} else {
		private _rv = (4 / ((_dist / 100) max 1) / ((_ang / 45) max 1)) / (((count units (group _unit)) max 1) ^ 0.5);

		if (!_visible) then { _rv = _rv * 0.25; };
		if (_isSilenced) then { _rv = _rv * 0.25; };

		_rv = _rv max 0.01;
		if (_visible || { (_unit knowsAbout _enemy) < _rv }) then {
			_unit reveal [_enemy, _rv];
		};

		if (_dist > 0 && { _prc / _dist < 0.5 } && { !([_unit] call bcombat_fnc_has_task) }) then {
			_unit glanceAt _p;

			if !(behaviour _unit in ["COMBAT", "STEALTH"]) then {
				_unit doWatch _p;
			};
		};
	};
};
