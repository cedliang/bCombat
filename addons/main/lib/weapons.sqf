// ----------------------------------------
// bCombat Library: weapons.sqf
// ----------------------------------------

bcombat_weapon_max_range =
{
	private ["_unit", "_weapon", "_max"];
	
	_unit = _this select 0;
	_weapon = currentWeapon _unit;//format["%1", currentWeapon _unit];
	
	if( _weapon == "" ) then {
		_weapon = format["%1", primaryWeapon _unit];
	};

	_max = getNumber(configFile >> "cfgWeapons" >> _weapon >> "Single" >> "maxRange" );
	
	if(_max < 50) then { 
		_max = getNumber(configFile >> "cfgWeapons" >> _weapon >> "far_optic2" >> "maxRange" ); 
	};
	
	if(_max < 50) then { 
		_max = getNumber(configFile >> "cfgWeapons" >> _weapon >> "far_optic1" >> "maxRange" ); 
	};
	
	if(_max < 50) then { 
		//player globalchat format["%1 %2", _weapon, getNumber(configFile >> "cfgWeapons" >> _weapon  )];
		if( _weapon == primaryWeapon _unit) then { _max = 500; };
	};

	//diag_log format["error: %1  [%2] %3 %4 %5 - %6", _unit,  currentweapon _unit, side _unit, behaviour _unit,  primaryweapon _unit, getNumber(configFile >> "cfgWeapons" >> _weapon >> "Single" >> "maxRange" ) ];
	(_max  * 1.0 * (skill _unit ^ 0.15)) max 50
};

bcombat_fnc_weapon_is_silenced = {

	private ["_unit", "_weapon", "_items", "_ret"];

	_unit  = _this select 0; 
	_weapon  = _this select 1; 
	_ret = false;

	if ( _weapon == primaryWeapon _unit ) then
	{
		_items = primaryWeaponItems _unit;
		
		if ( !isNil "_items" ) then
		{
			if ("muzzle_snds_H" in _items || 
				"muzzle_snds_L" in _items || 
				"muzzle_snds_acp" in _items
			) then { _ret = true; };
		};
	}
	else
	{
		if (_weapon == handgunWeapon _unit) then
		{
			_items = handgunItems _unit;
			
			if ("muzzle_snds_L" in _items || 
				"muzzle_snds_H" in _items || 
				"muzzle_snds_acp" in _items
			) then { _ret = true; };
		};
	};
	
	_ret
};

bcombat_fnc_is_mgun =
{
	private ["_gun", "_ret", "_d"];

	_gun = _this select 0;
	_ret = false;
	
	_d = getNumber (configFile >> "CfgWeapons" >> format["%1", _gun]  >> "aidispersioncoefx") ;
	
	if(_d > 10) then { _ret = true; };

	_ret
};

bcombat_fnc_set_firemode = {

	private ["_unit", "_enemy ", "_dist", "_weapon", "_ammo"];
	
	_unit = _this select 0;
	_enemy = _this select 1;
	_dist = _unit distance _enemy;
	_weapon = currentWeapon player;
	_ammo = _unit ammo _weapon;
	
	_unit setAmmo [_weapon, 0];
	_unit forceWeaponFire [_weapon, "Single"];//"FullAuto"
	_unit setAmmo [_weapon, _ammo];
};
