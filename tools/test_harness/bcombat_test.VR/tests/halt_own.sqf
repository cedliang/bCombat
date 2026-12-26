// Continue on the guards' ground with the same two-man squad. Replace the
// tall wall with a firing spot that can win the ordinary comparison.
call {
	private _dev = bcombat_dev_cover;
	private _date = bcombat_halt_squad_date;
	private _own = bcombat_halt_own;
	private _settle = bcombat_halt_settle;
	private _savedGrenades = bcombat_allow_grenades;
	bcombat_allow_grenades = false;
	deleteVehicle _wall;
	private _home = formationPosition _sub;
	private _low = createVehicle ["Land_BagFence_Long_F", _home vectorAdd [5,3,0], [], 0, "CAN_COLLIDE"];
	_low setDir 0;
	_cleanup pushBack _low;
	_sub setPosATL _home;
	_ldr reveal [_enemy, 4];
	_sub reveal [_enemy, 4];
	private _ready = [{
		currentCommand _sub == "" && { vectorMagnitude velocity _sub < 0.2 }
			&& { ([_grp] call bcombat_fnc_group_halt_state) select 0 }
			&& { ([_sub, _enemy] call bcombat_fnc_get_threat_anchor) select 0 }
	}, 10, 0.1] call BCT_waitUntil;
	[_ready, "Halt fixture needs a free follower with a place for the enemy"] call BCT_assertTrue;

	// Supply the missing personal date at the same boundary as the engine.
	// The leader alone has a sight date. The real squad membership, view,
	// anchor, solver and maintenance dispatch all remain in use.
	isNil {
		_sub setPosATL _home;
		private _sample = +(_sub targetKnowledge _enemy);
		_sample set [0, true];
		_sample set [1, false];
		_sample set [2, -1];
		_sample set [3, -1];
		private _place = (_sample select 6) vectorAdd [3,0,2];
		_sample set [6, _place];
		private _oldAge = bcombat_fnc_blind_sight_age;
		private _oldTarget = bcombat_fnc_initiative_target;
		private _reportedEnemy = _enemy;
		private _reportAge = 2;
		bcombat_fnc_blind_sight_age = {
			params ["_who", "_foe"];
			[-1, _reportAge] select (_who == _ldr && { _foe == _reportedEnemy })
		};
		bcombat_fnc_initiative_target = { (_this select 2) append _sample; objNull };
		bcombat_allow_halt_cover = true;
		bcombat_halt_own = false;
		bcombat_halt_squad_date = true;
		bcombat_dev_cover = false;
		_sub setVariable ["bcombat_halt_next", nil];
		[_sub,_enemy] call bcombat_fnc_try_combat_actions;
		[isNil { _sub getVariable "bcombat_halt_next" }, "Dev off must not spend a search on an undated report"] call BCT_assertTrue;
		bcombat_dev_cover = true;
		private _read = { [_sub, _enemy, _sample, time] call bcombat_fnc_halt_knowledge };
		[(call _read) select 1, 2, "a living squad mate can date that enemy"] call BCT_assertEqual;
		[(call _read) select 3, _place, "the follower keeps his own place"] call BCT_assertEqual;
		[_sample select [1,3], [false,-1,-1], "no personal sight written into the sample"] call BCT_assertEqual;
		private _old = +_sample;
		_old set [2, 1];
		[([_sub,_enemy,_old,61] call bcombat_fnc_halt_knowledge) select 1, 2, "an expired date can be replaced"] call BCT_assertEqual;
		_old set [2, 58];
		[([_sub,_enemy,_old,61] call bcombat_fnc_halt_knowledge) select 1, 3, "a valid date stands"] call BCT_assertEqual;
		[([_sub,_hidden,_sample,time] call bcombat_fnc_halt_knowledge) select 1, -1, "no date for a different enemy"] call BCT_assertEqual;
		_reportAge = bcombat_initiative_memory_seconds;
		[(call _read) select 1, -1, "a report at the age limit is stale"] call BCT_assertEqual;
		_reportAge = 2;
		_ldr setCaptive true;
		[(call _read) select 1, -1, "a captive cannot date the place"] call BCT_assertEqual;
		_ldr setCaptive false;
		bcombat_halt_squad_date = false;
		[(call _read) select 1, -1, "the date switch works independently"] call BCT_assertEqual;
		bcombat_halt_squad_date = true;
		private _s = createHashMapFromArray [["raw",_sample],["options",[]],["report",true]];
		[_sub,_enemy,false,_s] call bcombat_fnc_halt_try;
		[_s getOrDefault ["point", []], _place, "the solver receives the follower's estimate"] call BCT_assertEqual;
		// Price recovery above the blind move. The search still has to run.
		private _prior = _sub getVariable ["bcombat_suppression_level",0];
		_sub setVariable ["bcombat_suppression_level",25];
		[_sub,_enemy] call bcombat_fnc_try_combat_actions;
		_sub setVariable ["bcombat_suppression_level",_prior];
		[time < (_sub getVariable ["bcombat_halt_next",-1]), "a squad report reaches the Halt search through maintenance"] call BCT_assertTrue;
		[!([_sub] call bcombat_fnc_has_task), "a costly blind trip loses to continuing"] call BCT_assertTrue;
		bcombat_fnc_initiative_target = _oldTarget;
		bcombat_fnc_blind_sight_age = _oldAge;
		bcombat_halt_squad_date = false;
		bcombat_halt_own = true;
		bcombat_allow_halt_cover = false;
	};

	// Keep the group short of settlement even as he stands still.
	bcombat_halt_settle = 1e6;
	_grp setVariable ["bcombat_halt", nil];
	private _epoch = ([_grp] call bcombat_fnc_group_halt_state) select 1;
	isNil {
		bcombat_allow_halt_cover = true;
		{
			private _wp = _grp addWaypoint [_home vectorAdd [0,50,0], 0];
			_wp setWaypointType _x;
			_grp setCurrentWaypoint _wp;
			[[_sub] call bcombat_fnc_own_halt_free, format ["%1 should keep the soldier on duty", _x]] call BCT_assertFalse;
			deleteWaypoint _wp;
		} forEach ["HOLD","GUARD","SENTRY"];
		private _player = bcombat_fnc_is_player_led;
		bcombat_fnc_is_player_led = { true };
		[[_sub] call bcombat_fnc_own_halt_free, "a player squad cannot take a personal halt"] call BCT_assertFalse;
		bcombat_fnc_is_player_led = _player;
		doStop _sub;
		[[_sub] call bcombat_fnc_own_halt_free, "a mission STOP prevents a personal halt"] call BCT_assertFalse;
		_sub doMove (_home vectorAdd [0,-20,0]);
		[[_sub] call bcombat_fnc_own_halt_free, "a personal Move is an order even while still"] call BCT_assertFalse;
		_sub doFollow _ldr;
		bcombat_allow_halt_cover = false;
	};
	_grp setFormDir 0;
	_ldr setDir 0;
	_ready = [{ currentCommand _sub == "" && { vectorMagnitude velocity _sub < 0.2 } }, 12, 0.1] call BCT_waitUntil;
	[_ready, "the follower settles after the orders"] call BCT_assertTrue;
	_home = formationPosition _sub;
	_low setPosATL (_home vectorAdd [30,0,0]);
	_sub setPosATL _home;
	_epoch = ([_grp] call bcombat_fnc_group_halt_state) select 1;
	_sub setVariable ["bcombat_halt_next", time + 60];
	bcombat_allow_halt_cover = true;
	[_sub, true] call bcombat_fnc_halt_watch;
	[[_sub] call bcombat_fnc_halt_own_ready, "no halt before the five seconds"] call BCT_assertFalse;
	_ready = [{
		[_sub, true] call bcombat_fnc_halt_watch;
		[_sub] call bcombat_fnc_halt_own_ready
	}, 16, 0.2] call BCT_waitUntil;
	[_ready, format ["the free follower earns a halt (%1, %2, %3)",currentCommand _sub,velocity _sub,_sub getVariable ["bcombat_halt_still",[]]]] call BCT_assertTrue;
	isNil {
		[[_grp] call bcombat_fnc_group_halt_state, [false, _epoch], "the squad never settled"] call BCT_assertEqual;
		[(time - ((_sub getVariable ["bcombat_halt_still",[time]]) select 0)) >= 5, "the clock credited five seconds"] call BCT_assertTrue;
		// As in halt_wall, a settled formation member can be several
		// metres off his slot. Recreate the same five seconds at the
		// slot to test a comparison that should lose.
		_home = formationPosition _sub;
		_low setPosATL (_home vectorAdd [5,3,0]);
		_sub setPosATL _home;
		[_sub, false] call bcombat_fnc_halt_watch;
		[_sub, true] call bcombat_fnc_halt_watch;
		(_sub getVariable ["bcombat_halt_still",[]]) set [0,time - 5.1];
		_sub setVariable ["bcombat_halt_next", nil];
		bcombat_dev_cover = false;
		[[_sub,_enemy] call bcombat_fnc_halt_try, "", "Dev off still requires a squad halt"] call BCT_assertEqual;
		bcombat_dev_cover = true;
		bcombat_halt_own = false;
		bcombat_halt_squad_date = true;
		[[_sub,_enemy] call bcombat_fnc_halt_try, "", "date alone leaves the squad gate intact"] call BCT_assertEqual;
		bcombat_halt_own = true;
		bcombat_halt_squad_date = false;
		_grp setCombatMode "YELLOW";
		_sub setUnitCombatMode "YELLOW";
		// With only prone permitted there is no firing stance at
		// this wall. Recovery must beat the price of a blind trip.
		_sub setUnitPos "DOWN";
		_sub setVariable ["bcombat_suppression_level",25];
		private _result = [_sub, _enemy, false, false, true] call bcombat_fnc_initiative_try;
		[time < (_sub getVariable ["bcombat_halt_next",-1]), "he should compare a personal halt"] call BCT_assertTrue;
		[_result, "", "the blind move should lose to staying"] call BCT_assertEqual;
		[[_sub] call bcombat_fnc_has_task, "losing must leave movement free"] call BCT_assertFalse;
		_grp setCombatMode "BLUE";
		_sub setUnitCombatMode "BLUE";
		bcombat_allow_halt_cover = false;
	};
	bcombat_halt_settle = _settle;
	bcombat_allow_grenades = _savedGrenades;
	bcombat_halt_own = _own;
	bcombat_halt_squad_date = _date;
	bcombat_dev_cover = _dev;
};
