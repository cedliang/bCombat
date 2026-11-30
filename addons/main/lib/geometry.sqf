// ----------------------------------------
// bCombat Library: geometry.sqf
// ----------------------------------------

bcombat_fnc_knprec = {

	private ["_enemy"];
	
	_enemy = _this select 1;

	((_this select 0) getHideFrom _enemy) distance _enemy
};

bcombat_fnc_is_visible = {

	private [ "_o1", "_o2", "_ret" ];
	
	_o1 = _this select 0;
	_o2 = _this select 1;
	_ret = true;
	
	if( terrainintersectasl [eyepos _o1, eyepos _o2] ) then { 
		_ret = false; 
	} 
	else 
	{ 
		if( lineintersects [eyepos _o1, eyepos _o2, _o1, _o2] ) then 
		{ 
			if( _o1 distance _o2 < 150 ) then 
			{ 
				if(lineintersects [aimpos _o1, aimpos _o2, _o1, _o2]) then
				{
					_ret = false; 
				}
			}
			else
			{
				_ret = false; 
			};
		};
	};

	_ret
};

bcombat_fnc_is_visible_head = {

	private [ "_o1", "_o2", "_dist", "_ret" ];
	
	_o1 = _this select 0;
	_o2 = _this select 1;
	_dist = _o1 distance _o2;
	_ret = true;
	
	if( terrainintersectasl [eyepos _o1, aimpos _o2] ) then 
	{ 
		_ret = false; 
	} 
	else 
	{ 
		if(lineintersects [eyepos _o1, aimpos _o2, _o1, _o2]) then
		{
			_ret = false; 
		};
	};

	_ret
};

bcombat_fnc_is_visible_simple = {

	private [ "_o1", "_o2", "_dist", "_ret" ];
	
	_o1 = _this select 0;
	_o2 = _this select 1;
	_dist = _o1 distance _o2;
	_ret = true;
	
	if( terrainintersectasl [aimpos _o1, aimpos _o2] ) then { 
		_ret = false; 
	} 
	else 
	{ 
		if(lineintersects [aimpos _o1, aimpos _o2, _o1, _o2]) then
		{
			_ret = false; 
		};
	};

	_ret
};

bcombat_fnc_speed = {
	[0,0] distance (velocity (_this select 0))
};

bcombat_fnc_relativeDirTo_signed = { // (-180 to 180)

	private ["_posA","_posB","_dir"];

	_posA = getPosATL (_this select 0);
	_posB = getPosATL (_this select 1);

	_dir = (((_posB select 0) - (_posA select 0)) atan2 ((_posB select 1) - (_posA select 1)) - getdir (_this select 0))  % 360;

	if (_dir < -180) then { _dir = _dir + 360 };
	if (_dir > 180) then {_dir = _dir - 360};
	
	_dir
};

bcombat_fnc_relativeDirTo = { // (0 to 180)
	abs (_this call bcombat_fnc_relativeDirTo_signed)
};

bcombat_fnc_random_pos = {
	private ["_pos", "_radius", "_ret"];
	
	_pos = _this select 0;
	_radius = _this select 1;
	
	[ (_pos select 0) - _radius + random ( _radius * 2), (_pos select 1) - _radius + random ( _radius * 2), (_pos select 2)  ]
};

bcombat_fnc_visibility_multiplier  = {

	private [ "_maxdist", "_items" ];
	
	_maxdist = 1;
	_items = assignedItems _this;

	if( sunOrMoon == 0 ) then
	{ 
		if( "NVGoggles" in _items
			|| "NVGoggles_OPFOR" in _items
			|| "NVGoggles_INDEP" in _items
		) then {
	
			_maxdist = 0.8;
		} else {
			_maxdist = 0.5; //( 0.65 * ( moonIntensity ) ) max .1;
		};
	};
	
	// player globalchat format["%6, ---> %1 [%2] [%3] [%4] [%5]", ( _maxdist * ( 1 - ( fog ^ 2 ) / 2 ) * ( skill _unit ^ 0.5 ) ) max 0.1, sunormoon, fog, skill _unit, moonintensity, _unit ];
	( _maxdist * ( 1 - ( fog ^ 2 ) / 2 ) ) max 0.1
	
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
