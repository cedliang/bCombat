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

	// 1. Local AI combat handling: throwable velocity override and the fire timestamp (fire pauses, initiative lulls)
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

// Roadmap A2: a squadmate killed close by makes each local AI soldier within bcombat_evade_casualty_radius evade
// from the killer, as a hit does. Runs where the dead soldier was local (the class Killed handler), which is where
// its squad's AI are. Evasive cover places the killer from the soldier's own knowledge (or A3's fire bearing), and
// does nothing when it cannot.
bcombat_fnc_eh_casualty = {
	if (canSuspend) exitWith { [bcombat_fnc_eh_casualty, _this] call CBA_fnc_directCall };
	params ["_dead", "_killer", ["_instigator", objNull]];

	if (!bcombat_enable || { isNull _dead }) exitWith {};
	private _grp = group _dead;
	if (isNull _grp) exitWith {};
	private _enemy = _instigator;
	if (isNull _enemy && { _killer isKindOf "CAManBase" }) then { _enemy = _killer; };
	if (isNull _enemy || { !alive _enemy }) exitWith {};
	private _from = getPosASL _dead;
	{
		if (
			_x != _dead
			&& { alive _x }
			&& { local _x }
			&& { (getPosASL _x) distance _from <= bcombat_evade_casualty_radius }
			&& { [_x] call bcombat_fnc_is_on_foot }
			&& { [_x, _enemy] call bcombat_fnc_is_enemy }
			&& { [_x] call bcombat_fnc_is_in_detail_range }
		) then {
			[_x, vehicle _enemy, true, true, -1, "casualty"] call bcombat_fnc_evasive_cover;
		};
	} forEach (units _grp);
};

bcombat_fnc_eh_hit = {
	if (canSuspend) exitWith { [bcombat_fnc_eh_hit, _this] call CBA_fnc_directCall };
	params ["_unit", "_source", "_damage", ["_instigator", objNull]];

	if (!([_unit] call bcombat_fnc_is_ai_unit) || { _damage <= .01 }) exitWith {};

	// A vehicle source alone does not identify who caused the hit. Prefer the engine's instigator.
	private _enemy = _instigator;
	if (isNull _enemy && { _source isKindOf "CAManBase" }) then { _enemy = _source; };
	private _isEnemy = [_unit, _enemy] call bcombat_fnc_is_enemy;
	private _attributedSource = [_source, _enemy] select (!isNull _enemy);
	if (!isNull _attributedSource && { !([_unit, _attributedSource] call bcombat_fnc_is_enemy) }) exitWith {};

	private _cover = "";
	if (_isEnemy && { [_unit] call bcombat_fnc_is_in_detail_range }) then {
		_cover = [_unit, vehicle _enemy, true, true, -1, "hit"] call bcombat_fnc_evasive_cover;
	};
	[_unit, 11, bcombat_penalty_wounded, time + 5 + random 5, time + 10 + random 5, time + 15 + random 15, _enemy] call bcombat_fnc_fsm_trigger;

	if (
		_cover in ["", "stay"]
		&& { _isEnemy }
		&& { !([_unit] call bcombat_fnc_is_command_busy) }
		&& { [_unit] call bcombat_fnc_may_open_fire }
		&& { [_unit, _enemy] call bcombat_fnc_knprec < 2 }
		&& { [_unit, _enemy] call bcombat_fnc_is_visible }
		&& { _unit ammo (currentWeapon _unit) > 0 }
		&& { canFire _unit }
		&& { _unit getVariable ["bcombat_suppression_level", 0] < 50 }
		&& { [_unit, _enemy, false] call bcombat_fnc_lof_can_dispatch }
	) then {
		[_unit, "bcombat_fnc_task_fire", bcombat_task_prio_hit_return_fire, [_enemy, 2]] call bcombat_fnc_task_set;
	};
};

bcombat_fnc_eh_suppressed = {
	params [
		["_unit", objNull, [objNull]],
		["_distance", -1, [0]],
		["_shooter", objNull, [objNull]],
		["_instigator", objNull, [objNull]],
		["_ammoObject", objNull, [objNull]],
		["_ammoClassName", "", [""]]
	];

	if (!bcombat_enable || { isNull _unit } || { !local _unit } || { _distance < 0 } || { _unit isKindOf "VirtualMan_F" }) exitWith {};

	private _ammoClass = if (_ammoClassName != "") then {
		_ammoClassName
	} else {
		if (!isNull _ammoObject) then { typeOf _ammoObject } else { "" }
	};
	if !([_ammoClass] call bcombat_fnc_is_bullet_ammo) exitWith {};

	private _resolvedShooter = if (!isNull _instigator && { isNull objectParent _instigator }) then {
		_instigator
	} else {
		[_instigator, _shooter] select (!isNull _shooter)
	};
	if (isNull _resolvedShooter) exitWith {};

	// The projectile is still in flight here, so bullet_incoming can read the direction it came from (roadmap A3).
	[_unit, _resolvedShooter, getPosATL _resolvedShooter, _distance, _ammoObject] call bcombat_fnc_bullet_incoming;
};
