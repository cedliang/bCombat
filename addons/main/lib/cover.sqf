// ----------------------------------------
// bCombat Library: cover.sqf
// ----------------------------------------
// Threat-directional cover solver (T4), occlusion-scored building cover (T5),
// and atomic floor-aware spatial cover reservations.

// Evaluates whether _unit's current position has nearby hard ballistic cover or terrain defilade against _threatASL.
// Returns [_inHardCover, _fullHeight, _coverObj, _hitDist].
bcombat_fnc_unit_in_cover = {
	params [
		["_unit", objNull, [objNull]],
		["_threatASL", [], [[]]],
		["_enemy", objNull, [objNull]]
	];

	if (isNull _unit || { _threatASL isEqualTo [] }) exitWith { [false, false, objNull, -1] };

	private _baseASL = getPosASL _unit;
	private _lowProbe = [_baseASL select 0, _baseASL select 1, (_baseASL select 2) + 0.60];
	([_threatASL, _lowProbe, _unit, _enemy] call bcombat_fnc_hard_occlusion_hit) params ["_blockedLow", "_hitPosLow", "_hitObjLow"];
	if (!_blockedLow) exitWith { [false, false, objNull, -1] };

	// Terrain defilade (objNull) protects at any crest distance; object cover requires hugging the obstacle (<= 3m)
	// or standing inside an enterable House's bounding box.
	private _isTerrain = isNull _hitObjLow;
	private _hitDist = if (_isTerrain) then { 0 } else { _baseASL distance2D _hitPosLow };
	private _insideHouse = false;
	if (!_isTerrain && { _hitObjLow isKindOf "House" }) then {
		private _bb = boundingBoxReal _hitObjLow;
		private _rel = _hitObjLow worldToModel (ASLToAGL _baseASL);
		_bb params ["_mn", "_mx"];
		_insideHouse = (_rel select 0) >= (_mn select 0) && { (_rel select 0) <= (_mx select 0) }
			&& { (_rel select 1) >= (_mn select 1) && { (_rel select 1) <= (_mx select 1) } }
			&& { (_rel select 2) >= ((_mn select 2) - 0.5) && { (_rel select 2) <= (_mx select 2) } };
	};
	if (!_isTerrain && { !_insideHouse } && { _hitDist > 3.0 }) exitWith { [false, false, objNull, _hitDist] };

	private _highProbe = [_baseASL select 0, _baseASL select 1, (_baseASL select 2) + 1.35];
	private _fullHeight = [_threatASL, _highProbe, _unit, _enemy] call bcombat_fnc_is_hard_occluded;
	[true, _fullHeight, _hitObjLow, _hitDist]
};

// Unified utility score shared across outdoor hard/soft cover, building slots, and terrain defilade.
bcombat_fnc_cover_score = {
	params [
		"_unitASL",
		"_candASL",
		"_threatASL",
		"_hasAnchor",
		"_class",
		"_heightClass",
		["_isBuilding", false],
		["_extraBonus", 0]
	];

	private _base = if (_class == "hard") then {
		[45, 55] select (_heightClass == "full")
	} else {
		18
	};
	private _travelDist = _unitASL distance2D _candASL;
	private _deltaZ = abs ((_candASL select 2) - (_unitASL select 2));
	private _verticalWeight = [0.5, 4.0] select _isBuilding;
	private _advanceDist = if (_hasAnchor) then {
		((_unitASL distance2D _threatASL) - (_candASL distance2D _threatASL)) max 0
	} else {
		0
	};

	_base + _extraBonus - _travelDist - (2.0 * _advanceDist) - (_verticalWeight * _deltaZ)
};

// Atomic purge of expired or dead/remote-owner spatial reservations on a group.
// Storage format: [[_posASL, _expiryTime, _ownerUnit], ...]
bcombat_fnc_cover_blacklist_purge = {
	private _target = if (_this isEqualType []) then { _this param [0, grpNull] } else { _this };
	private _grp = if (_target isEqualType grpNull) then { _target } else { group _target };

	if (isNull _grp) exitWith { [] };

	private _result = [];
	isNil {
		private _now = time;
		private _array = _grp getVariable ["bcombat_cover_blacklist", []];
		if (_array isNotEqualTo []) then {
			private _filtered = [];
			{
				if (_x isEqualType [] && { count _x >= 2 }) then {
					_x params ["_posASL", "_expiry", ["_owner", objNull]];
					private _ownerValid = isNull _owner || { alive _owner && { local _owner } && { group _owner == _grp } };
					if (_expiry >= _now && { _ownerValid } && { _posASL isEqualType [] } && { count _posASL >= 3 }) then {
						_filtered pushBack [_posASL, _expiry, _owner];
					};
				};
			} forEach _array;
			_grp setVariable ["bcombat_cover_blacklist", _filtered];
			_result = _filtered;
		};
	};

	_result
};

// Atomically registers a floor-aware 3D ASL reservation for a unit (replacing any prior reservation owned by that unit).
// Accepts _posAGL (matching buildingPos / find_cover_pos[0]) and stores ASL internally.
bcombat_fnc_cover_blacklist_add = {
	params ["_unitOrGroup", "_posAGL", ["_ttl", 25, [0]]];

	private _owner = if (_unitOrGroup isEqualType objNull) then { _unitOrGroup } else { objNull };
	private _grp = if (_unitOrGroup isEqualType grpNull) then { _unitOrGroup } else { group _unitOrGroup };
	if (isNull _grp || { !(_posAGL isEqualType []) } || { count _posAGL < 2 }) exitWith { [] };

	private _posASL = AGLToASL _posAGL;
	private _result = [];
	isNil {
		private _array = [_grp] call bcombat_fnc_cover_blacklist_purge;
		if (!isNull _owner) then {
			_array = _array select { (_x param [2, objNull]) != _owner };
		};
		_array pushBack [_posASL, time + _ttl, _owner];
		_grp setVariable ["bcombat_cover_blacklist", _array];
		_result = _array;
	};

	_result
};

// Atomically releases any active cover reservation owned by _unit.
bcombat_fnc_cover_blacklist_release = {
	params [["_unit", objNull, [objNull]]];

	if (isNull _unit) exitWith {};
	private _grp = group _unit;
	if (isNull _grp) exitWith {};

	isNil {
		private _array = _grp getVariable ["bcombat_cover_blacklist", []];
		if (_array isNotEqualTo []) then {
			private _filtered = _array select { (_x param [2, objNull]) != _unit };
			if (count _filtered != count _array) then {
				_grp setVariable ["bcombat_cover_blacklist", _filtered];
			};
		};
	};
};

// True when any active group reservation sits within 3D distanceSqr < 3.0 (~1.73m, separating stacked floors).
bcombat_fnc_cover_is_reserved = {
	params ["_grp", "_posASL", "_reservations"];

	if (isNil "_reservations") then {
		_reservations = [_grp] call bcombat_fnc_cover_blacklist_purge;
	};
	(_reservations findIf { (_posASL distanceSqr (_x select 0)) < 3.0 }) >= 0
};

// True when another living soldier physically occupies the 3D position (respecting separate building floors).
bcombat_fnc_cover_is_occupied = {
	params ["_posASL", ["_ignoreUnit", objNull, [objNull]]];

	private _posAGL = ASLToAGL _posASL;
	((_posAGL nearEntities ["CAManBase", 2.0]) findIf {
		_x != _ignoreUnit
			&& { alive _x }
			&& { (_posASL distanceSqr (getPosASL _x)) < 2.25 }
	}) >= 0
};

// Verifies standing space at _posASL is clear of overlapping solid GEOM obstacles within soldier radius (0.45m).
bcombat_fnc_cover_pos_clear = {
	params ["_posASL", ["_ignoreUnit", objNull, [objNull]]];

	private _x = _posASL select 0;
	private _y = _posASL select 1;
	private _z = (_posASL select 2) + 0.60;
	private _clear = true;

	{
		_x params ["_a", "_b"];
		private _hits = lineIntersectsSurfaces [_a, _b, _ignoreUnit, objNull, true, 4, "GEOM", "NONE"];
		if ((_hits findIf {
			private _o = _x select 2;
			private _p = _x select 3;
			(!isNull _o || { !isNull _p })
				&& { !(_o isKindOf "CAManBase") && { !(_p isKindOf "CAManBase") } }
		}) >= 0) exitWith {
			_clear = false;
		};
	} forEach [
		[[_x - 0.45, _y, _z], [_x + 0.45, _y, _z]],
		[[_x, _y - 0.45, _z], [_x, _y + 0.45, _z]]
	];

	_clear
};

// Internal scored evaluator for enterable House buildingPos slots (T5).
// Returns nil or [_bestPosAGL, _bestScore, _bestHeightClass].
bcombat_fnc_building_position_eval = {
	params [
		["_building", objNull, [objNull]],
		["_unit", objNull, [objNull]],
		["_enemy", objNull, [objNull]],
		["_area", [], [[]]],
		["_threatInfo", [], [[]]],
		["_reservations", [], [[]]]
	];

	if (isNull _building || { isNull _unit }) exitWith { nil };

	private _positions = _building buildingPos -1;
	if (_positions isEqualTo []) exitWith { nil };

	if (_threatInfo isEqualTo []) then {
		_threatInfo = [_unit, _enemy] call bcombat_fnc_get_threat_anchor;
	};
	_threatInfo params ["_hasAnchor", "_threatASL"];

	private _grp = group _unit;
	private _unitASL = getPosASL _unit;
	private _bestScore = 0;
	private _bestResult = nil;

	{
		private _slotAGL = _x;
		if (_area isNotEqualTo [] && { !(_slotAGL inArea _area) }) then { continue; };

		private _slotASL = AGLToASL _slotAGL;
		if (_unitASL distanceSqr _slotASL < 1.44) then { continue; };
		if ([_grp, _slotASL, _reservations] call bcombat_fnc_cover_is_reserved) then { continue; };
		if ([_slotASL, _unit] call bcombat_fnc_cover_is_occupied) then { continue; };

		private _heightClass = "full";
		private _extraBonus = 0;

		if (_hasAnchor) then {
			private _slotLowASL = [_slotASL select 0, _slotASL select 1, (_slotASL select 2) + 0.85];
			if !([_threatASL, _slotLowASL, _unit, _enemy] call bcombat_fnc_is_hard_occluded) then { continue; };

			private _slotHighASL = [_slotASL select 0, _slotASL select 1, (_slotASL select 2) + 1.35];
			private _hardHigh = [_threatASL, _slotHighASL, _unit, _enemy] call bcombat_fnc_is_hard_occluded;
			_heightClass = ["low", "full"] select _hardHigh;
		} else {
			// Without a known threat direction, prefer roofed interior rooms over open balconies/rooftops.
			private _roofHits = lineIntersectsSurfaces [
				[_slotASL select 0, _slotASL select 1, (_slotASL select 2) + 0.5],
				[_slotASL select 0, _slotASL select 1, (_slotASL select 2) + 6.0],
				_unit,
				objNull,
				true,
				1,
				"FIRE",
				"NONE"
			];
			if (_roofHits isNotEqualTo []) then { _extraBonus = 10; };
		};

		private _score = [_unitASL, _slotASL, _threatASL, _hasAnchor, "hard", _heightClass, true, _extraBonus] call bcombat_fnc_cover_score;
		if (_score > _bestScore) then {
			_bestScore = _score;
			_bestResult = [_slotAGL, _score, _heightClass];
		};
	} forEach _positions;

	if (isNil "_bestResult") exitWith { nil };
	_bestResult
};

// Public building cover query (preserves legacy return: best _posAGL or nil).
bcombat_fnc_building_position = {
	params [
		["_building", objNull, [objNull]],
		["_unit", objNull, [objNull]],
		["_enemy", objNull, [objNull]],
		["_area", [], [[]]]
	];

	private _reservations = [group _unit] call bcombat_fnc_cover_blacklist_purge;
	private _eval = [_building, _unit, _enemy, _area, [], _reservations] call bcombat_fnc_building_position_eval;
	if (isNil "_eval") exitWith { nil };
	_eval select 0
};

// Evaluates one outdoor obstacle candidate and returns nil or [_posAGL, _obj, 2, _meta, _score].
bcombat_fnc_cover_eval_outdoor = {
	params [
		"_obj",
		"_isHardSource",
		"_unit",
		"_enemy",
		"_unitASL",
		"_threatASL",
		"_hasAnchor",
		"_area",
		"_grp",
		"_reservations"
	];

	if (isNull _obj) exitWith { nil };

	private _bbox = boundingBoxReal [_obj, "FireGeometry"];
	_bbox params ["_bMin", "_bMax"];
	private _dx = (_bMax select 0) - (_bMin select 0);
	private _dy = (_bMax select 1) - (_bMin select 1);
	private _dz = (_bMax select 2) - (_bMin select 2);

	if (_dx <= 0.01 || { _dy <= 0.01 } || { _dz <= 0.01 }) then {
		_bbox = boundingBoxReal _obj;
		_bbox params ["_vMin", "_vMax"];
		_bMin = _vMin;
		_bMax = _vMax;
		_dx = (_bMax select 0) - (_bMin select 0);
		_dy = (_bMax select 1) - (_bMin select 1);
		_dz = (_bMax select 2) - (_bMin select 2);
	};

	if (_dx <= 0.05 || { _dy <= 0.05 } || { _dz <= 0.05 }) exitWith { nil };

	private _cx = ((_bMin select 0) + (_bMax select 0)) * 0.5;
	private _cy = ((_bMin select 1) + (_bMax select 1)) * 0.5;
	private _hx = _dx * 0.5;
	private _hy = _dy * 0.5;
	private _minDim = _dx min _dy;
	private _maxDim = _dx max _dy;

	private _topASL = _obj modelToWorldWorld [_cx, _cy, _bMax select 2];
	private _botASL = _obj modelToWorldWorld [_cx, _cy, _bMin select 2];
	private _groundZ = getTerrainHeightASL _topASL;
	private _exposedHeight = (_topASL select 2) - _groundZ;
	private _bottomClearance = ((_botASL select 2) - _groundZ) max 0;

	if (_bottomClearance > 0.6 || { _exposedHeight < 0.65 } || { _exposedHeight >= 30 }) exitWith { nil };

	private _isElongated = _maxDim >= 2.0 && { (_maxDim / (_minDim max 0.05)) >= 2.0 };
	if (_isElongated && { _minDim < 0.12 }) exitWith { nil };
	if (!_isElongated && { _minDim < 0.30 || { _maxDim < 0.45 } }) exitWith { nil };

	// Check model path so vegetation bushes placed outside nearestTerrainObjects never get hard-cover credit.
	private _isBushModel = (toLower ((getModelInfo _obj) param [1, ""])) find "\bush\" >= 0;
	private _allowHard = _isHardSource && { !_isBushModel };
	if (!_hasAnchor && { !_allowHard }) exitWith { nil };

	// Generate candidate leeward ASL points (up to 3 slots for elongated walls / large rocks so squadmates can share cover).
	private _candidatePoints = [];

	if (_isElongated) then {
		private _unitModel = _obj worldToModel (ASLToAGL _unitASL);
		private _threatModel = if (_hasAnchor) then { _obj worldToModel (ASLToAGL _threatASL) } else { [] };

		if (_dx >= _dy) then {
			private _inset = (_hx - 0.55) max 0;
			private _anchorX = ((_unitModel select 0) max (_cx - _inset)) min (_cx + _inset);
			private _side = if (_hasAnchor) then {
				[1, -1] select ((_threatModel select 1) > _cy)
			} else {
				[-1, 1] select ((_unitModel select 1) >= _cy)
			};
			private _leeY = _cy + _side * (_hy + 0.85);

			private _xs = [_anchorX];
			if (_dx >= 3.0) then {
				{
					private _sx = (_x max (_cx - _inset)) min (_cx + _inset);
					if ((_xs findIf { abs (_x - _sx) < 0.8 }) == -1) then { _xs pushBack _sx; };
				} forEach [_anchorX + 2.0, _anchorX - 2.0];
			};

			{
				private _ptASL = _obj modelToWorldWorld [_x, _leeY, _bMin select 2];
				_ptASL set [2, getTerrainHeightASL _ptASL];
				_candidatePoints pushBack _ptASL;
			} forEach _xs;

			// Also consider stepping behind the far end when incoming fire runs along the wall's long axis.
			if (_hasAnchor) then {
				private _endSide = [1, -1] select ((_threatModel select 0) > _cx);
				private _endASL = _obj modelToWorldWorld [_cx + _endSide * (_hx + 0.85), _cy, _bMin select 2];
				_endASL set [2, getTerrainHeightASL _endASL];
				_candidatePoints pushBack _endASL;
			};
		} else {
			private _inset = (_hy - 0.55) max 0;
			private _anchorY = ((_unitModel select 1) max (_cy - _inset)) min (_cy + _inset);
			private _side = if (_hasAnchor) then {
				[1, -1] select ((_threatModel select 0) > _cx)
			} else {
				[-1, 1] select ((_unitModel select 0) >= _cx)
			};
			private _leeX = _cx + _side * (_hx + 0.85);

			private _ys = [_anchorY];
			if (_dy >= 3.0) then {
				{
					private _sy = (_x max (_cy - _inset)) min (_cy + _inset);
					if ((_ys findIf { abs (_x - _sy) < 0.8 }) == -1) then { _ys pushBack _sy; };
				} forEach [_anchorY + 2.0, _anchorY - 2.0];
			};

			{
				private _ptASL = _obj modelToWorldWorld [_leeX, _x, _bMin select 2];
				_ptASL set [2, getTerrainHeightASL _ptASL];
				_candidatePoints pushBack _ptASL;
			} forEach _ys;

			if (_hasAnchor) then {
				private _endSide = [1, -1] select ((_threatModel select 1) > _cy);
				private _endASL = _obj modelToWorldWorld [_cx, _cy + _endSide * (_hy + 0.85), _bMin select 2];
				_endASL set [2, getTerrainHeightASL _endASL];
				_candidatePoints pushBack _endASL;
			};
		};
	} else {
		private _objCenterASL = _obj modelToWorldWorld [_cx, _cy, _bMin select 2];
		private _vec = if (_hasAnchor) then {
			[(_objCenterASL select 0) - (_threatASL select 0), (_objCenterASL select 1) - (_threatASL select 1), 0]
		} else {
			[(_unitASL select 0) - (_objCenterASL select 0), (_unitASL select 1) - (_objCenterASL select 1), 0]
		};
		if ((vectorMagnitude _vec) < 0.01) then { _vec = [1, 0, 0]; };
		private _baseDir = vectorNormalized _vec;

		private _angles = if (_maxDim >= 2.5) then { [0, 30, -30] } else { [0] };
		{
			private _ca = cos _x;
			private _sa = sin _x;
			private _bx = _baseDir select 0;
			private _by = _baseDir select 1;
			private _dir2D = [_bx * _ca - _by * _sa, _bx * _sa + _by * _ca, 0];

			private _p0 = _obj worldToModel (ASLToAGL _objCenterASL);
			private _p1 = _obj worldToModel (ASLToAGL (_objCenterASL vectorAdd _dir2D));
			private _ld = _p1 vectorDiff _p0;
			private _lx = abs (_ld select 0);
			private _ly = abs (_ld select 1);
			private _boxExit = if (_lx > 0.001 && { _ly > 0.001 }) then {
				(_hx / _lx) min (_hy / _ly)
			} else {
				if (_lx > 0.001) then { _hx / _lx } else { _hy / (_ly max 0.001) }
			};
			_boxExit = (_boxExit max 0.25) min 8.0;

			private _ptASL = _objCenterASL vectorAdd (_dir2D vectorMultiply (_boxExit + 0.85));
			_ptASL set [2, getTerrainHeightASL _ptASL];
			_candidatePoints pushBack _ptASL;
		} forEach _angles;
	};

	private _bestScore = 0;
	private _bestCandidate = nil;

	{
		private _candASL = _x;
		if (surfaceIsWater _candASL) then { continue; };
		if (((surfaceNormal _candASL) select 2) < 0.70) then { continue; };

		private _candAGL = ASLToAGL _candASL;
		if (_area isNotEqualTo [] && { !(_candAGL inArea _area) }) then { continue; };
		if (_unitASL distance2D _candASL < 1.2) then { continue; };
		if ([_grp, _candASL, _reservations] call bcombat_fnc_cover_is_reserved) then { continue; };
		if ([_candASL, _unit] call bcombat_fnc_cover_is_occupied) then { continue; };
		if !([_candASL, _unit] call bcombat_fnc_cover_pos_clear) then { continue; };

		private _class = "";
		private _heightClass = "low";

		if (_hasAnchor) then {
			private _candLowASL = [_candASL select 0, _candASL select 1, (_candASL select 2) + 0.60];
			private _candHighASL = [_candASL select 0, _candASL select 1, (_candASL select 2) + 1.35];

			if (_allowHard && { [_threatASL, _candLowASL, _unit, _enemy] call bcombat_fnc_is_hard_occluded }) then {
				_class = "hard";
				private _hardHigh = [_threatASL, _candHighASL, _unit, _enemy] call bcombat_fnc_is_hard_occluded;
				_heightClass = ["low", "full"] select _hardHigh;
			} else {
				private _viewHits = lineIntersectsSurfaces [_candLowASL, _threatASL, _unit, _enemy, true, 1, "VIEW", "NONE"];
				if (_viewHits isNotEqualTo []) then {
					_class = "soft";
					_heightClass = "low";
				};
			};
		} else {
			_class = "hard";
			_heightClass = ["low", "full"] select (_exposedHeight >= 1.45);
		};

		if (_class == "") then { continue; };

		private _score = [_unitASL, _candASL, _threatASL, _hasAnchor, _class, _heightClass, false, 0] call bcombat_fnc_cover_score;
		if (_score > _bestScore) then {
			_bestScore = _score;
			private _meta = createHashMapFromArray [
				["class", _class],
				["height", _heightClass],
				["threatASL", _threatASL],
				["score", _score]
			];
			_bestCandidate = [_candAGL, _obj, 2, _meta, _score];
		};
	} forEach _candidatePoints;

	if (isNil "_bestCandidate") exitWith { nil };
	_bestCandidate
};

// Short radial reverse-slope / ditch defilade fallback in open terrain using fast terrainIntersectASL.
bcombat_fnc_cover_find_defilade = {
	params ["_unit", "_unitASL", "_threatASL", "_r1", "_area", "_grp", "_reservations"];

	private _vec = [(_unitASL select 0) - (_threatASL select 0), (_unitASL select 1) - (_threatASL select 1), 0];
	if ((vectorMagnitude _vec) < 0.01) exitWith { nil };
	private _awayDir = vectorNormalized _vec;

	private _samples = [
		[0, 9 min _r1],
		[45, 9 min _r1],
		[-45, 9 min _r1],
		[90, 9 min _r1],
		[-90, 9 min _r1],
		[0, 14 min _r1],
		[60, 14 min _r1],
		[-60, 14 min _r1]
	];

	private _bestScore = 0;
	private _bestCandidate = nil;

	{
		_x params ["_ang", "_dist"];
		if (_dist < 4) then { continue; };

		private _ca = cos _ang;
		private _sa = sin _ang;
		private _ax = _awayDir select 0;
		private _ay = _awayDir select 1;
		private _dir2D = [_ax * _ca - _ay * _sa, _ax * _sa + _ay * _ca, 0];

		private _candASL = _unitASL vectorAdd (_dir2D vectorMultiply _dist);
		_candASL set [2, getTerrainHeightASL _candASL];

		if (surfaceIsWater _candASL) then { continue; };
		if (((surfaceNormal _candASL) select 2) < 0.75) then { continue; };

		private _candAGL = ASLToAGL _candASL;
		if (_area isNotEqualTo [] && { !(_candAGL inArea _area) }) then { continue; };
		if ([_grp, _candASL, _reservations] call bcombat_fnc_cover_is_reserved) then { continue; };
		if ([_candASL, _unit] call bcombat_fnc_cover_is_occupied) then { continue; };
		if !([_candASL, _unit] call bcombat_fnc_cover_pos_clear) then { continue; };

		private _candLowASL = [_candASL select 0, _candASL select 1, (_candASL select 2) + 0.60];
		if !(terrainIntersectASL [_candLowASL, _threatASL]) then { continue; };

		private _candHighASL = [_candASL select 0, _candASL select 1, (_candASL select 2) + 1.35];
		private _heightClass = ["low", "full"] select (terrainIntersectASL [_candHighASL, _threatASL]);
		private _score = [_unitASL, _candASL, _threatASL, true, "hard", _heightClass, false, 0] call bcombat_fnc_cover_score;

		if (_score > _bestScore) then {
			_bestScore = _score;
			private _meta = createHashMapFromArray [
				["class", "hard"],
				["height", _heightClass],
				["threatASL", _threatASL],
				["score", _score]
			];
			_bestCandidate = [_candAGL, objNull, 2, _meta, _score];
		};
	} forEach _samples;

	if (isNil "_bestCandidate") exitWith { nil };
	_bestCandidate
};

// Threat-directional cover solver unifying buildings (T5), outdoor hard/soft cover (T4), and terrain defilade.
// Returns nil or [_posAGL, _obj, _kind, _meta] where _kind is 1 (building slot) or 2 (outdoor/terrain).
bcombat_fnc_find_cover_pos = {
	params [
		["_unit", objNull, [objNull]],
		["_enemy", objNull, [objNull]],
		["_dist", [40, 25], [[]]],
		["_area", [], [[]]]
	];

	if (isNull _unit) exitWith { nil };
	_dist params [["_r1", 40, [0]], ["_r2", 0, [0]]];
	if (_r1 <= 0 && { _r2 <= 0 }) exitWith { nil };

	private _grp = group _unit;
	private _p = getPosATL _unit;
	private _unitASL = getPosASL _unit;
	private _threatInfo = [_unit, _enemy] call bcombat_fnc_get_threat_anchor;
	_threatInfo params ["_hasAnchor", "_threatASL"];

	// If already hugging hard cover against the perceived threat (and not on a road), stay put.
	private _curCover = if (_hasAnchor && { (_unit nearRoads 5) isEqualTo [] }) then {
		[_unit, _threatASL, _enemy] call bcombat_fnc_unit_in_cover
	} else {
		[false, false, objNull, -1]
	};
	if (_curCover select 0) exitWith {
		if (bcombat_debug_enable && { 30 in bcombat_debug_levels }) then {
			[format ["bcombat_fnc_find_cover_pos() - ALREADY IN COVER: unit = %1, obj = %2", _unit, _curCover select 2], 30] call bcombat_fnc_debug;
		};
		nil
	};

	private _reservations = [_grp] call bcombat_fnc_cover_blacklist_purge;
	private _bestScore = 0;
	private _bestRet = nil;

	// 1. Enterable buildings (T5, bounded to nearest 4 houses).
	if (_r2 > 0) then {
		private _houses = (nearestObjects [_p, ["House"], _r2]) select {
			alive _x && { ((_x buildingPos 0) select 0) != 0 }
		};
		if (count _houses > 4) then { _houses resize 4; };

		{
			private _eval = [_x, _unit, _enemy, _area, _threatInfo, _reservations] call bcombat_fnc_building_position_eval;
			if (!isNil "_eval") then {
				_eval params ["_slotAGL", "_score", "_heightClass"];
				if (_score > _bestScore) then {
					_bestScore = _score;
					private _meta = createHashMapFromArray [
						["class", "hard"],
						["height", _heightClass],
						["threatASL", _threatASL],
						["score", _score]
					];
					_bestRet = [_slotAGL, _x, 1, _meta];
				};
			};
		} forEach _houses;
	};

	// 2. Outdoor hard obstacles + placed cover + wrecks + soft bushes (T4).
	if (_r1 > 0) then {
		// Deduplicate by true object identity (pushBackUnique), never hashValue (which collides for netId 0:0 / SP objects).
		private _hardObjs = [];

		{
			if (damage _x < 1) then { _hardObjs pushBackUnique _x; };
		} forEach (nearestTerrainObjects [_p, ["ROCK", "ROCKS", "WALL", "FENCE", "TREE", "SMALL TREE", "HIDE"], _r1, true]);

		{
			if (alive _x && { !(_x isKindOf "House") || { ((_x buildingPos 0) select 0) == 0 } }) then {
				_hardObjs pushBackUnique _x;
			};
		} forEach (_p nearObjects ["Static", _r1]);

		{
			if (!alive _x) then { _hardObjs pushBackUnique _x; };
		} forEach (nearestObjects [_p, ["LandVehicle", "Air"], _r1]);

		{
			if (!(_x isKindOf "WeaponHolder") && { !(_x isKindOf "WeaponHolderSimulated") }) then {
				_hardObjs pushBackUnique _x;
			};
		} forEach (_p nearObjects ["ThingX", _r1]);

		private _hardList = _hardObjs apply { [_unitASL distanceSqr (getPosASL _x), _x] };
		_hardList sort true;
		if (count _hardList > 16) then { _hardList resize 16; };

		{
			private _eval = [_x select 1, true, _unit, _enemy, _unitASL, _threatASL, _hasAnchor, _area, _grp, _reservations] call bcombat_fnc_cover_eval_outdoor;
			if (!isNil "_eval") then {
				private _score = _eval select 4;
				if (_score > _bestScore) then {
					_bestScore = _score;
					_bestRet = [_eval select 0, _eval select 1, _eval select 2, _eval select 3];
				};
			};
		} forEach _hardList;

		// Soft terrain bushes (only evaluated when threat direction is known and no close hard cover already won comfortably).
		if (_hasAnchor && { _bestScore < 18 }) then {
			private _bushes = nearestTerrainObjects [_p, ["BUSH"], _r1 min 20, true];
			if (count _bushes > 6) then { _bushes resize 6; };
			{
				private _eval = [_x, false, _unit, _enemy, _unitASL, _threatASL, _hasAnchor, _area, _grp, _reservations] call bcombat_fnc_cover_eval_outdoor;
				if (!isNil "_eval") then {
					private _score = _eval select 4;
					if (_score > _bestScore) then {
						_bestScore = _score;
						_bestRet = [_eval select 0, _eval select 1, _eval select 2, _eval select 3];
					};
				};
			} forEach _bushes;
		};

		// 3. Terrain defilade fallback in open terrain when no nearby hard cover scored well.
		if (_hasAnchor && { _bestScore < 30 }) then {
			private _defilade = [_unit, _unitASL, _threatASL, _r1, _area, _grp, _reservations] call bcombat_fnc_cover_find_defilade;
			if (!isNil "_defilade" && { (_defilade select 4) > _bestScore }) then {
				_bestScore = _defilade select 4;
				_bestRet = [_defilade select 0, _defilade select 1, _defilade select 2, _defilade select 3];
			};
		};
	};

	if (!isNil "_bestRet") exitWith {
		if (bcombat_debug_enable && { 30 in bcombat_debug_levels }) then {
			private _msg = format ["bcombat_fnc_find_cover_pos() - FOUND: unit = %1, ret = %2, score = %3", _unit, _bestRet, _bestScore];
			[_msg, 30] call bcombat_fnc_debug;
		};

		_bestRet
	};

	if (bcombat_debug_enable && { 30 in bcombat_debug_levels }) then {
		private _msg = format ["bcombat_fnc_find_cover_pos() - FAILED: unit = %1", _unit];
		[_msg, 30] call bcombat_fnc_debug;
	};

	nil
};
