// ----------------------------------------
// bCombat Library: weapons.sqf
// ----------------------------------------
// Cached weapon/config queries and dynamic throwable muzzle resolution.

bcombat_cache_weapon_range = createHashMap;
bcombat_cache_optic_type = createHashMap;
bcombat_cache_silencer = createHashMap;
bcombat_cache_mgun = createHashMap;
bcombat_cache_throwable_class = createHashMap;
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

// Classifies a throwable magazine as "frag", "smoke" or "" (anything else: chemlights, IR strobes, stones,
// modded items), cached per magazine for the mission.
bcombat_fnc_throwable_class = {
	params [["_magazine", "", [""]]];

	private _class = bcombat_cache_throwable_class get _magazine;
	if (!isNil "_class") exitWith { _class };

	_class = "";
	private _ammo = getText (configFile >> "CfgMagazines" >> _magazine >> "ammo");
	if (_ammo != "") then {
		private _ammoCfg = configFile >> "CfgAmmo" >> _ammo;
		if (_ammo isKindOf ["SmokeShell", configFile >> "CfgAmmo"]) then {
			if (
				!(_ammo isKindOf ["Chemlight_base", configFile >> "CfgAmmo"])
				&& { !(_ammo isKindOf ["IRStrobeBase", configFile >> "CfgAmmo"]) }
				&& { toLower (getText (_ammoCfg >> "simulation")) in ["shotsmokex", "shotsmoke"] }
			) then {
				_class = "smoke";
			};
		} else {
			if (
				_ammo isKindOf ["GrenadeHand", configFile >> "CfgAmmo"]
				&& { getNumber (_ammoCfg >> "indirectHit") >= 2 }
			) then {
				_class = "frag";
			};
		};
	};

	bcombat_cache_throwable_class set [_magazine, _class];
	_class
};

// Finds a carried throwable of the given type ("frag" or "smoke") through the engine's `throwables` list.
// Returns [magazine, muzzle], or [] when the unit carries none. `throwables` reports the muzzle that throws
// each magazine (e.g. "SmokeShellRedMuzzle"); entries without a muzzle are skipped. A carried match on
// _preferMuzzle wins, so a queued throw keeps the muzzle its decision saw.
bcombat_fnc_find_throwable = {
	params [["_unit", objNull, [objNull]], ["_type", "frag", [""]], ["_preferMuzzle", "", [""]]];

	if (isNull _unit) exitWith { [] };

	private _matches = (throwables _unit) select {
		(_x select 1) != "" && { ([_x select 0] call bcombat_fnc_throwable_class) == _type }
	};
	if (_matches isEqualTo []) exitWith { [] };

	private _i = 0 max (_matches findIf { (_x select 1) == _preferMuzzle });
	[(_matches select _i) select 0, (_matches select _i) select 1]
};

// The muzzle of a carried throwable of the given type, or "" when the unit carries none.
bcombat_fnc_find_throwable_muzzle = {
	params [["_unit", objNull, [objNull]], ["_type", "frag", [""]]];
	([_unit, _type] call bcombat_fnc_find_throwable) param [1, ""]
};
