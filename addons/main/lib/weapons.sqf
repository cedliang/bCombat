// ----------------------------------------
// bCombat Library: weapons.sqf
// ----------------------------------------
// Cached weapon/config queries and dynamic throwable muzzle resolution.

bcombat_cache_weapon_range = createHashMap;
bcombat_cache_optic_type = createHashMap;
bcombat_cache_silencer = createHashMap;
bcombat_cache_mgun = createHashMap;
bcombat_cache_throw_muzzles = createHashMap;
bcombat_cache_suppressed_bullet = createHashMap;

bcombat_fnc_weapon_max_range = {
	params [["_unit", objNull, [objNull]]];

	if (isNull _unit) exitWith { 50 };

	private _weapon = currentWeapon _unit;
	if (_weapon == "") then {
		_weapon = primaryWeapon _unit;
	};
	if (_weapon == "") exitWith { 50 };

	private _optic = (_unit weaponAccessories _weapon) param [2, ""];
	private _opticType = 0;
	if (_optic != "") then {
		_opticType = bcombat_cache_optic_type get _optic;
		if (isNil "_opticType") then {
			_opticType = ((getNumber (configFile >> "CfgWeapons" >> _optic >> "ItemInfo" >> "opticType")) max 0) min 2;
			bcombat_cache_optic_type set [_optic, _opticType];
		};
	};

	private _ranges = bcombat_cache_weapon_range get _weapon;

	if (isNil "_ranges") then {
		private _weaponCfg = configFile >> "CfgWeapons" >> _weapon;
		private _modes = getArray (_weaponCfg >> "modes");
		private _max0 = 0;
		private _max1 = 0;
		private _max2 = 0;
		private _maxAny = 0;

		{
			private _modeCfg = if (_x == "this") then { _weaponCfg } else { _weaponCfg >> _x };
			private _range = getNumber (_modeCfg >> "maxRange");
			private _reqOptic = getNumber (_modeCfg >> "requiredOpticType");

			if (_range > _maxAny) then { _maxAny = _range; };
			if (_reqOptic <= 0 && { _range > _max0 }) then { _max0 = _range; };
			if (_reqOptic <= 1 && { _range > _max1 }) then { _max1 = _range; };
			if (_reqOptic <= 2 && { _range > _max2 }) then { _max2 = _range; };
		} forEach _modes;

		if (_max0 < 50 && { _maxAny >= 50 }) then {
			_max0 = _maxAny;
		};
		_max1 = _max1 max _max0;
		_max2 = _max2 max _max1;

		_ranges = [_max0, _max1, _max2];
		bcombat_cache_weapon_range set [_weapon, _ranges];
	};

	private _max = _ranges select _opticType;

	if (_max < 50 && { _weapon == primaryWeapon _unit }) then {
		_max = 500;
	};

	(_max * ((skill _unit) ^ 0.15)) max 50
};

// Compatibility alias for legacy callers.
bcombat_weapon_max_range = bcombat_fnc_weapon_max_range;

bcombat_fnc_weapon_is_silenced = {
	params [["_unit", objNull, [objNull]], ["_weapon", "", [""]]];

	if (isNull _unit || { _weapon == "" }) exitWith { false };

	private _muzzle = (_unit weaponAccessories _weapon) param [0, ""];
	if (_muzzle == "") exitWith { false };

	private _cached = bcombat_cache_silencer get _muzzle;
	if (!isNil "_cached") exitWith { _cached };

	private _itemInfo = configFile >> "CfgWeapons" >> _muzzle >> "ItemInfo";
	private _ammoCoef = _itemInfo >> "AmmoCoef";
	private _isSilenced = (getNumber (_itemInfo >> "soundTypeIndex") > 0)
		|| { isNumber (_ammoCoef >> "audibleFire") && { getNumber (_ammoCoef >> "audibleFire") < 0.5 } };

	bcombat_cache_silencer set [_muzzle, _isSilenced];
	_isSilenced
};

bcombat_fnc_is_mgun = {
	params [["_gun", "", [""]]];

	if (_gun == "") exitWith { false };

	private _cached = bcombat_cache_mgun get _gun;
	if (!isNil "_cached") exitWith { _cached };

	private _isMgun = (([_gun] call BIS_fnc_itemType) param [1, ""]) == "MachineGun";
	bcombat_cache_mgun set [_gun, _isMgun];
	_isMgun
};

bcombat_fnc_is_bullet_ammo = {
	params [["_ammoClass", "", [""]]];

	if (_ammoClass == "") exitWith { false };

	private _cached = bcombat_cache_suppressed_bullet get _ammoClass;
	if (!isNil "_cached") exitWith { _cached };

	private _ammoCfg = configFile >> "CfgAmmo" >> _ammoClass;
	private _isBullet = isClass _ammoCfg
		&& { !(_ammoClass isKindOf ["GrenadeCore", configFile >> "CfgAmmo"]) }
		&& { !(_ammoClass isKindOf ["Grenade", configFile >> "CfgAmmo"]) }
		&& { !(_ammoClass isKindOf ["SmokeShell", configFile >> "CfgAmmo"]) }
		&& {
			_ammoClass isKindOf ["BulletCore", configFile >> "CfgAmmo"]
				|| { toLower (getText (_ammoCfg >> "simulation")) == "shotbullet" }
		};

	bcombat_cache_suppressed_bullet set [_ammoClass, _isBullet];
	_isBullet
};

// Dynamically resolves a Throw muzzle ("frag" or "smoke") matching the unit's current magazines.
// Populates bcombat_cache_throw_muzzles once per mission from CfgWeapons >> "Throw" >> "muzzles".
bcombat_fnc_find_throwable_muzzle = {
	params [["_unit", objNull, [objNull]], ["_type", "frag", [""]]];

	if (isNull _unit) exitWith { "" };

	if !("frag" in bcombat_cache_throw_muzzles) then {
		private _throwCfg = configFile >> "CfgWeapons" >> "Throw";
		private _fragEntries = [];
		private _smokeEntries = [];

		{
			private _muzzle = _x;
			private _mags = getArray (_throwCfg >> _muzzle >> "magazines");
			private _fragMags = [];
			private _smokeMags = [];

			{
				private _ammo = getText (configFile >> "CfgMagazines" >> _x >> "ammo");
				if (_ammo != "") then {
					private _ammoCfg = configFile >> "CfgAmmo" >> _ammo;
					if (_ammo isKindOf ["SmokeShell", configFile >> "CfgAmmo"]) then {
						if (
							!(_ammo isKindOf ["Chemlight_base", configFile >> "CfgAmmo"])
							&& { !(_ammo isKindOf ["IRStrobeBase", configFile >> "CfgAmmo"]) }
							&& { toLower (getText (_ammoCfg >> "simulation")) in ["shotsmokex", "shotsmoke"] }
						) then {
							_smokeMags pushBack _x;
						};
					} else {
						if (
							_ammo isKindOf ["GrenadeHand", configFile >> "CfgAmmo"]
							&& { getNumber (_ammoCfg >> "indirectHit") >= 2 }
						) then {
							_fragMags pushBack _x;
						};
					};
				};
			} forEach _mags;

			if (_fragMags isNotEqualTo []) then {
				_fragEntries pushBack [_muzzle, _fragMags];
			};
			if (_smokeMags isNotEqualTo []) then {
				_smokeEntries pushBack [_muzzle, _smokeMags];
			};
		} forEach (getArray (_throwCfg >> "muzzles"));

		bcombat_cache_throw_muzzles set ["frag", _fragEntries];
		bcombat_cache_throw_muzzles set ["smoke", _smokeEntries];
	};

	private _unitMags = magazines _unit;
	if (_unitMags isEqualTo []) exitWith { "" };

	private _entries = bcombat_cache_throw_muzzles getOrDefault [_type, []];
	private _found = "";

	{
		_x params ["_muzzle", "_mags"];
		if ((_mags findIf { _x in _unitMags }) != -1) exitWith {
			_found = _muzzle;
		};
	} forEach _entries;

	_found
};
