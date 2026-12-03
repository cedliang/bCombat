// Builds [subject, target, objects]. The target is seen in the open first, then the cover goes up,
// so the subject's knowledge is a fresh personal sighting.
// _walls: [[class, offset from base], ...]; offsets are relative to _base. North is the threat side.
private _iniMake = {
	params ["_base", "_walls", "_subOff", "_tgtOff", ["_mode", "YELLOW"]];
	private _sub = [west, _base vectorAdd _subOff] call BCT_spawnUnit;
	private _tgt = [east, _base vectorAdd _tgtOff] call BCT_spawnUnit;
	_tgt allowDamage false;
	_tgt disableAI "ALL";
	removeAllWeapons _tgt;
	_sub allowDamage false;
	_sub allowFleeing 0;
	_sub disableAI "AUTOCOMBAT";
	_sub setDir 0;
	(group _sub) setBehaviour "COMBAT";
	(group _sub) setCombatMode "BLUE";
	[_sub, 8] call BCT_waitUnitInit;
	_sub reveal [_tgt, 4];
	[{ ((_sub targetKnowledge _tgt) select 2) >= 0 }, 6, 0.1] call BCT_waitUntil;
	private _objs = _walls apply {
		private _o = createVehicle [_x select 0, _base vectorAdd (_x select 1), [], 0, "CAN_COLLIDE"];
		_o setDir 0;
		_o
	};
	// Hold fire until the decision itself, so the danger queue and grenades stay out of the fixture.
	_sub setVariable ["BCT_mode", _mode];
	[_sub, _tgt, _objs]
};

// A quiet spell: nothing fired, no incoming fire, no recent task, no suppression, steady temperament.
private _iniQuiet = {
	params ["_u"];
	{ _u setVariable [_x, time - 60]; } forEach ["bcombat_fire_time", "bcombat_suppression_time", "bcombat_task_end_time"];
	_u setVariable ["bcombat_initiative", nil];
	_u setVariable ["bcombat_suppression_level", 0];
	_u setVariable ["bcombat_disposition", 0.5];
};

// One atomic decision with the layer switched on and the fixture's combat mode applied.
// _holdAfter puts the group back on hold fire straight after (for cases that must stay inert).
private _iniTry = {
	params ["_u", "_tgt", ["_holdAfter", false]];
	private _res = "";
	isNil {
		(group _u) setCombatMode (_u getVariable ["BCT_mode", "YELLOW"]);
		bcombat_allow_initiative = true;
		_res = [_u, _tgt, !isNil { _u getVariable "bcombat_cover_handoff" }] call bcombat_fnc_initiative_try;
		bcombat_allow_initiative = false;
		if (_holdAfter) then { (group _u) setCombatMode "BLUE"; };
	};
	_res
};

[_iniMake, _iniQuiet, _iniTry]
