// ----------------------------------------
// bCombat Library: geometry.sqf
// ----------------------------------------
// Visibility raycasts, bearings, speed, perception, and reveal helpers.

bcombat_fnc_knprec = {
	params [["_unit", objNull, [objNull]], ["_enemy", objNull, [objNull]]];
	(_unit getHideFrom _enemy) distance _enemy
};

bcombat_fnc_is_visible = {
	params [["_o1", objNull, [objNull]], ["_o2", objNull, [objNull]]];

	private _eye1 = eyePos _o1;
	private _eye2 = eyePos _o2;

	if (terrainIntersectASL [_eye1, _eye2]) exitWith { false };

	if (lineIntersects [_eye1, _eye2, _o1, _o2]) exitWith {
		if ((_o1 distanceSqr _o2) < 22500) then {
			!(lineIntersects [aimPos _o1, aimPos _o2, _o1, _o2])
		} else {
			false
		};
	};

	true
};

bcombat_fnc_is_visible_head = {
	params [["_o1", objNull, [objNull]], ["_o2", objNull, [objNull]]];

	private _eye1 = eyePos _o1;
	private _aim2 = aimPos _o2;

	!(terrainIntersectASL [_eye1, _aim2]) && { !(lineIntersects [_eye1, _aim2, _o1, _o2]) }
};

bcombat_fnc_is_visible_simple = {
	params [["_o1", objNull, [objNull]], ["_o2", objNull, [objNull]]];

	private _aim1 = aimPos _o1;
	private _aim2 = aimPos _o2;

	!(terrainIntersectASL [_aim1, _aim2]) && { !(lineIntersects [_aim1, _aim2, _o1, _o2]) }
};

bcombat_fnc_speed = {
	params [["_unit", objNull, [objNull]]];
	vectorMagnitude (velocity _unit)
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
	private _prc = _p distance _enemy;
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

		_unit reveal [_enemy, _rv max 0.01];

		if (_dist > 0 && { _prc / _dist < 0.5 } && { !([_unit] call bcombat_fnc_has_task) }) then {
			_unit glanceAt _p;

			if !(behaviour _unit in ["COMBAT", "STEALTH"]) then {
				_unit doWatch _p;
			};
		};
	};
};
