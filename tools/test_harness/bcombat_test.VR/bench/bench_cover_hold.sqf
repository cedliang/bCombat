// A/B benchmark: how long a subordinate holds cover and how it rejoins its leader (cover hold & exit).
// Each trial is a two-man group and a scripted, unarmed shooter 19 m north of an 8 m stone wall that runs east-west.
// The group stands in LINE formation facing west: the leader 2.5 m south of the wall, in its lee, and the subject on
// its slot 5 m to the leader's right, which puts it 2.5 m north of the wall, in the open between the wall and the
// shooter. A close pass sends the subject round an end of the wall to cover directly behind it (about 6 s), where it
// holds with the leader as its anchor; its hand-back takes it round the wall again, into the open. The fixture keeps
// the formation facing west until the leader is ordered to move (see _pinFormation). Close passes target only the
// subject. Both soldiers are passive (no damage, hold fire), so neither fires and the leader never
// counts as a squadmate engaging the threat. Every scenario runs its trials side by side, applies the same stimulus
// to each, then samples every 0.1 s. The decision log (bcombat_owner_log) is read as it grows, so entries that age
// out of its 10-entry window still count. Metrics per trial:
//   coverTask         1 if a bCombat move-to-cover task was ever active
//   coverMoves        cover moves started (decision-log "moving" entries)
//   held              1 if the subject ever held cover (a "holding" entry)
//   holds             number of "holding" entries
//   tHold             seconds from the first pass to the first "holding" entry ("na" if none)
//   tRelease          seconds from the LAST pass to the first "released" entry; negative means the hold ended
//                     while fire continued ("na" if never released in the window)
//   releasedUnderFire 1 if the first release came before the last pass
//   releaseReason     reason of the first "released" entry, spaces as underscores ("na" if none)
//   exposedDuringFire fraction of samples exposed from the first pass until 1 s after the last (BCB_isExposed)
//   exposedAfter      fraction of samples exposed after that
//   tRejoin           seconds from the last pass until the subject, after its first release, is back at its slot:
//                     out of STOP, within 5 m of its formation position and with nothing solid in between ("na" if
//                     never). In COMBAT the engine settles a formation member up to about 4 m from its slot, and
//                     the clear-line condition keeps a spot behind the wall, near the slot, from counting
//   endDistLeader     metres from the leader at the end of the window
//   rejoined          1 if within 10 m of the leader at the end
//   endStop           1 if the subject's command is still STOP at the end
//   leaderMoved       metres the leader moved from its start (fixture check: ~0 unless ordered to move)
call compile preprocessFileLineNumbers "bench\helpers.sqf";

private _savedDetail = bcombat_degradation_distance;
private _savedRadius = bcombat_cover_radius;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_cover_radius = [40, 25];

// Offsets from the wall centre. The wall runs east-west and is about 8.5 m long; the shooter is north.
private _shooterOff = [0, 19];
private _leaderOff = [0, -2.5];
private _subjectOff = [0, 2.5];
private _formDir = 270;

// [id, window (s), trials, options]
// Options: "fireFor" passes every 1.5 s while less than this many seconds have passed (default: one pass);
// "leaderMoveAt"/"leaderMoveTo" order the leader (doMove) to an offset from its start that many seconds in.
// "separate" places the leader 40 m away during the detour to isolate the absolute distance check at arrival.
// Compare tHold to tRelease + the last pass time, and check actual separation at the end independently.
private _scenarios = [
	["squad_sustained_20s", 40, 4, createHashMapFromArray [["fireFor", 20]]],
	["squad_single_pass", 30, 4, createHashMap],
	["squad_leader_moves", 30, 4, createHashMapFromArray [["leaderMoveAt", 6], ["leaderMoveTo", [28.3, -28.3]]]],
	["squad_gap_during_travel", 45, 4, createHashMapFromArray [["separate", true], ["fireFor", 12]]]
];

{
	_x params ["_name", "_window", "_trials", "_opts"];
	if !([_name] call BCB_runScenario) then { continue; };
	private _row = _forEachIndex;
	private _fireFor = _opts getOrDefault ["fireFor", 0];
	private _interval = 1.5;
	// The planned schedule: passes at 0, 1.5, ... while under _fireFor seconds, else a single pass at 0.
	private _plannedLast = if (_fireFor > 0) then { _interval * (ceil (_fireFor / _interval) - 1) } else { 0 };
	private _fireEnd = _plannedLast + 1;
	private _moveAt = _opts getOrDefault ["leaderMoveAt", -1];
	private _moveTo = _opts getOrDefault ["leaderMoveTo", []];
	private _separate = _opts getOrDefault ["separate", false];

	private _cases = [];
	for "_t" from 0 to (_trials - 1) do {
		private _base = [3000 + _t * 120, 5000 + _row * 150, 0];
		private _wall = createVehicle ["Land_Stone_8m_F", _base, [], 0, "CAN_COLLIDE"];
		_wall setDir 0;
		private _shooter = [east, _base vectorAdd [_shooterOff select 0, _shooterOff select 1, 0]] call BCT_spawnUnit;
		[_shooter] call BCB_prepUnarmed;
		_shooter disableAI "ALL";
		_shooter setDir 180;

		private _grp = createGroup [west, true];
		private _leaderPos = _base vectorAdd [_leaderOff select 0, _leaderOff select 1, 0];
		private _leader = _grp createUnit ["B_Soldier_F", _leaderPos, [], 0, "NONE"];
		_leader setPosATL _leaderPos;
		_leader setDir _formDir;
		_grp setFormation "LINE";
		_grp setFormDir _formDir;
		// The second soldier's LINE slot is 5 m to the leader's right: facing west, 5 m north, in front of the wall.
		private _subjectPos = _base vectorAdd [_subjectOff select 0, _subjectOff select 1, 0];
		private _unit = _grp createUnit ["B_Soldier_F", _subjectPos, [], 0, "NONE"];
		_unit setPosATL _subjectPos;
		_unit setDir _formDir;
		{ [_x] call BCB_prepPassive; } forEach [_leader, _unit];
		_cases pushBack [_unit, _leader, _shooter, _wall, _base, _leaderPos];
	};

	private _ready = true;
	{
		_x params ["_unit", "_leader", "_shooter"];
		if !([_unit, 8] call BCT_waitUnitInit && { [_leader, 8] call BCT_waitUnitInit } && { [_shooter, 8] call BCT_waitUnitInit }) then { _ready = false; };
	} forEach _cases;
	[_ready, format ["%1: fixture units should initialize", _name]] call BCT_assertTrue;

	{
		_x params ["_unit", "_leader", "_shooter"];
		_unit doFollow _leader;
		_unit reveal [_shooter, 4];
	} forEach _cases;
	// The fixture holds the formation facing west, as a mission order would, so the slot stays in front of the wall.
	// Left alone, the leader swings the formation toward the threat once it learns of it (about 3 degrees a second),
	// which carries the slot round behind the wall's east end and makes where the subject rejoins depend on when.
	private _pinFormation = {
		{
			private _leader = _x select 1;
			if (abs (((formationDirection _leader) - _formDir + 540) mod 360 - 180) > 1) then {
				(group _leader) setFormDir _formDir;
			};
		} forEach _cases;
	};
	// Let the subjects settle on their slots before the first pass.
	private _settleUntil = time + 2;
	// Check attachment after the last sleep as well. A late native ATTACK
	// can detach the subject in that frame. Keep the same start assertions.
	while { time < _settleUntil || { time < _settleUntil + 2 && {
		_cases findIf { formationLeader (_x select 0) != (_x select 1) } >= 0
	} } } do {
		call _pinFormation;
		// A native ATTACK can detach a subject even in BLUE. Restore the fixture before timing.
		{
			_x params ["_unit", "_leader"];
			if (formationLeader _unit != _leader) then { _unit doFollow _leader; };
		} forEach _cases;
		sleep 0.1;
	};

	{
		_x params ["_unit", "_leader", "_shooter"];
		private _slotErr = _unit distance2D (formationPosition _unit);
		[
			group _unit == group _leader && { leader group _unit == _leader } && { formationLeader _unit == _leader } && { _slotErr < 2 },
			format ["%1 trial %2: the subject should stand on its formation slot under the leader (slot %3 m away, cmd=%4)", _name, _forEachIndex, _slotErr toFixed 1, currentCommand _unit]
		] call BCT_assertTrue;
		[[_unit, _shooter] call BCB_isExposed, format ["%1 trial %2: the subject should start exposed", _name, _forEachIndex]] call BCT_assertTrue;
		[!([_leader, _shooter] call BCB_isExposed), format ["%1 trial %2: the leader should start sheltered", _name, _forEachIndex]] call BCT_assertTrue;
	} forEach _cases;

	// [log entries seen, cover task seen, cover moves, holds, first hold time, first release time, release reason,
	//  exposed during fire, samples during fire, exposed after, samples after, rejoin time, leader took the order]
	private _stats = _cases apply { [[], false, 0, 0, -1, -1, "na", 0, 0, 0, 0, -1, false] };
	private _t0 = time;
	private _nextPass = _t0;
	private _lastPass = 0;
	private _ordered = false;

	while { time - _t0 < _window } do {
		if (time >= _nextPass) then {
			isNil {
				{ [_x select 0, _x select 2] call BCB_closePass; } forEach _cases;
			};
			_lastPass = time - _t0;
			_nextPass = if (_fireFor > 0 && { (_nextPass + _interval) - _t0 < _fireFor }) then { _nextPass + _interval } else { 1e9 };
		};
		if (!_ordered) then { call _pinFormation; };
		if (!_ordered && { _separate } && { time - _t0 >= 1 }) then {
			_ordered = true;
			{
				_x params ["", "_leader", "", "", "", "_leaderPos"];
				_leader setPosATL (_leaderPos vectorAdd [0, -40, 0]);
			} forEach _cases;
		};
		if (!_ordered && { _moveAt >= 0 } && { time - _t0 >= _moveAt }) then {
			_ordered = true;
			{
				_x params ["", "_leader", "", "", "", "_leaderPos"];
				_leader doMove (_leaderPos vectorAdd [_moveTo select 0, _moveTo select 1, 0]);
			} forEach _cases;
		};

		private _elapsed = time - _t0;
		{
			_x params ["_unit", "_leader", "_shooter"];
			private _st = _stats select _forEachIndex;
			private _seen = _st select 0;
			{
				private _entry = _x;
				if ((_seen findIf { _x isEqualTo _entry }) < 0) then {
					_seen pushBack _entry;
					_entry params ["_when", "_activity", "_phase", "", "", ["_reason", ""]];
					if (_activity == "cover" && { _when >= _t0 }) then {
						switch (_phase) do {
							case "moving": { _st set [2, (_st select 2) + 1]; };
							case "holding": {
								_st set [3, (_st select 3) + 1];
								if ((_st select 4) < 0) then { _st set [4, _when - _t0]; };
							};
							case "released": {
								if ((_st select 5) < 0) then {
									_st set [5, _when - _t0];
									_st set [6, (_reason splitString " ") joinString "_"];
								};
							};
						};
					};
				};
			} forEach (_unit getVariable ["bcombat_owner_log", []]);

			if (([_unit] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_move_to_cover") then { _st set [1, true]; };
			private _exposed = [0, 1] select ([_unit, _shooter] call BCB_isExposed);
			if (_elapsed <= _fireEnd) then {
				_st set [7, (_st select 7) + _exposed];
				_st set [8, (_st select 8) + 1];
			} else {
				_st set [9, (_st select 9) + _exposed];
				_st set [10, (_st select 10) + 1];
			};
			if ((_st select 11) < 0 && { (_st select 5) >= 0 } && { currentCommand _unit != "STOP" }) then {
				private _slotASL = AGLToASL (formationPosition _unit);
				if (
					_unit distance2D _slotASL <= 5
					&& { (lineIntersectsSurfaces [(getPosASL _unit) vectorAdd [0, 0, 1], _slotASL vectorAdd [0, 0, 1], _unit, _leader, true, 1, "GEOM", "NONE"]) isEqualTo [] }
				) then {
					_st set [11, _elapsed];
				};
			};
			if (_ordered && { currentCommand _leader == "MOVE" }) then { _st set [12, true]; };
		} forEach _cases;
		sleep 0.1;
	};

	if (_moveAt >= 0) then {
		private _missed = [];
		{ if !((_stats select _forEachIndex) select 12) then { _missed pushBack _forEachIndex; }; } forEach _cases;
		[_missed isEqualTo [], format ["%1: every leader should take the move order (missed trials %2)", _name, _missed]] call BCT_assertTrue;
	};

	{
		_x params ["_unit", "_leader", "_shooter", "_wall", "_base", "_leaderPos"];
		(_stats select _forEachIndex) params [
			"", "_coverTask", "_coverMoves", "_holds", "_tHold", "_tReleased", "_reason",
			"_expFire", "_nFire", "_expAfter", "_nAfter", "_tRejoin"
		];
		private _distLeader = _unit distance2D _leader;
		private _pairs = [
			["coverTask", [0, 1] select _coverTask],
			["coverMoves", _coverMoves],
			["held", [0, 1] select (_holds > 0)],
			["holds", _holds],
			["tHold", ["na", _tHold toFixed 1] select (_tHold >= 0)],
			["tRelease", ["na", (_tReleased - _lastPass) toFixed 1] select (_tReleased >= 0)],
			["releasedUnderFire", [0, 1] select (_tReleased >= 0 && { _tReleased < _lastPass })],
			["releaseReason", _reason],
			["exposedDuringFire", (_expFire / (_nFire max 1)) toFixed 2],
			["exposedAfter", (_expAfter / (_nAfter max 1)) toFixed 2],
			["tRejoin", ["na", (_tRejoin - _lastPass) toFixed 1] select (_tRejoin >= 0)],
			["endDistLeader", _distLeader toFixed 1],
			["rejoined", [0, 1] select (_distLeader <= 10)],
			["endStop", [0, 1] select (currentCommand _unit == "STOP")],
			["leaderMoved", (_leader distance2D _leaderPos) toFixed 1]
		];
		if (_separate) then {
			_pairs pushBack ["firstHoldSeconds", ["na", (_tReleased - _tHold) toFixed 1] select (_tHold >= 0 && { _tReleased >= _tHold })];
		};
		[_name, _forEachIndex, _pairs] call BCB_emit;

		[[_unit, _leader, _shooter]] call BCT_cleanup;
		deleteVehicle _wall;
	} forEach _cases;
	sleep 0.5;
} forEach _scenarios;

bcombat_degradation_distance = _savedDetail;
bcombat_cover_radius = _savedRadius;
bcombat_player_positions_until = -1;
