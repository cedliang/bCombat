// Opt-in bounded diagnostic port of reachable-cover selector J onto e98f9f6.
// Active ONLY for units marked CP_arm == "J" inside scene_aj_diag.sqf.
// Units in arm "A" execute unmodified stock bcombat_fnc_cover_eval_outdoor.
// Mirrors docs/research/probes/reachable_cover/{rank.sqf,reduce.sqf} (3 behind-end
// depths [0.40, 0.90, 0.12], 0.50 m normal short-stop check, one-object search allowance,
// footprint penalty on stock approach bonus, and single local end-box sweep).

CP_j_installed = false;
CP_j_allowance = 0;

CP_j_install = {
	if (CP_j_installed || { isNil "bcombat_fnc_cover_eval_outdoor" }) exitWith {};
	CP_j_installed = true;

	CP_j_orig_collect = bcombat_fnc_cover_collect;
	bcombat_fnc_cover_collect = {
		CP_j_allowance = 1;
		_this call CP_j_orig_collect
	};

	CP_j_orig_eval = bcombat_fnc_cover_eval_outdoor;
	bcombat_fnc_cover_eval_outdoor = {
		params ["_obj", "_isHardSource", "_unit", "_enemy", "_unitASL", "_threatASL", "_hasAnchor", "_area", "_grp", "_reservations", ["_maxTravel", 0], ["_ctx", []]];

		private _stock = _this call CP_j_orig_eval;
		private _hasStock = !isNil "_stock";
		if ((_unit getVariable ["CP_arm", "A"]) != "J") exitWith { if (_hasStock) then { _stock } else { nil } };
		if (!_isHardSource || { !_hasAnchor } || { _maxTravel <= 0 } || { isNull _obj }) exitWith { if (_hasStock) then { _stock } else { nil } };
		if (CP_j_allowance <= 0 || { !bcombat_allow_direct_hop }) exitWith { if (_hasStock) then { _stock } else { nil } };
		if (_unitASL distance2D (getPosASL _obj) >= 12) exitWith { if (_hasStock) then { _stock } else { nil } };
		if (vectorMagnitude velocity _unit >= bcombat_hop_moving_speed) exitWith { if (_hasStock) then { _stock } else { nil } };
		if ((([_unit] call bcombat_fnc_hop_eligibility) select 0) != "") exitWith { if (_hasStock) then { _stock } else { nil } };

		private _isBushModel = (toLower ((getModelInfo _obj) param [1, ""])) find "\bush\" >= 0;
		if (_isBushModel) exitWith { if (_hasStock) then { _stock } else { nil } };

		private _bbox = boundingBoxReal [_obj, "FireGeometry"];
		_bbox params ["_bMin", "_bMax"];
		private _dx = (_bMax select 0) - (_bMin select 0);
		private _dy = (_bMax select 1) - (_bMin select 1);
		private _dz = (_bMax select 2) - (_bMin select 2);
		if (_dx <= 0.05 || { _dy <= 0.05 } || { _dz <= 0.05 }) exitWith { if (_hasStock) then { _stock } else { nil } };

		private _minDim = _dx min _dy;
		private _maxDim = _dx max _dy;
		private _isElongated = _maxDim >= 2.0 && { (_maxDim / (_minDim max 0.05)) >= 2.0 };
		if (!_isElongated || { _minDim < 0.12 }) exitWith { if (_hasStock) then { _stock } else { nil } };

		private _cx = ((_bMin select 0) + (_bMax select 0)) * 0.5;
		private _cy = ((_bMin select 1) + (_bMax select 1)) * 0.5;
		private _axis = [1, 0] select (_dx >= _dy);
		private _long = [_cx, _cy] select _axis;
		private _across = [_cy, _cx] select _axis;
		private _threat = _obj worldToModel (ASLToAGL _threatASL);
		private _end = [-1, 1] select ((_threat select _axis) < _long);
		private _side = [-1, 1] select ((_threat select (1 - _axis)) < _across);
		private _here = _obj worldToModel (ASLToAGL _unitASL);

		if (
			(((_here select (1 - _axis)) - _across) * _side >= -0.5 * _minDim)
			|| { abs ((_here select _axis) - _long) > 0.5 * _maxDim }
		) exitWith { if (_hasStock) then { _stock } else { nil } };

		// Consume the one-object per-search allowance.
		CP_j_allowance = 0;

		// Adjust stock backup score if its approach bonus is blocked by this object's Geometry footprint.
		private _backupScore = 0;
		if (_hasStock) then {
			private _backup = _stock;
			_backupScore = _backup select 4;
			private _bMeta = _backup select 3;
			private _bParts = _bMeta getOrDefault ["parts", []];
			private _bBonus = _bParts param [1, 0];
			if ((_bMeta getOrDefault ["height", ""]) == "full" && { _bBonus > 0 }) then {
				private _bCandASL = AGLToASL (_backup select 0);
				private _app = _bCandASL vectorAdd (vectorNormalized (_unitASL vectorDiff _bCandASL));
				_app set [2, getTerrainHeightASL _app];
				(boundingBoxReal [_obj, "Geometry"]) params ["_gMn", "_gMx"];
				if !([_unit, _app, _bCandASL, 0, [[_obj, _gMn, _gMx, -1e4, 1e4]], true] call bcombat_fnc_hop_boxes_clear) then {
					_backupScore = _backupScore - _bBonus;
				};
			};
		};

		private _originW = _obj modelToWorldWorld [0, 0, 0];
		private _dir = [0, 0, 0];
		_dir set [1 - _axis, -_side];
		private _normal = (_obj modelToWorldWorld _dir) vectorDiff _originW;
		_normal set [2, 0];
		private _normalUnit = vectorNormalized _normal;
		private _shortVec = _normalUnit vectorMultiply 0.50;

		private _bestJ = nil;
		private _bestJScore = _backupScore;
		private _bestJIdx = -1;

		{
			private _depth = _x;
			private _idx = _forEachIndex;
			private _pos = [_cx, _cy, _bMin select 2];
			_pos set [_axis, _long + _end * (0.5 * _maxDim + 0.70)];
			_pos set [1 - _axis, _across + _side * (0.5 * _minDim + _depth)];
			private _candASL = _obj modelToWorldWorld _pos;
			_candASL set [2, getTerrainHeightASL _candASL];

			if (surfaceIsWater _candASL) then { continue };
			if (((surfaceNormal _candASL) select 2) < 0.70) then { continue };
			private _candAGL = ASLToAGL _candASL;
			if (_area isNotEqualTo [] && { !(_candAGL inArea _area) }) then { continue };
			private _d2 = _unitASL distance2D _candASL;
			if (_d2 < 1.2 || { _d2 > 12 } || { _unitASL distance _candASL > _maxTravel }) then { continue };
			if ([_grp, _candASL, _reservations] call bcombat_fnc_cover_is_reserved) then { continue };
			if ([_candASL, _unit] call bcombat_fnc_cover_is_occupied) then { continue };
			if !([_candASL, _unit] call bcombat_fnc_cover_pos_clear) then { continue };

			if !([_candASL, 0.60, _threatASL, _unit, _enemy, true] call bcombat_fnc_cover_destination_protected) then { continue };
			if !([_candASL, 1.35, _threatASL, _unit, _enemy, true] call bcombat_fnc_cover_destination_protected) then { continue };

			// Short-stop estimate 0.50 m along face normal must also have full hard protection.
			private _short = _candASL vectorAdd _shortVec;
			_short set [2, getTerrainHeightASL _short];
			if !(
				[_short, 0.60, _threatASL, _unit, _enemy, true] call bcombat_fnc_cover_destination_protected
				&& { [_short, 1.35, _threatASL, _unit, _enemy, true] call bcombat_fnc_cover_destination_protected }
			) then { continue };

			private _parts = [];
			private _sc = [_unitASL, _candASL, _threatASL, true, "hard", "full", false, bcombat_cover_approach_bonus, true, _ctx, _parts] call bcombat_fnc_cover_score;
			if (_sc > _bestJScore) then {
				_bestJScore = _sc;
				_bestJIdx = _idx;
				private _meta = createHashMapFromArray [
					["class", "hard"], ["height", "full"], ["threatASL", _threatASL],
					["score", _sc], ["parts", _parts], ["jIdx", _idx]
				];
				_bestJ = [_candAGL, _obj, 2, _meta, _sc];
			};
		} forEach [0.40, 0.90, 0.12];

		if (isNil "_bestJ") exitWith { if (_hasStock) then { _stock } else { nil } };

		// Confirm single local end-box sweep across the projected end.
		private _last = AGLToASL (_bestJ select 0);
		private _length = 0.40 + _minDim + ([0.40, 0.90, 0.12] select _bestJIdx);
		private _from = _last vectorAdd (_normalUnit vectorMultiply _length);
		_from set [2, getTerrainHeightASL _from];
		if !([_unit, _from, _last, 0.40] call bcombat_fnc_hop_boxes_clear) exitWith {
			private _id = _unit getVariable ["CP_id", -1];
			if (_id >= 0) then {
				["jReject", _id, (time - CP_t0) call CP_round3, _bestJIdx, "end blocked"] call CP_log;
			};
			if (_hasStock) then { _stock } else { nil }
		};

		private _id = _unit getVariable ["CP_id", -1];
		if (_id >= 0) then {
			private _uOrg = _unit getVariable ["CP_origin", [0,0,0]];
			["jAdd", _id, (time - CP_t0) call CP_round3, _bestJIdx, _bestJScore call CP_round2,
				_backupScore call CP_round2, [_last vectorDiff _uOrg] call CP_vecRound] call CP_log;
		};
		_bestJ
	};
};

CP_j_uninstall = {
	if (!CP_j_installed) exitWith {};
	bcombat_fnc_cover_collect = CP_j_orig_collect;
	bcombat_fnc_cover_eval_outdoor = CP_j_orig_eval;
	CP_j_installed = false;
};
