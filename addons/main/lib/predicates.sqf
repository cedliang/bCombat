// ----------------------------------------
// bCombat Library: predicates.sqf
// ----------------------------------------

bcombat_player_positions = [];

bcombat_player_positions_until = -1;

bcombat_fnc_get_player_positions = {
	if (time < bcombat_player_positions_until) exitWith {
		bcombat_player_positions
	};

	private _positions = if (!isMultiplayer) then {
		if (!isNull player && { !(player isKindOf "VirtualMan_F") }) then {
			[getPosASL player]
		} else {
			[]
		}
	} else {
		private _res = [];
		{
			if (!(_x isKindOf "VirtualMan_F")) then {
				_res pushBack (getPosASL _x);
			};
		} forEach allPlayers;
		_res
	};

	bcombat_player_positions = _positions;
	bcombat_player_positions_until = time + bcombat_features_clock;
	_positions
};

bcombat_fnc_is_near_player = {
	params ["_unit", "_distance"];

	if (_distance < 0) exitWith { true };

	private _unitPos = getPosASL _unit;
	private _distanceSqr = _distance * _distance;

	((call bcombat_fnc_get_player_positions) findIf {
		_unitPos distanceSqr _x < _distanceSqr
	}) >= 0
};

bcombat_fnc_is_in_detail_range = {
	params ["_unit"];

	if (bcombat_degradation_distance < 0) exitWith { true };

	private _cache = _unit getVariable "bcombat_degradation_cache";
	if (
		isNil "_cache"
		|| { time >= (_cache select 1) }
		|| { (_cache select 2) != bcombat_degradation_distance }
	) then {
		private _inRange = [_unit, bcombat_degradation_distance] call bcombat_fnc_is_near_player;
		_cache = [_inRange, time + bcombat_features_clock, bcombat_degradation_distance];
		_unit setVariable ["bcombat_degradation_cache", _cache];
	};

	_cache select 0
};

bcombat_fnc_in_player_group = {
	params ["_unit"];
	((units group _unit) findIf { isPlayer _x }) >= 0
};

bcombat_fnc_is_active = {	// bCombat is on, unit is man, alive, activated and on foot
	params [["_unit", objNull, [objNull]]];

	if (isNull _unit) exitWith { false };

	private _ret = false;

	if (
		bcombat_enable
		&& { !isNil "bcombat_init_done" }
		&& { _unit getVariable ["bcombat_init_done", false] }
		&& { alive _unit }
		&& { local _unit }
		&& { simulationEnabled _unit }
		&& { (vehicle _unit) isKindOf "CAManBase" }
		&& { str (side _unit) != "CIV" }
		&& { isNull objectParent _unit }
	) then {
		if (
			count bcombat_allowed_sides > 0
			|| { count bcombat_allowed_groups > 0 }
			|| { count bcombat_allowed_units > 0 }
		) then {
			if (
				side _unit in bcombat_allowed_sides
				|| { group _unit in bcombat_allowed_groups }
				|| { _unit in bcombat_allowed_units }
			) then {
				_ret = true;
			};
		} else {
			_ret = true;
		};
	};

	_ret
};

bcombat_fnc_is_ai_unit = {
	params [["_unit", objNull, [objNull]]];

	[_unit] call bcombat_fnc_is_active
	&& { !isPlayer _unit }
	&& { isNull (remoteControlled _unit) }
	&& { isNull (_unit getVariable ["BIS_fnc_moduleRemoteControl_owner", objNull]) }
};

bcombat_fnc_is_enemy = {
	params [["_unit1", objNull, [objNull]], ["_unit2", objNull, [objNull]]];

	if (isNull _unit1 || { isNull _unit2 }) exitWith { false };

	(side _unit1) getFriend (side _unit2) < 0.6
};

bcombat_fnc_is_friendly = {
	params [["_unit1", objNull, [objNull]], ["_unit2", objNull, [objNull]]];

	if (isNull _unit1 || { isNull _unit2 }) exitWith { false };

	(side _unit1) getFriend (side _unit2) >= 0.6
};

bcombat_fnc_is_alive = 
{
	private ["_unit", "_ret"];
	
	_unit = _this select 0;
	_ret = true;
	
	if( isNull _unit || !( alive _unit ) ) then { _ret = false; };
	
	_ret
};

bcombat_fnc_in_formation = 
{
	private [ "_unit", "_expos", "_cmd", "_ret" ];
	
	_unit = _this select 0;
	_expos = expecteddestination _unit;
	_ret = false;
	_cmd = currentCommand _unit;
	
	if( count _expos  > 0) then
	{
		if( _unit != leader _unit 
			&& { _unit != formLeader _unit }
			&& { !(isPlayer _unit) } 
			&& { [_unit] call bcombat_fnc_is_active }
			&& { 
				(_cmd in  ['', 'MOVE'] && (_expos select 1) in ["DoNotPlanFormation",  "DoNotPlan"]) 
				|| (_cmd in ['', 'MOVE'] && (_expos select 1) in ["FORMATION PLANNED"]) // danger mode
			} 
			
		) then {
			_ret = true;
		};
	};
	
	_ret
};

bcombat_is_targetable = 
{
	private  ["_ret", "_unit"];
	_unit = _this select 0;
	
	_ret = [_unit] call bcombat_is_on_foot;

	_ret
};

bcombat_is_on_foot = 
{
	private  ["_unit"];
	
	_unit = _this select 0;
	_ret = false;
	
	if( vehicle _unit == _unit 
		&& { alive _unit }
		&& { _unit isKindOf "CAManBase" }
	) then { _ret = true; };
	
	_ret
};

bcombat_fnc_is_command_busy = {
	params [["_unit", objNull, [objNull]], ["_includeMove", false, [false]]];

	if (isNull _unit) exitWith { false };

	private _cmd = currentCommand _unit;
	if (_includeMove && { _cmd == "MOVE" }) exitWith { true };

	_cmd in ["HIDE", "HEAL", "HEAL SELF", "REPAIR", "REFUEL", "REARM", "SUPPORT", "GET IN", "GET OUT"]
};
