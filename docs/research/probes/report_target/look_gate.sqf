// The same question of the mod: what does it cost a soldier who looks over his cover on a squad mate's sighting that the enemy becomes his
// target only once he has seen the man himself? The scene of report_target.sqf with bCombat's own hold and look, dev feature Cover on.
//   line     the target comes with a clear line to where the enemy really is, up to 8 m from the place reported
//   narrow   the same up to 2 m
//   sight    as the mod has it
// Line: L arm|enemy|metres|what he did|from the choice in s: up, clear line, own sight, target, first round|rounds in the look|rounds in 20 s|
//   the look lasted s   ("-" never)
bcombat_dev_cover = true;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = true;
bcombat_allow_halt_cover = false;
bcombat_allow_contact_cover = false;
HP_sighted = bcombat_fnc_blind_sighted;
bcombat_fnc_blind_sighted = {
	params ["_unit", "_enemy"];
	switch (_unit getVariable ["HP_arm", ""]) do {
		case "line": { true };
		case "narrow": { aimPos _enemy distance2D (((_unit getVariable "bcombat_fire_state") get "opening") select 2) <= 2 };
		default { _this call HP_sighted };
	}
};
private _listed = { params ["_u"]; (_u targetsQuery [objNull, sideUnknown, "", [], 0]) select { _x params ["", "_who", "_side"]; _side == east && { !isNull _who } } };
private _run = {
	params ["_o", "_arm", "_moves", "_range", "_listed"];
	private _wall = createVehicle ["Land_HBarrier_3_F", _o, [], 0, "CAN_COLLIDE"];
	_wall setDir 0;
	_wall setPosATL (_o vectorAdd [0, 0, -0.23]);
	private _g = createGroup [west, true];
	private _mate = _g createUnit ["B_Soldier_F", _o vectorAdd [14, -2, 0], [], 0, "NONE"];
	private _u = _g createUnit ["B_Soldier_F", _o vectorAdd [0, -2.84, 0], [], 0, "NONE"];
	_g setBehaviour "COMBAT"; _g setCombatMode "BLUE";
	{ _x allowDamage false; _x allowFleeing 0; _x disableAI "PATH"; _x disableAI "AUTOCOMBAT"; _x setDir 0; } forEach [_mate, _u];
	_u setPosATL (_o vectorAdd [0, -2.84, 0]);
	_u setUnitPos "MIDDLE"; _mate setUnitPos "UP"; doStop _u;
	_u setVariable ["HP_arm", _arm];
	private _until = time + 10;
	waitUntil { sleep 0.1; stance _u == "CROUCH" && { currentCommand _u == "STOP" } || { time > _until } };
	private _screen = createVehicle ["Land_CncWall4_F", _u getPos [1, 0], [], 0, "CAN_COLLIDE"];
	_screen setDir 0;
	private _e = (createGroup [east, true]) createUnit ["O_Soldier_F", _o vectorAdd [0, _range, 0], [], 0, "NONE"];
	_e allowDamage false; _e setUnitPos "UP"; removeAllWeapons _e;
	{ _e disableAI _x; } forEach ["TARGET", "AUTOTARGET", "AUTOCOMBAT", "FSM", "WEAPONAIM"];
	_e setBehaviour "CARELESS";
	sleep 1;
	deleteVehicle _screen;
	_until = time + 20;
	waitUntil { sleep 0.1; ([_mate, _e] call bcombat_fnc_blind_sight_age) >= 0 || { time > _until } };
	if (_moves) then { _e forceWalk true; _e doMove (_o vectorAdd [40, _range, 0]); } else { _e disableAI "PATH"; };
	// Until his own list names the enemy: at once within 75 m, seconds later at 150 m.
	_until = time + 20;
	waitUntil { sleep 0.1; count ([_u] call _listed) > 0 || { time > _until } };
	sleep 2;
	private _shots = [];
	_u setVariable ["HP_shots", _shots];
	_u addEventHandler ["Fired", { params ["_u"]; (_u getVariable "HP_shots") pushBack time; }];
	private _did = "";
	private _t0 = time;
	isNil {
		private _at = getPosATL _u;
		[_u, _mate, _at, []] call bcombat_fnc_cover_claim_move;
		[_u, "move", ["STOP", _at]] call bcombat_fnc_owner_note_issued;
		[_u, time, time + 60, 5, _mate] call bcombat_fnc_cover_hold_begin;
		{ _u setVariable [_x, time - 60]; } forEach ["bcombat_fire_time", "bcombat_suppression_time", "bcombat_task_end_time"];
		_u setVariable ["bcombat_initiative", nil];
		_u setVariable ["bcombat_disposition", 0.5];
		_u setUnitPos "AUTO";
		_u enableAI "PATH";
		_g setCombatMode "YELLOW";
		{ _x setUnitCombatMode (["YELLOW", "BLUE"] select (_x == _mate)); } forEach [_u, _mate];
		private _before = (_u targetKnowledge _e) select 2;
		private _why = createHashMapFromArray [["unit", _u], ["level", 0], ["bold", 0.5], ["stance", [_u] call bcombat_fnc_stance_get]];
		private _blind = [_u] call bcombat_fnc_blind_situation;
		if (count _blind > 0) then { [_why, _blind] call bcombat_fnc_blind_look; };
		_why = str (_blind getOrDefault ["why", "not blind"]);
		_did = [_u, objNull, true, false, true] call bcombat_fnc_initiative_try;
		_did = format ["%1 %2 %3 %4", _why, _did, (((_u getVariable ["bcombat_fire_state", createHashMap]) getOrDefault ["opening", []]) param [3, ""]), parseNumber (_before > 0)];
	};
	private _marks = [-1, -1, -1, -1];
	private _over = -1;
	_until = time + 20;
	waitUntil {
		sleep 0.05;
		private _state = _u getVariable ["bcombat_fire_state", createHashMap];
		private _looks = "opening" in _state;
		if (!_looks && { _over < 0 }) then { _over = time - _t0; };
		private _is = [
			_looks && { [_u] call bcombat_fnc_peek_reached },
			_looks && { [_u] call bcombat_fnc_peek_reached } && { ([_u, _e] call bcombat_fnc_visibility) > bcombat_visibility_threshold },
			((_u targetKnowledge _e) select 2) > _t0,
			_looks && { _state getOrDefault ["visible", false] }
		];
		{ if (_x < 0 && { _is select _forEachIndex }) then { _marks set [_forEachIndex, time - _t0]; }; } forEach _marks;
		time > _until
	};
	private _say = { if (_this < 0) then { "-" } else { _this toFixed 1 } };
	(["L " + _arm, ["still", "walks"] select _moves, _range, _did] + (_marks apply { _x call _say })
		+ [((_shots param [0, _t0 - 1]) - _t0) call _say, { _over < 0 || { _x - _t0 <= _over } } count _shots, count _shots, _over call _say] joinString "|") call HP_log;
	[_u] call bcombat_fnc_task_clear;
	{ deleteVehicle _x; } forEach [_u, _mate, _e, _wall];
};
private _cases = [];
{ private _range = _x; { private _moves = _x; { _cases pushBack [_x, _moves, _range]; } forEach ["line", "narrow", "sight"]; } forEach [false, true]; } forEach (missionNamespace getVariable ["HP_ranges", [35, 75]]);
for "_round" from 1 to 4 do {
	private _lanes = [];
	{ _lanes pushBack (([[700 + 1300 * (_forEachIndex % 6), 700 + 1200 * floor (_forEachIndex / 6), 0]] + _x + [_listed]) spawn _run); } forEach _cases;
	waitUntil { sleep 0.5; _lanes findIf { !scriptDone _x } < 0 };
};
true
