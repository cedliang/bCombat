bcombat_fnc_bullet_incoming = 
{
	params ["_unit", "_shooter", ["_dangerPos", [0, 0, 0]]];
	private [ "_proximity", "_grp", "_visible", "_dist", "_penalty", "_speed", "_ang", "_x", "_hdiff", "_cover" ];
	private ["_move_to_cover", "_nenemy", "_throw_smoke", "_msg"];
	
	_penalty = 0;
	
	if( [_unit] call bcombat_fnc_is_active 
		&& { [_unit] call bcombat_fnc_is_in_detail_range } ) then
	{
		if( 
			 _unit != _shooter 
			&& { !(captive _unit) }
			&& { !(fleeing _unit) }
			&& { [_unit, _shooter] call bcombat_fnc_is_enemy }
	
		) then {
		
			"bcombat_stats_incoming_bullets1" call bcombat_fnc_increment_player_stat;

			_proximity = _dangerPos distance _unit;	// distance between close bullet position and _unit
			_grp = group _unit;
			_visible = [_unit, _shooter] call bcombat_fnc_is_visible;
			_dist = _unit distance _shooter;
			
			_speed = [ _unit ] call bcombat_fnc_speed;
			_ang = [_unit, _shooter] call bcombat_fnc_relativeDirTo;
			_hdiff = ((getPosASL _shooter) select 2) - ((getPosASL _unit) select 2);

			_move_to_cover = false;
			_throw_smoke = false;
			_penalty = 0;
			
			_grp setSpeedMode "FULL";

			if( time - (_unit getVariable ["bcombat_suppression_time", 0 ]) > bcombat_incoming_bullet_timeout ) then 
			{
				"bcombat_stats_incoming_bullets2" call bcombat_fnc_increment_player_stat;

				_unit setVariable ["bcombat_suppression_time", time ];
				
				// ------------------------
				// IF NOT PLAYER
				// ------------------------
				
				if( !(isPlayer _unit ) ) then 
				{
					// ------------------------
					// PENALTIES
					// ------------------------
					
					if( _visible ) then 
					{
						_penalty = bcombat_penalty_bullet;
						
						if( time - (_unit getVariable ["bcombat_suppression_time", -999 ]) > 300 && _unit getVariable ["bcombat_suppression_level", 0] == 0) then
						{
							_penalty  = _penalty + bcombat_penalty_enemy_contact;
						};
						
						/*
						if( behaviour _unit in ["SAFE"] && _unit getVariable ["bcombat_suppression_level", 0] == 0) then
						{
							_penalty  = _penalty + bcombat_penalty_safe_mode;
						};*/

						_penalty = _penalty + ( ( _ang / 180) * bcombat_penalty_flanking );
					
						if( [_unit, _shooter] call bcombat_fnc_knprec > 10 ) then { // isNull ( _unit findNearestEnemy _unit ) || 
							_penalty = _penalty + bcombat_penalty_enemy_unknown; 
						};
						
						if( bcombat_allow_lowerground_penalty ) then 
						{
							//player globalchat format["%1 %2 [%3 %4] [%5]", _unit, 1 + (( _hdiff / _dist ) min 1), _hdiff, _dist, _penalty ];
							_penalty = _penalty * ( 1 + ((( _hdiff / _dist ) min 1 ) max -0.5) );
						};
					};

					_penalty  = (round( _penalty * ( 1 - ( _unit getVariable ["bcombat_skill", skill _unit]) ) ) min 100) max 1;

					if( (_dist > bcombat_danger_distance ) 
						&& _unit getVariable ["bcombat_suppression_level", 0] < 10 ) then
					{
						if( _speed > 3.5 ) then
						{
							[ _unit, 1, _penalty, time, time + 10 + random 10, time + 15 + random 15, _shooter ] call bcombat_fnc_fsm_trigger;
						}
						else
						{
							[ _unit, 1, _penalty, time + 5, time + 10 + random 10, time + 15 + random 15, _shooter ] call bcombat_fnc_fsm_trigger;
						};	
					}
					else
					{
						[ _unit, 1, _penalty, time + 5 + random 5, time + 10 + random 5, time + 15 + random 15, _shooter ] call bcombat_fnc_fsm_trigger;
					};
					
					// SAFE mode penalty
					if( behaviour (leader _unit) in ["SAFE", "CARELESS"] ) then 
					{
						if( !(isPlayer (leader _unit)) ) then {
							(leader _unit)  setBehaviour "COMBAT";
						};
						
						{
							[ _x, 15, bcombat_penalty_safe_mode, time, time + 15 + random 15, time + 30 + random 30, _shooter ] call bcombat_fnc_fsm_trigger;
							//player globalchat format["%1: penalty for SAFE mode applied", _x];
						} foreach units (group _unit);  
					};
					
					// ------------------------
					// REVEAL
					// ------------------------
						
					if( !(fleeing _unit) && { !(captive _unit) } 
						&& { !([_shooter, currentWeapon _shooter] call bcombat_fnc_weapon_is_silenced) } ) then
					{
						// [_unit] call bcombat_fnc_allow_fire;
						[_unit, _shooter] call bcombat_fnc_reveal;
					};
					
					// ------------------------
					// SMOKE GRENADES
					// ------------------------
					
					if( bcombat_allow_smoke_grenades && sunOrMoon != 0 && time - (_unit getVariable ["bcombat_smoke_grenades_checktime", 0 ]) > 1  ) then // && !(_move_to_cover)
					{
						_unit setVariable ["bcombat_smoke_grenades_checktime", time ];
						
						// Smoke grenade
						if(
							!( [_unit] call bcombat_fnc_has_task ) 
							&& { random 1 <= (_unit skill "general" ) ^ 0.5}
							//&& { _unit getVariable ["bcombat_suppression_level", 0] > 10 }
							&& { random 100 > (_unit getVariable ["bcombat_suppression_level", 0]) }
							&& { _dist > 50 }
							&& { "SmokeShell" in (magazines _unit) }
							&& { _unit == leader _unit || _unit == formLeader _unit ||  [ _unit ] call bcombat_fnc_speed < 3}
							&& { [_unit, _shooter] call bcombat_fnc_knprec < 25 }
							&& { [ _shooter ] call bcombat_fnc_speed < 3 }
						) then {
							//player globalchat format["%1 THROW SMOKE", _unit];
						
							_throw_smoke = [_unit, _shooter] call bcombat_fnc_handle_smoke_grenade;
							
							if (_throw_smoke) then {
								"bcombat_stats_throw_smoke" call bcombat_fnc_increment_player_stat;
							};
							
							_unit setVariable ["bcombat_smoke_grenades_checktime", time + 10 ];
						};
					};
				
					// ------------------------
					// IF AI LED ...
					// ------------------------
						
					if( !(isPlayer (leader _unit)) ) then
					{
						// ------------------------
						// MOVE TO COVER
						// ------------------------
					
						if( bcombat_allow_cover
							&& time - (_unit getVariable ["bcombat_move_to_cover_checktime", 0 ]) > 1 
							&& { !(fleeing _unit) } 
							&& { !(captive _unit) }
							&& { !(_throw_smoke) }
						) then {
						
							_unit setVariable ["bcombat_move_to_cover_checktime", time ];
							
							//player globalchat format["#1 > CHECK MOVE TO COVER (distance = %2 - kn = %3)", _unit, _unit distance _shooter,  _shooter knowsabout _unit];

							// MOVE TO COVER
							_nenemy = _unit findnearestEnemy _unit;
				
							// Unknown enemy, go to cover
							if(  ( isNull(_nenemy) || [_unit, _nenemy] call bcombat_fnc_knprec > 5 )
								&& { !(isHidden _unit) || count(_unit nearroads 5) > 0  } 
								&& { _dist > 25 } ) then // && !([_unit] call bcombat_fnc_has_task)
							{ 	
								_move_to_cover = true;
							}
							else
							{
								if( 
									//&& { !_move_to_cover}
									 _dist > 25 
									&& { _visible }
									&& { !(isHidden _unit) || count(_unit nearroads 10) > 0 } 
									&& { _unit getVariable ["bcombat_suppression_level", 0] > 5 || count(_unit nearroads 5) > 0 || random 50 < (_unit getVariable ["bcombat_suppression_level", 0]) }
									&& { ( _speed < 3 ) }
									&& { (_unit == leader _unit || bcombat_cover_mode == 1) }
									//&& { !([_unit] call bcombat_fnc_has_task) }
									// && { [_unit, _shooter] call bcombat_fnc_is_visible_head }
									//&& ( count(_unit nearroads 10) > 0 ) 
								) then { 
									_move_to_cover = true;
								};
							};

							// find cover object
							_cover = nil;
							
							if( _move_to_cover ) then
							{
								_cover = [_unit, _shooter, bcombat_cover_radius] call bcombat_fnc_find_cover_pos;
							};
							
							if( !(isNil "_cover") ) then
							{
								// add to blacklist
								private ["_blacklist"];
								_blacklist = (group _unit) getVariable ["bcombat_cover_blacklist", []];
								_blacklist set [count _blacklist, str (_cover select 0) ];
								_blacklist set [count _blacklist, time + 15  ];
								(group _unit)  setvariable ["bcombat_cover_blacklist", _blacklist];
							
								// no further cover search for some time
								_unit setVariable ["bcombat_move_to_cover_checktime", time + 10 ];
						
								//player globalchat format["#2 ---> %1 MOVE TO COVER (distance = %2 [%3] - kn = %4)", _unit, _unit distance _shooter, _unit distance (_cover select 0), _shooter knowsabout _unit];

								"bcombat_stats_move_cover" call bcombat_fnc_increment_player_stat;

								[_unit, "bcombat_fnc_task_move_to_cover", 100, [_cover]] call bcombat_fnc_task_set; 
							}
							else
							{
								_move_to_cover = false;
							};
						}; 
						
						// ------------------------
						// SURRENDER
						// ------------------------			
						
						if( 
							bcombat_allow_surrender
							&& { !(_throw_smoke) }
							&& { !(_move_to_cover) } 
							&& { !([_unit] call bcombat_fnc_in_player_group) }
							&& { _unit getVariable ["bcombat_suppression_level", 0] >= 75 }
							&& { (leader _unit) getVariable ["bcombat_suppression_level", 0] >= 50 }
							&& { !(captive _unit) }
							&& { _dist < 150 }
							&& { random 1 > (_unit skill "general" ) }
							//&& { fleeing _unit }
							//&& { _dist < 100 } //&& _dist > 0
							&& { (getPosATL _shooter) select 2 < 1 }
							// && { [_shooter, _unit] call bcombat_fnc_relativeDirTo < 60 }
							&& { [_shooter, _unit] call bcombat_fnc_is_visible }
							&& { !(fleeing _shooter) && _shooter getVariable ["bcombat_suppression_level", 0] >= 50 }
							&& random 1 > (_unit skill "general") 
							&& { count allGroups < 100 }
							) then 
						{
							_nil = [ _unit ] spawn bcombat_surrender;
							
							"bcombat_stats_surrender" call bcombat_fnc_increment_player_stat;
						}; 
					};
	
					// ------------------------
					// RETURN FIRE
					// ------------------------	

					if(	bcombat_allow_fire_back 
						&& { !([_shooter, currentWeapon _shooter] call bcombat_fnc_weapon_is_silenced) } 
						&& { random 1 <= (_unit skill "general" ) }
						&& { !(fleeing _unit) } 
						&& { !(captive _unit) }
						&& { !(_throw_smoke) }
						&& { !(_move_to_cover) } 
						&& { canFire _unit }  
						&& { _unit ammo (currentWeapon _unit) > 0  }
						&& { !(combatMode _unit in ["BLUE", "GREEN"]) }  
						&& { _dist < [ _unit ] call bcombat_weapon_max_range } 
						&& { time - (_unit getVariable ["bcombat_return_fire_checktime", 0 ]) > 1  }
						&& { !( currentCommand _unit in ["HIDE", "HEAL", "HEAL SELF", "REPAIR", "REFUEL", "REARM", "SUPPORT", "GET IN", "GET OUT"])  }
					) then
					{
						"bcombat_stats_incoming_bullets3" call bcombat_fnc_increment_player_stat;

						// RETURN FIRE
						if ( 
							_visible 
							&& {  _speed < 3.5 || _dist < 50 }
							&& { [_unit, _shooter] call bcombat_fnc_knprec < 2 }  
							&& { ( isHidden _unit || [currentWeapon _unit] call bcombat_fnc_is_mgun) }  
							&& { [_unit, _shooter] call bcombat_fnc_relativeDirTo < 104 || _speed == 0 }
							&& { random 100 > _unit getVariable ["bcombat_suppression_level", 0] } 
							&& { !( currentCommand _unit in ["HIDE", "HEAL", "HEAL SELF",  "REPAIR", "REFUEL", "REARM", "SUPPORT", "GET IN", "GET OUT"]) }
						) then { 
						
						
							"bcombat_stats_return_fire" call bcombat_fnc_increment_player_stat;

							// player globalchat format["%1 RETURN FIRE", _unit];
							[_unit, "bcombat_fnc_task_fire", 10, [_shooter, 2] ] call bcombat_fnc_task_set;
							_unit setVariable ["bcombat_return_fire_checktime", time ];
							
							if( bcombat_debug_enable) then {
								_msg = format["bcombat_fnc_bullet_incoming() - RETURN FIRE: unit=%1, enemy=%2, distance=%3, angle=%4", _unit, _shooter, _unit distance _shooter, [_unit, _shooter] call bcombat_fnc_relativeDirTo ];
								[ _msg, 8 ] call bcombat_fnc_debug;
							}
						}
						else
						{
							// SUPPRESSIVE FIRE 
							if( bcombat_allow_suppressive_fire 
								&& { !([_unit] call bcombat_fnc_has_task) }
								&& { [_unit, _shooter] call bcombat_fnc_relativeDirTo < 75 || _speed == 0 } 
								//&& { ( random 1 <= (_unit skill "general" ) || isPlayer ( leader _unit ) ) }
								&& { [_unit, _shooter] call bcombat_fnc_knprec < 10 }  
								&& { ( _unit getVariable ["bcombat_suppression_level", 0] <= 50 ) } 
								&& { _dist >  (bcombat_suppressive_fire_distance select 0) }
								&& { _dist <  (bcombat_suppressive_fire_distance select 1) }
								&& { !( currentCommand _unit in ["HIDE", "HEAL", "HEAL SELF",  "REPAIR", "REFUEL", "REARM", "SUPPORT", "GET IN", "GET OUT"])  }

							)  then {
						
								"bcombat_stats_suppress" call bcombat_fnc_increment_player_stat;

								if( [currentWeapon _unit] call bcombat_fnc_is_mgun ) then {
									[_unit, _shooter, (bcombat_suppressive_fire_duration select 1)] call bcombat_fnc_suppress; 
								}
								else
								{
									[_unit, _shooter, (bcombat_suppressive_fire_duration select 0)] call bcombat_fnc_suppress; 
								};
								
								_unit setVariable ["bcombat_return_fire_checktime", time ];
							};
						};
						
						
					};
						
				}; // END IF NOT PLAYER
				
			
				// ------------------------
				// WATCH-MY-SIX LOGIC
				// ------------------------	
				
				if(	bcombat_allow_fire_back_group && { !([_shooter, currentWeapon _shooter] call bcombat_fnc_weapon_is_silenced) } ) then
				{
					// Cover other units
					{
						if(!isPlayer _x 
							&& { _x != _unit } 
							&& { _x != _shooter }
							&& { time - (_x getVariable ["bcombat_return_fire_checktime", 0 ]) > 1  }
							&& { !( currentCommand _x in ["HIDE", "HEAL", "HEAL SELF",  "REPAIR", "REFUEL", "REARM", "SUPPORT", "GET IN", "GET OUT"])  }
							&& { !(captive _x) }
							&& { !(fleeing _x) }
							&& { canFire _x  }
							&& { !(combatMode _x in ["BLUE", "GREEN"]) }
							&& { ( random 1 <= (_x skill "general" ) || isPlayer ( leader _x ) ) }
							&& { [_x] call bcombat_fnc_is_active } 
							&& { speed _x < 3.5 || isHidden _x } 
							&& { _unit distance _x < bcombat_fire_back_group_max_friend_distance }
							&& { _x distance _shooter < [_x] call bcombat_weapon_max_range }
							&& { ( _x getVariable ["bcombat_suppression_level", 0] <= 50 ) }
							&& { time - (_x getVariable ["bcombat_suppression_time", 1 ]) > bcombat_incoming_bullet_timeout }
							&& { [ _x ] call bcombat_fnc_speed < 3.5 }
							&& { [_unit, _shooter] call bcombat_fnc_knprec < 2 }
							&& { !([_x] call bcombat_fnc_has_task) }
							//&& { random 1 <= ((leader _x) skill "general" ) } 
							&& { random 100 > _x getVariable ["bcombat_suppression_level", 0] }
							// && { ( !(isPlayer (leader _x)) || ( currentCommand _x != "MOVE" || speed _x < 1) ) }
							&& { [_x, _shooter] call bcombat_fnc_relativeDirTo < 60 || speed _x < 1}
							&& { [_x, _shooter] call bcombat_fnc_is_visible }
							&& { _x ammo (currentWeapon _x) > 0  }
							&& { !( currentCommand _x in ["HIDE", "HEAL", "HEAL SELF",  "REPAIR", "REFUEL", "REARM", "SUPPORT", "GET IN", "GET OUT"])  }
						) then {

							"bcombat_stats_watch_six" call bcombat_fnc_increment_player_stat;
 
							[_x, "bcombat_fnc_task_fire", 2 ,[_shooter, 1] ] call bcombat_fnc_task_set;
// player globalchat format["----> %1 support %2", _x, _unit];
							if( bcombat_debug_enable ) then {
								_msg = format["bcombat_fnc_bullet_incoming() - HELP: helper unit=%1, suppressed unit=%2, enemy=%3, distance=%4, angle=%5", _x, _unit, _shooter, _x distance _shooter, [_x, _shooter] call bcombat_fnc_relativeDirTo ];
								[ _msg, 8 ] call bcombat_fnc_debug;
							};
						};
					} foreach units (group _unit);
				};
			};
			
			if( bcombat_debug_enable ) then {
				_msg = format["bcombat_fnc_bullet_incoming() - Unit=%1, shooter=%2, proximity=%3, distance=%4, penalty=%5, skill=%6", _unit, _shooter, _proximity, _dist, _penalty, _unit getVariable "bcombat_skill" ];
				[ _msg, 9 ] call bcombat_fnc_debug;
			};
		};
	};
};

// Applies composed aimingAccuracy and spotDistance for the given suppression level (0..100).
// Shared by bcombat_fnc_suppression (1s tick), bcombat.sqf (3s tick), locality setup, and suppression_end.
bcombat_fnc_suppression_apply_skills = {
	params [["_unit", objNull, [objNull]], ["_level", 0, [0]]];

	if (isNull _unit || { !local _unit } || { !alive _unit } || { isPlayer _unit }) exitWith {};

	private _baseAc = _unit getVariable "bcombat_skill_ac";
	private _baseSd = _unit getVariable "bcombat_skill_sd";
	if (isNil "_baseAc" || { isNil "_baseSd" }) exitWith {};

	_level = (_level max 0) min 100;
	private _k = ((100 - _level) / 100) ^ 1.33;
	private _vis = _unit call bcombat_fnc_visibility_multiplier;
	private _targetSd = _baseSd * _vis;

	_unit setSkill ["aimingAccuracy", (_baseAc * _k) max (0.1 min _baseAc)];
	_unit setSkill ["spotDistance", (_targetSd * _k) max (0.1 min _targetSd)];
};

// Exit-safe cleanup invoked by suppression.fsm END state.
// Intentionally NOT gated on bcombat_fnc_is_ai_unit so exits caused by bcombat_enable = false,
// vehicle mount, captive, fleeing, or Zeus takeover still restore baseline skills and weak stance.
bcombat_fnc_suppression_end = {
	params [["_unit", objNull, [objNull]], ["_fsm", -1]];

	if (isNull _unit) exitWith {};

	if (bcombat_debug_enable) then {
		private _msg = format ["[%1] suppression.fsm end state", _unit];
		[_msg, 1] call bcombat_fnc_debug;
	};

	_unit setVariable ["bcombat_suppression_level", 0];
	_unit setVariable ["bcombat_suppression_penalty", 0];
	_unit setVariable ["bcombat_suppression_event", 0];
	_unit setVariable ["bcombat_suppression_enemy", objNull];

	if (_fsm isEqualTo -1 || { (_unit getVariable ["bcombat_fsm", -1]) isEqualTo _fsm }) then {
		_unit setVariable ["bcombat_fsm", nil];
	};

	if (local _unit && { alive _unit } && { !isPlayer _unit }) then {
		[_unit, 0] call bcombat_fnc_suppression_apply_skills;
		_unit setUnitPosWeak "AUTO";
	};
};

// Called ONLY from within suppression.fsm
bcombat_fnc_suppression = {
	params [["_unit", objNull, [objNull]], ["_level", 0, [0]]];

	if ([_unit] call bcombat_fnc_is_ai_unit && { !(captive _unit) } && { !(fleeing _unit) }) then {
		[_unit, _level] call bcombat_fnc_suppression_apply_skills;

		if (bcombat_debug_enable) then {
			private _msg = format [
				"bcombat_fnc_suppression() - Unit=%1, suppression=%2, aimingAccuracy=[%3/%4], fleeing=%5",
				_unit,
				_level,
				_unit skill "aimingAccuracy",
				_unit getVariable "bcombat_skill_ac",
				fleeing _unit
			];
			[_msg, 9] call bcombat_fnc_debug;
		};
	};
};

bcombat_surrender = 
{
	private ["_unit", "_h"];
	
	_unit = _this select 0;

	if( [_unit] call bcombat_fnc_is_active
		&& { !(isPlayer _unit) }
		// && { fleeing _unit }
	) then {

		_unit forcespeed 0;
		//_unit allowfleeing 1;
		_unit setcaptive true;
		_unit playmove "AmovPercMstpSsurWnonDnon"; 
		_unit disableAI "ANIM";
		_unit disableAI "FSM";
		_unit disableAI "TARGET";
		_unit disableAI "AUTOTARGET";
			
		[ _unit ] spawn {
			_unit = _this select 0;
			
			sleep .1;
			[_unit] joinSilent grpNull;
			
			sleep 2;
			
			_h = "groundweaponholder" createVehicle getpos _unit;

			{ _h addweaponcargo [_x, 1]; } foreach weapons _unit;
			{ _h addmagazinecargo [_x,1]; } foreach magazines _unit;
			
			_h  setPos [(getPosATL _unit) select 0,(getPosATL _unit) select 1,0.00];

			/*
			_h = "weaponholder" createvehicle getposATL _unit;
		
			{
				_h addweaponcargo [_x, 1];
			} foreach weapons _unit;
			
			{
				_h addmagazinecargo [_x,1];
			} foreach magazines _unit;
			*/
			
			removeallweapons _unit;
		};
		/*
		while { [_unit] call bcombat_fnc_is_active 
			&& ( !(isNull (_unit findnearestenemy _unit)) 
			&& _unit distance (_unit findnearestenemy _unit) < 100  ) } do {
			//player globalchat format ["-> %1 %2 - %3", _unit findnearestenemy _unit, _unit distance (_unit findnearestenemy _unit)];
			sleep 1 + random 3;
		};

		if( [_unit] call bcombat_fnc_is_active ) then 
		{
			//_unit allowfleeing 0;
			_unit enableAI "ANIM";
			//sleep .1;
			_unit setcaptive false;
			_unit enableattack true;
			_unit setUnitpos "Auto";
			_unit forcespeed -1;
			_unit dofollow _unit;
			//_unit enableattack true;
		}
		*/
	};
};

bcombat_fnc_suppress = 
{
	private ["_unit","_enemy", "_duration"];
	
	_unit = _this select 0;
	_enemy = _this select 1;
	_duration = _this select 2;
	
	if( bcombat_debug_enable ) then {
		_msg = format["bcombat_fnc_suppress() - unit=%1, enemy=%2, duration=%3", _unit, _enemy, _duration ];
		[ _msg, 40 ] call bcombat_fnc_debug;
	};
	
	if( [_unit] call bcombat_fnc_is_active
		&& { !(fleeing _unit) }
		&& { !(captive _unit) } 
		&& { !(isPlayer _unit ) } 
		&& { canFire _unit } 
		&& { combatMode (group _unit) in ["RED", "YELLOW"] }  
	) then {
		_unit suppressFor _duration;
	};
};

bcombat_fnc_unit_handle_fleeing = {

	private ["_unit", "_ori_grp"];

	_unit = _this select 0;
	_ori_grp  = grpNull;
	 _unit allowfleeing 0;
	
	if( [_unit] call bcombat_fnc_is_active 
		&& { _unit getVariable ["bcombat_suppression_level", 0] > 75 }
		&& { (leader _unit) getVariable ["bcombat_suppression_level", 0] > 50 }
		&& { !([_unit] call bcombat_fnc_in_player_group) }
		// && { random 100 > 65 }
		 && { _unit != leader _unit || count (units (group _unit)) == 1}
	) then {


		if( [_unit] call bcombat_fnc_has_task ) then
		{
			[_unit] call bcombat_fnc_task_clear;
		};
		
		_ori_grp = group _unit;
		
		if( count (units (group _unit)) > 1) then {
			[_unit] joinSilent grpNull;
			_unit dofollow _unit;
		};
		
		sleep .1;
		
		_unit allowfleeing 1;
		_unit forcespeed 20;
		_unit doWatch objNull;
		_unit setCombatMode "GREEN";
		_unit setUnitpos "Auto";

		sleep 30;
		
		while { [_unit] call bcombat_fnc_is_alive && (_unit skill "courage") < 0.25 } do 
		{
			sleep (5 + random 5);
		};
			
		if( [_unit] call bcombat_fnc_is_alive ) then
		{
			if( !(isNull _ori_grp) && count (units _ori_grp) > 0 && !(fleeing (leader _ori_grp))) then
			{
				[_unit] joinSilent _ori_grp;
				_unit dofollow (leader _ori_grp);
			};
		};
	};
};