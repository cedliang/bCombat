// A leader who never settles cannot break a previous group halt. His
// follower must still give the formation back its soldier as the gap grows.
call {
	private _saved = [bcombat_dev_cover,bcombat_halt_own,bcombat_halt_squad_date,bcombat_halt_settle];
	private _leaderStart = getPosATL _ldr;
	bcombat_dev_cover = true;
	bcombat_halt_own = true;
	bcombat_halt_squad_date = false;
	bcombat_halt_settle = 1e6;
	_grp setVariable ["bcombat_halt", nil];
	private _epoch = ([_grp] call bcombat_fnc_group_halt_state) select 1;
	// Here a standing shot is permitted. An engine-selected prone order
	// can otherwise correctly leave the firing position out of contention.
	_sub setUnitPos "UP";
	private _ready = [{
		stance _sub == "STAND" && { currentCommand _sub == "" } && { vectorMagnitude velocity _sub < 0.2 }
	}, 15, 0.1] call BCT_waitUntil;
	[_ready, "a follower free to walk and shoot from his feet"] call BCT_assertTrue;
	private _slot = formationPosition _sub;
	private _low = createVehicle ["Land_BagFence_Long_F", _slot vectorAdd [5,3,0], [], 0, "CAN_COLLIDE"];
	_low setDir 0;
	_sub reveal [_enemy,4];
	sleep 0.5;
	private _won = "";
	isNil {
		// The guards case tests the real five-second clock. Start the
		// travel case on his slot after an uninterrupted wait.
		_sub setPosATL _slot;
		bcombat_allow_halt_cover = true;
		[_sub,true] call bcombat_fnc_halt_watch;
		(_sub getVariable ["bcombat_halt_still",[]]) set [0,time - 5.1];
		[[_grp] call bcombat_fnc_group_halt_state, [false,_epoch], "no group halt to borrow"] call BCT_assertEqual;
		[[_sub] call bcombat_fnc_halt_own_ready, "the member alone has settled"] call BCT_assertTrue;
		_grp setCombatMode "YELLOW";
		_sub setUnitCombatMode "YELLOW";
		private _fix = bcombat_fnc_sight_fix;
		// Price the current place without a working lane. Keep the real
		// solver, projection, alternatives, comparison and executor.
		bcombat_fnc_sight_fix = { [] };
		_won = [_sub,_enemy,false,false,true] call bcombat_fnc_initiative_try;
		bcombat_fnc_sight_fix = _fix;
		_grp setCombatMode "BLUE";
		_sub setUnitCombatMode "BLUE";
		bcombat_allow_halt_cover = false;
	};
	[_won,"halt", format ["a firing position wins the personal halt (%1, %2)",unitPos _sub,_sub targetKnowledge _enemy]] call BCT_assertEqual;
	private _held = [{
		(([_sub] call bcombat_fnc_cover_hold) param [3,-1]) >= 0 && { !([_sub] call bcombat_fnc_has_task) }
	}, 18, 0.1] call BCT_waitUntil;
	[_held, format ["the follower arrives in a hold (%1)",[_sub] call BCT_ownerLastEntry]] call BCT_assertTrue;
	if (_held) then {
		[[_sub] call bcombat_fnc_cover_halt_epoch, _epoch, "the hold carries the existing epoch"] call BCT_assertEqual;
		[_sub distance2D _slot > 2 && { _sub distance2D _slot <= 8.5 }, "he moved within the leash"] call BCT_assertTrue;
		_ldr setPosATL (_ldr getPos [20, _sub getDir _ldr]);
		private _gone = [{ !([_sub,"move"] call bcombat_fnc_owner_holds) }, 18, 0.1] call BCT_waitUntil;
		private _last = [_sub,"released"] call BCT_ownerLastEntry;
		[_gone && { _last param [4,""] == "doFollow anchor" } && { (_last param [5,""]) in ["covered","leader moved off"] },
			format ["he follows his leader when the gap grows (%1)", _last]] call BCT_assertTrue;
		[[_grp] call bcombat_fnc_group_halt_state, [false,_epoch], "the return needed no break in a group halt"] call BCT_assertEqual;
	};
	deleteVehicle _low;
	_ldr setPosATL _leaderStart;
	_ldr setDir 0;
	_sub setUnitPos "AUTO";
	_grp setVariable ["bcombat_halt", nil];
	bcombat_halt_settle = _saved select 3;
	bcombat_halt_squad_date = _saved select 2;
	bcombat_halt_own = _saved select 1;
	bcombat_dev_cover = _saved select 0;
};
