// A holder who crouches blind behind a low barrier, his squadmate in the open beside it, and an enemy to the north who
// arrives when both are in place, so that only the squadmate ever sees him. Returns [holder, mate, enemy, objects].
// _mateGroup false: the man in the open belongs to another squad.
private _bhMake = {
	params ["_base", ["_sameSquad", true], ["_wallClass", "Land_HBarrier_3_F"], ["_wallAt", [0, 0, -0.23]], ["_holderAt", [0, -2.84, 0]]];
	private _wall = createVehicle [_wallClass, _base, [], 0, "CAN_COLLIDE"];
	_wall setDir 0;
	_wall setPosATL (_base vectorAdd _wallAt);
	private _mate = [west, _base vectorAdd [14, -2, 0]] call BCT_spawnUnit;
	private _holder = [west, _base vectorAdd _holderAt] call BCT_spawnUnit;
	if (_sameSquad) then { [_holder] joinSilent (group _mate); (group _mate) selectLeader _mate; };
	{
		_x allowDamage false;
		_x allowFleeing 0;
		_x disableAI "PATH";
		_x disableAI "AUTOCOMBAT";
		_x setDir 0;
		(group _x) setBehaviour "COMBAT";
		(group _x) setCombatMode "BLUE";
		[[_x, 8] call BCT_waitUnitInit, "blind hold fixture: soldier initialised"] call BCT_assertTrue;
	} forEach [_mate, _holder];
	_holder setPosATL (_base vectorAdd _holderAt);
	_holder setUnitPos "MIDDLE";
	_mate setUnitPos "UP";
	doStop _holder;
	[[{ stance _holder == "CROUCH" && { currentCommand _holder == "STOP" } }, 8] call BCT_waitUntil, "blind hold fixture: the holder crouches"] call BCT_assertTrue;
	// The enemy settles behind a screen: he is in full view for a moment where he is created.
	private _screen = createVehicle ["Land_CncWall4_F", _holder getPos [1, 0], [], 0, "CAN_COLLIDE"];
	_screen setDir 0;
	private _enemy = [east, _base vectorAdd [0, 75, 0]] call BCT_spawnUnit;
	_enemy allowDamage false;
	_enemy setUnitPos "UP";
	removeAllWeapons _enemy;
	_enemy disableAI "ALL";
	[_enemy, 8] call BCT_waitUnitInit;
	sleep 1;
	deleteVehicle _screen;
	[_holder, _mate, _enemy, [_wall]]
};

// Puts the holder into bCombat's STOP with a hold of his own, in a quiet spell. Call unscheduled.
private _bhHold = {
	params ["_u", "_anchor", "_threat", ["_minimum", 5], ["_cap", 30]];
	if ([_u, "move"] call bcombat_fnc_owner_holds) then { [_u, "move"] call bcombat_fnc_owner_release; };
	[_u, _anchor, getPosATL _u, []] call bcombat_fnc_cover_claim_move;
	[_u, "move", ["STOP", getPosATL _u]] call bcombat_fnc_owner_note_issued;
	[_u, time + _minimum, time + _cap, 5, _threat] call bcombat_fnc_cover_hold_begin;
	{ _u setVariable [_x, time - 60]; } forEach ["bcombat_fire_time", "bcombat_suppression_time", "bcombat_task_end_time"];
	_u setVariable ["bcombat_initiative", nil];
	_u setVariable ["bcombat_suppression_level", 0];
	_u setVariable ["bcombat_disposition", 0.5];
};

[_bhMake, _bhHold]
