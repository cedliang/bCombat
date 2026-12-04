// A/B benchmark: cover against a shooter the soldier cannot place (roadmap A3, incoming-fire bearing).
// Each trial is a passive soldier by an 8 m stone wall that runs east-west, and a shooter nobody can perceive:
// hidden (hideObjectGlobal) and silenced, so neither the engine nor bCombat's reveal tells the soldier where it is.
// Its rounds are spawned 6.5 mm bullets with setShotParents, fired from its eyes to pass 1.2 m east of the soldier's
// chest, so they fly through the engine and every build receives the same Suppressed events. Every scenario runs its
// trials side by side, applies the same stimulus to each, then samples every 0.1 s. Metrics per trial:
//   coverTask    1 if a bCombat move-to-cover task was ever active
//   protected    1 if the soldier was ever shielded from the shooter (BCB_isExposed)
//   tProtected   seconds from the first round until first shielded ("na" if never)
//   exposedFrac  fraction of samples with the soldier exposed
//   endExposed   1 if exposed at the end of the window
//   farSide      1 if the soldier ends on the far side of the wall's line from the shooter
//   moved        metres moved from the start position
//   endStance    stance at the end of the window
// Fixture sanity: the soldier must start exposed and must never place the shooter (get_threat_anchor).
call compile preprocessFileLineNumbers "bench\helpers.sqf";

private _savedDetail = bcombat_degradation_distance;
private _savedRadius = bcombat_cover_radius;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_cover_radius = [40, 25];

// [id, window (s), trials, subject offset, shooter offset, rounds, skill]
// Offsets are relative to the wall centre; the wall spans about x = -4..4. "rounds" is how many rounds, 1.5 s apart.
// "skill" is the soldier's bcombat_skill, set after init. A soldier on the shooter's side of the wall is left out on
// purpose: the round then strikes the wall beside it, and that gives it knowledge of the shooter in every build.
// The low-skill scenario is the control: its bearing is too vague for the cover gate, so both builds should match.
private _scenarios = [
	["unseen_end_north_pass", 12, 4, [5.5, 0], [0, 100], 1, 0.5],
	["unseen_end_south_pass", 12, 4, [5.5, 0], [0, -100], 1, 0.5],
	["unseen_end_north_sustained", 15, 4, [5.5, 0], [0, 100], 7, 0.5],
	["unseen_end_north_250m_pass", 12, 4, [5.5, 0], [0, 250], 1, 0.5],
	["unseen_end_north_250m_lowskill_pass", 12, 4, [5.5, 0], [0, 250], 1, 0.1]
];

private _fireRound = {
	params ["_shooter", "_unit"];
	private _from = eyePos _shooter;
	private _to = (getPosASL _unit) vectorAdd [1.2, 0, 1.3];
	private _dir = vectorNormalized (_to vectorDiff _from);
	private _b = createVehicle ["B_65x39_Caseless", [0, 0, 1000], [], 0, "CAN_COLLIDE"];
	_b setPosASL _from;
	_b setShotParents [_shooter, _shooter];
	_b setVectorDirAndUp [_dir, [0, 0, 1]];
	_b setVelocity (_dir vectorMultiply 800);
};

{
	_x params ["_name", "_window", "_trials", "_unitOff", "_shooterOff", "_rounds", "_skill"];
	if !([_name] call BCB_runScenario) then { continue; };
	private _row = _forEachIndex;

	private _cases = [];
	for "_t" from 0 to (_trials - 1) do {
		private _base = [3000 + _t * 120, 3000 + _row * 150, 0];
		private _wall = createVehicle ["Land_Stone_8m_F", _base, [], 0, "CAN_COLLIDE"];
		_wall setDir 0;
		private _unit = [west, _base vectorAdd [_unitOff select 0, _unitOff select 1, 0]] call BCT_spawnUnit;
		private _shooter = [east, _base vectorAdd [_shooterOff select 0, _shooterOff select 1, 0]] call BCT_spawnUnit;
		[_unit] call BCB_prepPassive;
		_shooter allowDamage false;
		_shooter disableAI "ALL";
		_shooter hideObjectGlobal true;
		_shooter addPrimaryWeaponItem "muzzle_snds_H";
		_cases pushBack [_unit, _shooter, _wall, _base];
	};

	private _ready = true;
	{
		_x params ["_unit", "_shooter"];
		if !([_unit, 8] call BCT_waitUnitInit && { [_shooter, 8] call BCT_waitUnitInit }) then { _ready = false; };
	} forEach _cases;
	[_ready, format ["%1: fixture units should initialize", _name]] call BCT_assertTrue;
	// After init, which sets bcombat_skill from the unit's skill.
	{ (_x select 0) setVariable ["bcombat_skill", _skill]; } forEach _cases;
	{
		_x params ["_unit", "_shooter"];
		[[_unit, _shooter] call BCB_isExposed, format ["%1: fixture: the soldier should start exposed", _name]] call BCT_assertTrue;
	} forEach _cases;

	// [first protected time, exposed samples, cover task seen, start position, placed the shooter]
	private _stats = _cases apply { [-1, 0, false, getPosASL (_x select 0), false] };
	private _samples = 0;
	private _t0 = time;
	private _nextRound = _t0;
	private _fired = 0;

	while { time - _t0 < _window } do {
		if (_fired < _rounds && { time >= _nextRound }) then {
			isNil { { [_x select 1, _x select 0] call _fireRound; } forEach _cases; };
			_fired = _fired + 1;
			_nextRound = _nextRound + 1.5;
		};

		_samples = _samples + 1;
		{
			_x params ["_unit", "_shooter"];
			private _st = _stats select _forEachIndex;
			if ([_unit, _shooter] call BCB_isExposed) then {
				_st set [1, (_st select 1) + 1];
			} else {
				if ((_st select 0) < 0) then { _st set [0, time - _t0]; };
			};
			if (([_unit] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_move_to_cover") then { _st set [2, true]; };
			if (([_unit, _shooter] call bcombat_fnc_get_threat_anchor) select 0) then { _st set [4, true]; };
		} forEach _cases;
		sleep 0.1;
	};

	{
		_x params ["_unit", "_shooter", "_wall", "_base"];
		(_stats select _forEachIndex) params ["_tProt", "_exposed", "_coverTask", "_startASL", "_placed"];
		[_placed, format ["%1: fixture: the soldier should never place the shooter", _name]] call BCT_assertFalse;
		private _dy = ((getPosASL _unit) select 1) - (_base select 1);
		[_name, _forEachIndex, [
			["coverTask", [0, 1] select _coverTask],
			["protected", [0, 1] select (_tProt >= 0)],
			["tProtected", ["na", _tProt toFixed 1] select (_tProt >= 0)],
			["exposedFrac", (_exposed / (_samples max 1)) toFixed 2],
			["endExposed", [0, 1] select ([_unit, _shooter] call BCB_isExposed)],
			["farSide", [0, 1] select (_dy * (_shooterOff select 1) < 0)],
			["moved", ((getPosASL _unit) distance2D _startASL) toFixed 1],
			["endStance", stance _unit]
		]] call BCB_emit;

		[[_unit, _shooter]] call BCT_cleanup;
		deleteVehicle _wall;
	} forEach _cases;
	sleep 0.5;
} forEach _scenarios;

bcombat_degradation_distance = _savedDetail;
bcombat_cover_radius = _savedRadius;
bcombat_player_positions_until = -1;
