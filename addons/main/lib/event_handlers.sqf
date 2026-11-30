// ----------------------------------------
// bCombat Library: event_handlers.sqf
// ----------------------------------------

bcombat_fnc_eh_fired = {
	params [
		["_unit", objNull, [objNull]],
		["_weapon", "", [""]],
		["_muzzle", "", [""]],
		["_mode", "", [""]],
		["_ammo", "", [""]],
		["_magazine", "", [""]],
		["_bullet", objNull, [objNull]]
	];

	if (!bcombat_enable || { isNull _unit } || { !alive _unit } || { _unit isKindOf "VirtualMan_F" }) exitWith {};

	// 1. Local AI combat handling: throwable velocity override and fire timestamp for bcombat_fnc_stop
	private _isAi = [_unit] call bcombat_fnc_is_ai_unit;
	if (_weapon == "Throw" && { local _unit } && { !isNull _bullet }) then {
		private _override = _unit getVariable ["bcombat_throw_override", []];
		_override params [["_throwType", ""], ["_expectedMuzzle", ""], ["_throwDist", 25]];
		if (_throwType != "" && { _expectedMuzzle == "" || { _muzzle == _expectedMuzzle } }) then {
			_unit setVariable ["bcombat_throw_override", nil];
			private _clock = ["bcombat_grenade_time", "bcombat_smoke_grenade_time"] select (_throwType == "smoke");
			_unit setVariable [_clock, time];
			(group _unit) setVariable [_clock, time];

			if (_isAi && { local _bullet } && { [_unit] call bcombat_fnc_is_in_detail_range }) then {
				private _p = getPosASL _bullet;
				private _v = velocity _bullet;
				private _scale = if (_throwType == "smoke") then {
					(((_throwDist min 100) / 45) ^ 0.5) * 0.5
				} else {
					(_throwDist / 65) ^ 0.5
				};
				private _vx = (_v select 0) * _scale;
				private _vz = (_v select 1) * _scale;
				private _vy = (_vx ^ 2 + _vz ^ 2) ^ 0.5;
				_bullet setPosASL [_p select 0, _p select 1, (_p select 2) + 0.5];
				_bullet setVelocity [_vx, _vz, _vy];
			};
		};
	};

	if (_isAi) then {
		_unit setVariable ["bcombat_fire_time", time];

		if (bcombat_debug_enable && { 10 in bcombat_debug_levels }) then {
			private _msg = format ["bcombat_fnc_eh_fired() - unit=%1", _unit];
			[_msg, 10] call bcombat_fnc_debug;
		};
	};

	// 2. Hearing & grenade detonation relay:
	// Originate on the shooter's local machine (AI on Server/HC or players with @bcombat),
	// or on Server for remote players running without @bcombat (-serverMod compatibility).
	if (
		bcombat_allow_hearing
		&& { !isNull _bullet }
		&& {
			local _unit
			|| { isServer && { isPlayer _unit } && { !(_unit getVariable ["bcombat_client_mod", false]) } }
		}
		&& { [_unit] call bcombat_fnc_is_in_detail_range }
	) then {
		if (_bullet isKindOf "GrenadeHand") then {
			if (local _bullet) then {
				_bullet addEventHandler ["Explode", {
					params ["_projectile", "_posASL"];
					[_projectile call bcombat_fnc_grenade_shooter, _posASL] call bcombat_fnc_relay_grenade_explosion;
				}];
			} else {
				// Explode only fires on the projectile's owner. For remote -serverMod players,
				// fall back to Deleted on the server using the FiredMan shooter and final position.
				_bullet setVariable ["bcombat_remote_grenade_shooter", _unit];
				_bullet addEventHandler ["Deleted", {
					params ["_projectile"];
					private _shooter = _projectile getVariable ["bcombat_remote_grenade_shooter", objNull];
					if (_shooter getVariable ["bcombat_client_mod", false]) exitWith {};
					[_shooter, getPosASL _projectile] call bcombat_fnc_relay_grenade_explosion;
				}];
			};
		} else {
			if (time - (_unit getVariable ["bcombat_hearing_time", -10]) > 1) then {
				private _bulletspeed = (speed _bullet) / 3.6;
				if (
					_bulletspeed > 360
					&& { !(_weapon in ["Throw", "Put"]) }
					&& { !([_unit, _weapon] call bcombat_fnc_weapon_is_silenced) }
				) then {
					_unit setVariable ["bcombat_hearing_time", time];
					"bcombat_stats_hear" call bcombat_fnc_increment_player_stat;
					["bcombat_gunshot", [_unit, getPosATL _unit, _bulletspeed / bcombat_allow_hearing_coef]] call CBA_fnc_globalEvent;
				};
			};
		};
	};
};

bcombat_fnc_eh_hit = {
	params ["_unit", "_enemy", "_damage"];

	if (isNull _unit || { !local _unit }) exitWith {};

	private _isenemy = [_unit, _enemy] call bcombat_fnc_is_enemy;

	if (_damage > .01 && { _isenemy || { isNull _enemy } } && { [_unit] call bcombat_fnc_is_ai_unit }) then {
		[_unit, 11, bcombat_penalty_wounded, time + 5 + random 5, time + 10 + random 5, time + 15 + random 15, _enemy] call bcombat_fnc_fsm_trigger;

		if (
			_isenemy
			&& { [_unit, _enemy] call bcombat_fnc_knprec < 2 }
			&& { _unit ammo (currentWeapon _unit) > 0 }
			&& { canFire _unit }
			&& { _unit getVariable ["bcombat_suppression_level", 0] < 50 }
		) then {
			[_unit, "bcombat_fnc_task_fire", BCOMBAT_TASK_PRIO_HIT_RETURN_FIRE, [_enemy, 2]] call bcombat_fnc_task_set;
		};
	};
};

bcombat_fnc_eh_handledamage = {

	private ["_unit", "_body_part", "_body_part_damage", "_enemy", "_ammo", "_msg"];
		
	_unit = _this select 0; // Unit the EH is assigned to
	_body_part = _this select 1; // Selection (=body part) that was hit
	_body_part_damage = _this select 2; // Damage to the above selection (sum of dealt and prior damage)
	_enemy = _this select 3; //Source of damage (returns the unit if no source)
	_ammo = _this select 4; // Ammo classname of the projectile that dealt the damage (returns "" if no projectile)

	if( [_unit] call bcombat_fnc_is_active && { !(isPlayer _unit ) } ) then //&& { _body_part != "" }
	{
		if( !(isNull _enemy) ) then {
			_body_part_damage = _body_part_damage * bcombat_damage_multiplier;
		};
		
		if( bcombat_debug_enable ) then {
			_msg = format["bcombat_fnc_eh_handledamage() - unit=%1", _unit ];
			[ _msg, 10 ] call bcombat_fnc_debug;
		};
		
		if( bcombat_allow_friendly_capped_damage 
			&& { !(isPlayer _enemy ) }
			&& { [_enemy, _unit] call bcombat_fnc_is_friendly } 
		) then { 
			_body_part_damage = _body_part_damage min bcombat_friendly_fire_max_damage;
		};
		
		_body_part_damage
	};
};

bcombat_fnc_eh_killed = {

	private ["_unit", "_killer", "_msg"];
	
	_unit = _this select 0; 
	_killer = _this select 1; 
	
	if(  [_unit] call bcombat_fnc_is_active ) then 
	{
		if( bcombat_allow_friendly_capped_damage 
			&& { alive _killer }
			&& { !(isPlayer _killer) }
		) then {
			if(rating _killer < 0) then { _killer addrating - (rating _killer); };
		};
		
		if( bcombat_debug_enable ) then {
			_msg = format["bcombat_fnc_eh_killed() - unit=%1, killer=%2, distance=%3, weapon=%4, accuracy=%5", _unit, _killer, _unit distance _killer, currentWeapon _killer, _killer skill "aimingAccuracy" ];
			[ _msg, 101 ] call bcombat_fnc_debug;
		};
	};
};
