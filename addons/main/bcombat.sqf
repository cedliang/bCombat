// ----------------------------------------
// bcombat | combat framework
// ----------------------------------------
// Author: Fabrizio_T 
// License: GNU/GPL
// ----------------------------------------

// IMPORTANT - DO NOT REMOVE the following line
if (!isNil "bcombat") exitWith {};
bcombat = true; // avoid having multiple instances running

// -----------------------------
// LOOP
// -----------------------------
// Launched from XEH_postInit.sqf after XEH_preInit.sqf has compiled all
// libraries, registered CBA Settings, and set bcombat_init_done = true.

[] spawn
{
	while { true } do 
	{
		// diag_log format["%1 - looping", time];
		
		if( bcombat_enable ) then
		{
			// diag_log format["%1 - looping internal", time];
			
			{
				private _unit = _x;

				// Fallback init for units spawned while bcombat_enable was false
				if (
					local _unit
					&& { alive _unit }
					&& { !isPlayer _unit }
					&& { !(_unit isKindOf "VirtualMan_F") }
					&& { !(_unit getVariable ["bcombat_init_done", false]) }
				) then {
					[_unit] call bcombat_fnc_on_unit_init_post;
				};

				if ([_unit] call bcombat_fnc_is_ai_unit) then {
					/*	if(  _unit ammo (currentweapon _unit) ==0) then { hintc format["%1 ... %2 ... %3", _unit, (currentweapon _unit), _unit ammo (currentweapon _unit)]; }; */

					[_unit, _unit getVariable ["bcombat_suppression_level", 0]] call bcombat_fnc_suppression_apply_skills;

					if (behaviour (leader _unit) == "COMBAT" && { speedMode (group _unit) != "FULL" }) then {
						(group _unit) setSpeedMode "FULL";
					};

					if (bcombat_skill_min_player_group > 0) then {
						[_unit, bcombat_skill_min_player_group] call bcombat_fnc_set_min_group_skill;
					};

					if (
						!(isPlayer (leader _unit))
						&& { !(fleeing _unit) }
						&& { !(captive _unit) }
						&& { behaviour _unit == "COMBAT" }
					) then {
						// unstuck unit
						if( 
							canmove _unit
							&& [ _unit ] call bcombat_fnc_speed == 0 
							&& { !([_unit] call bcombat_fnc_is_stopped) }
							&& { !([_unit] call bcombat_fnc_has_task) }
							&& { _unit == formLeader _unit }
							&& { ( _unit getVariable ["bcombat_suppression_level", 0] <= 25 ) } 
							//&& { leader _unit == _unit || _unit distance (leader _unit) > 50 }
							&& { !( currentCommand _unit in ["HIDE", "HEAL", "HEAL SELF",  "REPAIR", "REFUEL", "REARM", "SUPPORT", "GET IN", "GET OUT"])  }
							//&& { random 1 > .5 }
						) then {
						
							if( 
								( isNull (assignedTarget _unit) || !([_unit, assignedTarget _unit] call bcombat_fnc_is_visible) ) 
							) then
							{
								if( _unit distance ((expecteddestination _unit) select 0) > 25  && ((expecteddestination _unit) select 1) in  ["LEADER PLANNED", "DoNotPlan"] ) then  // && { leader _unit != _unit }
								{
									if( _unit distance ((expecteddestination _unit) select 0) < 100000) then
									{

										_stop = false;
										_p1 = ((expecteddestination _unit) select 0);
										_follow = objNull;
										
										Scopename "regroupLoop";
										
										{
											if(_unit == _x) then { _stop = true; };
											
											if( ! _stop ) then
											{
												_p2 = ((expecteddestination _x) select 0);
												
												if ( _x distance _unit < 25 
													//&& _p1 distance _p2 < 50 
													&& (_x distance _p2) / (_unit distance _x) >= 3 
													
												) then
												{
													_follow = _x;
													breakTo "regroupLoop";
												};
											};

										} foreach units (group _unit);
									
										if(! isNull(_follow) ) then 
										{
											dostop _unit;
											_unit dofollow _follow;
// player globalchat format["---> %1 follow %2!!!!!!!", _unit, _follow];
										}
										else
										{
											_unit domove ((expecteddestination _unit) select 0);
										};
									}
									else
									{
										_unit dofollow (formationLeader _unit);
									};
								}
								else
								{
									if( ( unitready _unit || _unit distance ((expecteddestination _unit) select 0) < 5 ) && ((expecteddestination _unit) select 1) in  ["LEADER PLANNED", "DoNotPlan"] ) then 
									{
										_unit dofollow (formationLeader _unit);
									};
								};
							};
						};
						
						_enemy = _unit findnearestEnemy _unit;
						
						// If leader and alone, pick nearest enemy as target
						/*
						if( _unit == leader _unit) then
						{
							if( bcombat_allow_targeting 
								&& { !(isNull _enemy) }
								&& { [_enemy] call bcombat_is_targetable }
								&& { [_unit, getPosATL _enemy] call bcombat_fnc_unit_can_inspect_pos }
								&& { isNull (assignedTarget _unit) }
								&& { canmove _unit }
								&& { canfire _unit }
								&& { !([_unit] call bcombat_fnc_has_task) }
								&& { !([_unit] call bcombat_fnc_is_stopped) }
							) then {
								_unit doTarget _enemy;
							};
						};*/
						
						// Chase actual target
						if( bcombat_allow_targeting 
							
							&& { !(isPlayer (leader _unit)) }							
							&& { canmove _unit }
							&& { canfire _unit }
							// && { unitready _unit }
							&& { _unit getVariable ["bcombat_suppression_level", 0] <= 25  } 
							&& { random 100 > _unit getVariable ["bcombat_suppression_level", 0] } 
							&& { damage _unit < 0.5 } 
							&& { !([_unit] call bcombat_fnc_has_task) }
							&& { !([_unit] call bcombat_fnc_is_stopped) }
						) then {
						
							_target = assignedTarget _unit;
							_dist = _unit distance _target;
							_prec = [_unit, _target] call bcombat_fnc_knprec;
							
							if( !(isNull _target)
								&& { _enemy == _target }
							
								// && { _dist  < (bcombat_targeting_max_distance select 0) || ( combatMode _unit == "RED" && _dist < (bcombat_targeting_max_distance select 1) ) } 
								&& { !([_unit, _target] call bcombat_fnc_is_visible) }
								&& { [_unit, getPosATL _target] call bcombat_fnc_unit_can_inspect_pos }
							) then {
							
								[_unit, getPosATL _target] call bcombat_fnc_move_team;
							};
						};
						
						// Avoid individually attacks in urban areas
						if( _unit == leader _unit) then
						{
							_unit call bcombat_fnc_blacklist_purge;
		
							if( !(fleeing _unit) ) then
							{
								if( !(isNull _enemy) 
									
									&& { _unit distance _enemy <= 500 } 
									&& { count (nearestObjects [_unit, ["house"], 75]) < 4 } 
								) then 
								{
									_unit enableAttack true;
								}
								else
								{
									_unit enableAttack false;
								};
							};
						};
						
						// CQB
						/* if( !(isNull _enemy) ) then { [ _unit, _enemy ] call bcombat_fnc_set_firemode; }; */

						if( !(isNull _enemy) 
							&& { bcombat_cqb_radar }
							&& { _unit distance _enemy < bcombat_cqb_radar_max_distance * 1.1}  	
							&& { random 1 <= (_unit skill "general" ) }
							&& { isNil { _unit getVariable ["bcombat_cqb_lock", nil] } }
							) then
						{
							_unit setVariable ["bcombat_cqb_lock", true];
							//hintc format["%1 CQB activated", _unit]; sleep .5;
							[_unit, bcombat_cqb_radar_clock, bcombat_cqb_radar_max_distance, bcombat_cqb_radar_params] spawn bcombat_fnc_cqb;
						};

						/*
						if( 
							bcombat_allow_fleeing
							&& { !(player in (units (group _unit))) }
							&& { !(fleeing _unit) }
						) then {
							[_unit] call bcombat_fnc_unit_handle_fleeing;
						}
						else
						{
							 _unit allowFleeing 0;
						};
						*/
						 _unit allowFleeing 0;
						
						if( !([_unit] call bcombat_fnc_has_task) ) then 
						{
							_throw_grenade = false;
							
							if( bcombat_allow_grenades 
								&& { combatmode _unit in ["RED", "YELLOW"] }
								&& { !(isNull _enemy) } 
								&& { _unit distance _enemy < ( bcombat_grenades_distance select 1 ) }
								&& { "HandGrenade" in (magazines _unit) }
								&& { random 1 <= (_unit skill "general" ) ^ 0.5}
								&& { random 100 > (_unit getVariable ["bcombat_suppression_level", 0]) }
							) then {
								_throw_grenade = [_unit] call bcombat_fnc_handle_grenade;
								// player globalchat format["grenade check %1 - %2 %3", _unit distance _enemy, _unit, _enemy];
							};
							
							if( !(_throw_grenade) ) then 
							{
								if( bcombat_allow_fast_move || isPlayer (leader _unit) ) then //  && isPlayer (leader _unit) 
								{
									[_unit] call bcombat_fnc_fast_move;
								};

								if( bcombat_allow_tightened_formation ) then //  && isPlayer (leader _unit) 
								{
									[_unit] call bcombat_fnc_fall_into_formation;
								};
							}
						};
					};
				};

			} foreach allUnits;
		};
		
		//player globalchat format["-------> %1", time];
		sleep bcombat_features_clock;
	};
};
