// ----------------------------------------
// bCombat Library: cover.sqf
// ----------------------------------------

bcombat_fnc_building_position =
{
	private ["_building", "_unit", "_enemy", "_dist", "_ret", "_i"];
	
	_building	= _this select 0;
	_unit	= _this select 1;
	_enemy	= _this select 2;
	_dist = -1;
	_ret = nil;
	_i = 0;
	
	while { (_building buildingPos _i) select 0 != 0 } do 
	{ 
		_pos = _building buildingPos _i;
		
		if( _dist == -1 || _enemy distance _pos < _dist) then
		{
			_dist = _enemy distance _pos;
			_ret = _pos;
		};
		
		_i = _i + 1;
	};	

	_ret
};

bcombat_fnc_find_cover_pos = {

	private ["_unit", "_dist", "_grp", "_ret", "_n", "_p", "_pos", "_r1", "_r2", "_blacklist", "_objects"];

	_unit = _this select 0;
	_enemy = _this select 1;
	_dist = _this select 2; 
	_grp = group _unit;
	_ret = nil;
			
	_p = (getPosATL _unit);
	_r1 = _dist select 0;
	_r2 = _dist select 1;
	
	_blacklist = [_grp] call bcombat_fnc_cover_blacklist_purge;
	_objects = [];
	
	if( _r2 > 0) then {
		_objects = nearestObjects [_p, ["HOUSE"], _r2] + (nearestObjects [_p, [], _r1 ]) -  (_unit nearTargets _r1) -  (_p nearObjects _r1 )  -  (_p nearroads _r1) - _blacklist; 
	} else {
		_objects = (nearestObjects [_p, [], _r1 ]) - (nearestObjects [_p, ["HOUSE"], _r1]) - (_unit nearTargets _r1) -  (_p nearObjects _r1 )  -  (_p nearroads _r1) - _blacklist; 
	};
	
	Scopename "bcombat_fnc_find_cover_pos_loop";
	
	if (count _objects > 0) then 
	{
		{
			private ["_bbox", "_dx", "_dy", "_dz", "_min", "_max", "_msg"];
			
			if ( _x isKindOf "HOUSE" && (_x buildingPos 0) select 0 != 0 ) then
			{
				// blacklisting
				private ["_r", "_offset"];
				
				_r = [_x, _unit, _enemy ] call bcombat_fnc_building_position;
				
				if( _blacklist find (str _r) == -1 ) then
				{
					if( _unit distance _r < 5) then	// too near, skip all
					{
						BreakTo "bcombat_fnc_find_cover_pos_loop";
					};
					
					_ret = [_r, _x, 1];

					BreakTo "bcombat_fnc_find_cover_pos_loop";
				};
				// end blacklisting
			}
			else
			{
				_bbox = boundingBoxReal _x;
				
				_dx = ((_bbox select 1) select 0) - ((_bbox select 0) select 0);
				_dy = ((_bbox select 1) select 1) - ((_bbox select 0) select 1);
				_dz = ((_bbox select 1) select 2) - ((_bbox select 0) select 2);
				_min = (_dx min _dy);
				_max = (_dx max _dy);
				
				if(  ((getPosATL _x) select 2) < 0.2 
					&& { _dz > 1.5 }
					&& { _dz < 30 }
					&& { _min >= 0.3 }
					&& { _max > 1 }
					&& { _max / _min < 3.5 }
					// && { count ( nearestObjects [ (getPosATL _x), ["CaManBase"], 5] ) == 0 }
				) then // !(_x isKindOf "CaManBase") &&
				{
					// blacklisting
					private ["_r", "_offset"];
					
					_r = (getPosATL _x);
					
					if( _unit distance _r < 5) then	// too near, skip all
					{
						BreakTo "bcombat_fnc_find_cover_pos_loop";
					};
					
					if( _blacklist find (str _r) == -1 ) then
					{
						_ret = [_r, _x, 2];
						
						BreakTo "bcombat_fnc_find_cover_pos_loop";
					};

					// end blacklisting
				};
			};
			
		} foreach _objects;
	};

	
	if( !isNil "_ret") then { 
	
		if( bcombat_debug_enable ) then {
			_msg = format["bcombat_fnc_find_cover_pos() - FOUND: unit = %1, ret = %2, blacklist = %3", _unit, _ret, _blacklist];
			[ _msg, 30 ] call bcombat_fnc_debug;   
		};

		_ret 
	
	} else { 

		if( bcombat_debug_enable ) then {
			_msg = format["bcombat_fnc_find_cover_pos() - FAILED: unit = %1", _unit];
			[ _msg, 30 ] call bcombat_fnc_debug;   
		};
		
		nil 
	};
};

// Encapsulated group cover blacklist (lazy-purges expired entries on read/add).
bcombat_fnc_cover_blacklist_purge = {
	private _target = if (_this isEqualType []) then { _this param [0, grpNull] } else { _this };
	private _grp = if (_target isEqualType grpNull) then { _target } else { group _target };

	if (isNull _grp) exitWith { [] };

	private _array = _grp getVariable ["bcombat_cover_blacklist", []];
	if (count _array > 0) then {
		private _filtered = [];
		for "_n" from 0 to (count _array) - 2 step 2 do {
			if ((_array select (_n + 1)) >= time) then {
				_filtered pushBack (_array select _n);
				_filtered pushBack (_array select (_n + 1));
			};
		};
		_array = _filtered;
		_grp setVariable ["bcombat_cover_blacklist", _array];
	};

	_array
};

bcombat_fnc_cover_blacklist_add = {
	params ["_unitOrGroup", "_pos", ["_ttl", 15, [0]]];

	private _grp = if (_unitOrGroup isEqualType grpNull) then { _unitOrGroup } else { group _unitOrGroup };
	if (isNull _grp) exitWith { [] };

	private _array = [_grp] call bcombat_fnc_cover_blacklist_purge;
	_array pushBack (str _pos);
	_array pushBack (time + _ttl);
	_grp setVariable ["bcombat_cover_blacklist", _array];

	_array
};

bcombat_fnc_cover_blacklist_has = {
	params ["_unitOrGroup", "_pos"];

	private _grp = if (_unitOrGroup isEqualType grpNull) then { _unitOrGroup } else { group _unitOrGroup };
	if (isNull _grp) exitWith { false };

	private _array = [_grp] call bcombat_fnc_cover_blacklist_purge;
	(str _pos) in _array
};

// Compatibility alias for legacy `_unit call bcombat_fnc_blacklist_purge` callers.
bcombat_fnc_blacklist_purge = {
	_this call bcombat_fnc_cover_blacklist_purge
};
