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

// ----------------------------------------
// T7: Friendly Line-of-Fire (LOF) Corridor Gate & Experimental Micro-Sidestep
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

// Stance-adaptive ASL muzzle estimate (between aimPos and eyePos; supports virtual feet ASL override).
bcombat_fnc_lof_muzzle_pos = {
	params [["_unit", objNull, [objNull]], ["_overrideFeetASL", [], [[]]]];

	if (isNull _unit) exitWith { [0, 0, 0] };

	private _aim = aimPos _unit;
	private _eye = eyePos _unit;
	private _muzzle = _aim vectorAdd ((_eye vectorDiff _aim) vectorMultiply 0.6);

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

// Depth-evaluated safe corridor half-width r_safe(t) for direct and suppressive fire.
bcombat_fnc_lof_safe_radius = {
	params [["_unit", objNull, [objNull]], ["_depth", 0, [0]], ["_isSuppress", false, [false]]];

	private _t = _depth max 0;
	private _sup = ((_unit getVariable ["bcombat_suppression_level", 0]) max 0) min 100;

	if (_isSuppress) exitWith {
		private _base = (2.0 + 0.035 * _t) + ((_sup / 100) * (0.50 + 0.010 * _t));
		// Smoothly widen from a generous near-muzzle cone so abreast squadmates (~1.5m side) aren't false-blocked.
		(_base min (0.95 + 0.35 * _t)) min 8.0
	};

	private _base = 0.85 + 0.015 * _t;
	private _extra = 0;
	if (_sup > 10) then {
		_extra = _extra + (((_sup - 10) / 90) * (0.40 + 0.008 * _t));
	};
	private _acc = _unit skill "aimingAccuracy";
	if (_acc < 0.35) then {
		_extra = _extra + (((0.35 - _acc) / 0.35) * (0.25 + 0.005 * _t));
	};
	(_base + _extra) min 4.5
};

// Evaluates friendly clearance along _unit's firing corridor to _target (object or ASL position).
// Returns [_clear, _blockers, _reason]. All internal corridor math stays in ASL.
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

	private _dir = _shotVec vectorMultiply (1 / _dist);
	private _hLen = sqrt (((_dir select 0) ^ 2) + ((_dir select 1) ^ 2));
	private _perp2D = if (_hLen > 0.001) then {
		[-(_dir select 1) / _hLen, (_dir select 0) / _hLen, 0]
	} else {
		[1, 0, 0]
	};

	private _sweepDist = _dist min 1000;
	private _maxDepth = _sweepDist + 3.0;
	private _unitVeh = vehicle _unit;
	private _checked = [];
	private _blockers = [];

	private _checkCandidate = {
		params ["_cand"];
		if (isNull _cand) exitWith { false };
		private _ent = vehicle _cand;
		if (isNull _ent || { _ent == _unit } || { _ent == _unitVeh } || { _ent in _checked }) exitWith { false };
		_checked pushBack _ent;

		if !([_unit, _ent] call bcombat_fnc_lof_is_protected) exitWith { false };

		private _hit = false;

		if (_ent isKindOf "CAManBase") then {
			private _feetASL = getPosASL _ent;
			private _aimASL = aimPos _ent;
			private _eyeASL = eyePos _ent;
			private _zMin = (_feetASL select 2) + 0.15;
			private _zMax = ((_eyeASL select 2) + 0.20) max (_zMin + 0.20);
			private _vel = velocity _ent;
			private _velMag = vectorMagnitude _vel;
			private _offsets = [[0, 0, 0]];
			if (_velMag > 0.5) then {
				_offsets pushBack (_vel vectorMultiply (0.35 min (2.5 / _velMag)));
			};

			{
				private _p = _aimASL vectorAdd _x;
				private _t = (_p vectorDiff _muzzleASL) vectorDotProduct _dir;
				if (_t > 0.15 && { _t < _maxDepth }) then {
					private _rayPt = _muzzleASL vectorAdd (_dir vectorMultiply _t);
					private _offZ = _x select 2;
					private _bodyZ = ((_rayPt select 2) max (_zMin + _offZ)) min (_zMax + _offZ);
					private _closest = [_p select 0, _p select 1, _bodyZ];
					private _dPerp = _rayPt distance _closest;
					private _dz = abs ((_rayPt select 2) - _bodyZ);
					private _rSafe = [_unit, _t, _isSuppress] call bcombat_fnc_lof_safe_radius;
					if (_dPerp < _rSafe && { _dz < (_rSafe min 1.5) }) exitWith {
						_hit = true;
					};
				};
			} forEach _offsets;
		} else {
			private _bbox = boundingBoxReal _ent;
			_bbox params ["_bMin", "_bMax"];
			private _cx = ((_bMin select 0) + (_bMax select 0)) * 0.5;
			private _cy = ((_bMin select 1) + (_bMax select 1)) * 0.5;
			private _cz = ((_bMin select 2) + (_bMax select 2)) * 0.5;
			private _hx = ((_bMax select 0) - (_bMin select 0)) * 0.5;
			private _hy = ((_bMax select 1) - (_bMin select 1)) * 0.5;
			private _centerASL = _ent modelToWorldWorld [_cx, _cy, _cz];
			private _botASL = _ent modelToWorldWorld [_cx, _cy, _bMin select 2];
			private _topASL = _ent modelToWorldWorld [_cx, _cy, _bMax select 2];
			private _zMin = (_botASL select 2) min (_topASL select 2);
			private _zMax = (_botASL select 2) max (_topASL select 2);

			private _axisX = (_ent modelToWorldWorld [_cx + 1, _cy, _cz]) vectorDiff _centerASL;
			private _axisY = (_ent modelToWorldWorld [_cx, _cy + 1, _cz]) vectorDiff _centerASL;
			private _projHalfPerp = (abs (_axisX vectorDotProduct _perp2D) * _hx) + (abs (_axisY vectorDotProduct _perp2D) * _hy);
			private _projHalfFwd = (abs (_axisX vectorDotProduct _dir) * _hx) + (abs (_axisY vectorDotProduct _dir) * _hy);

			private _vel = velocity _ent;
			private _velMag = vectorMagnitude _vel;
			private _offsets = [[0, 0, 0]];
			if (_velMag > 0.5) then {
				_offsets pushBack (_vel vectorMultiply (0.35 min (3.5 / _velMag)));
			};

			{
				private _p = _centerASL vectorAdd _x;
				private _t = (_p vectorDiff _muzzleASL) vectorDotProduct _dir;
				if ((_t + _projHalfFwd) > 0.15 && { (_t - _projHalfFwd) < _maxDepth }) then {
					private _tEval = (_t max 0.15) min _maxDepth;
					private _rayPt = _muzzleASL vectorAdd (_dir vectorMultiply _tEval);
					private _offZ = _x select 2;
					private _bodyZ = ((_rayPt select 2) max (_zMin + _offZ)) min (_zMax + _offZ);
					private _dHoriz = _rayPt distance2D _p;
					private _dz = abs ((_rayPt select 2) - _bodyZ);
					private _rSafe = [_unit, _tEval, _isSuppress] call bcombat_fnc_lof_safe_radius;
					if (_dHoriz < (_rSafe + _projHalfPerp) && { _dz < (_rSafe min 2.0) }) exitWith {
						_hit = true;
					};
				};
			} forEach _offsets;
		};

		if (_hit) then {
			_blockers pushBackUnique _ent;
		};
		_hit
	};

	// 1. Fast squadmate pre-filter.
	{
		if ([_x] call _checkCandidate && { !_collectAll }) exitWith {};
	} forEach (units (group _unit));

	if (!_collectAll && { _blockers isNotEqualTo [] }) exitWith {
		[false, _blockers, "corridor_group"]
	};

	// 2. Single oriented rectangular corridor query (Arma 3 2.22+ nearEntities area syntax).
	private _queryTypes = ["CAManBase", "LandVehicle", "Air", "Ship", "StaticWeapon"];
	private _midAGL = ASLToAGL (_muzzleASL vectorAdd (_dir vectorMultiply (_maxDepth * 0.5)));
	private _shotAngle = (((_dir select 0) atan2 (_dir select 1)) + 360) mod 360;
	private _corridorHalfW = ([4.5, 8.0] select _isSuppress) + 12;
	private _corridorArea = [_midAGL, _corridorHalfW, (_maxDepth * 0.5) + 6, _shotAngle, true];
	private _near = _corridorArea nearEntities [_queryTypes, false, true, false];
	{
		if ([_x] call _checkCandidate && { !_collectAll }) exitWith {};
	} forEach _near;

	if (!_collectAll && { _blockers isNotEqualTo [] }) exitWith {
		[false, _blockers, "corridor_near"]
	};

	// 3. Exact FIRE-LOD ray check (maxResults=4 so thin glass/foliage cannot mask a friendly behind it).
	private _rayIgnore2 = if (!isNull _enemyObj) then { _enemyObj } else { objNull };
	private _hits = lineIntersectsSurfaces [_muzzleASL, _targetASL, _unit, _rayIgnore2, true, 4, "FIRE", "NONE"];
	{
		private _hitObj = _x select 2;
		private _hitParent = _x select 3;
		private _resolved = if (!isNull _hitParent) then { vehicle _hitParent } else { vehicle _hitObj };
		if (!isNull _resolved && { _resolved != _unit } && { _resolved != _unitVeh } && { [_unit, _resolved] call bcombat_fnc_lof_is_protected }) then {
			_blockers pushBackUnique _resolved;
		};
		if (!_collectAll && { _blockers isNotEqualTo [] }) exitWith {};
	} forEach _hits;

	if (_blockers isNotEqualTo []) exitWith {
		[false, _blockers, "ray_hit"]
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

// Verifies that any distinct live engine attack target has a resolved, clear firing corridor.
// Fails closed when an alternate attack target cannot be resolved via perception (without leaking
// ground-truth coordinates), since suppressFor takes no target operand and residual native fire
// may follow getAttackTarget.
bcombat_fnc_lof_is_attack_target_clear = {
	params [["_unit", objNull, [objNull]], ["_excludeEnemy", objNull, [objNull]], ["_isSuppress", false, [false]]];

	if (!bcombat_allow_lof_safety || { isNull _unit }) exitWith { true };

	private _atk = getAttackTarget _unit;
	if (isNull _atk || { _atk == _excludeEnemy } || { !alive _atk }) exitWith { true };

	([_unit, _atk, true] call bcombat_fnc_lof_resolve_endpoint) params ["_atkValid", "_atkASL"];
	if (!_atkValid) exitWith { false };

	[_unit, _atkASL, _isSuppress, _atk] call bcombat_fnc_is_lof_clear
};

// Cancels bCombat-owned suppressFor if still active; never touches mission-authored suppressFor.
bcombat_fnc_lof_retire_suppress = {
	params [["_unit", objNull, [objNull]]];

	if (isNull _unit) exitWith {};
	if ((_unit getVariable ["bcombat_lof_suppress_until", 0]) > time && { local _unit } && { alive _unit }) then {
		_unit suppressFor 0;
	};
	_unit setVariable ["bcombat_lof_suppress_until", nil];
};

// Idempotently inhibits firing on _unit using a dedicated snapshot key ("bcombat_lof_ai_state")
// so task_ai_state, stop_ai_state, and pre-existing mission FIREWEAPON locks are never clobbered.
bcombat_fnc_lof_inhibit_set = {
	params [["_unit", objNull, [objNull]]];

	if (isNull _unit || { !local _unit } || { !alive _unit }) exitWith {};

	if (isNil { _unit getVariable "bcombat_lof_ai_state" }) then {
		[_unit, "bcombat_lof_ai_state", ["FIREWEAPON"]] call bcombat_fnc_save_ai_state;
	};

	[_unit] call bcombat_fnc_lof_retire_suppress;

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

	if (isNull _enemy || { (assignedTarget _unit) == _enemy } || { !([_unit] call bcombat_fnc_may_open_fire) }) then {
		_unit doTarget objNull;
	};
	_unit doWatch objNull;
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
		&& { isNil { _unit getVariable "bcombat_cover_handoff" } }
		&& { (_unit getVariable ["bcombat_cover_pos", []]) isEqualTo [] }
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

// Shared upstream dispatch gate for fire selectors (danger_handle_queue, return_fire, watch_six, cqb, eh_hit).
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
