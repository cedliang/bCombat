// Controlled benchmark for native ATTACK cover travel and conditional hold retention.
// Adapted from Gemini 4e27efe. Sampled mode alone cannot detect a same-frame interruption.
// Observer ground truth is strictly independent of soldier decision inputs.
// Emits compact 0.5 s [ATA_TRACE] lines on trial 0 of each scenario for offline HTML replay.
//
// Scenarios:
//   travel_native_attack  45 s, 4 trials: RED attacking subordinate under live fire, cover wall 16 m west (no hop)
//   travel_hop_attack     45 s, 4 trials: RED attacking subordinate under live fire, cover wall 8 m west (hop allowed)
//   hold_tall_blind       45 s, 4 trials: RED attacking subordinate at cover hold behind tall concrete wall; fire stops at 5 s
//   hold_low_productive   45 s, 4 trials: RED attacking subordinate at cover hold behind lowered H-barrier (rise-clear); fire stops at 4 s
//   hold_contact_loss     45 s, 4 trials: RED attacking subordinate at low barrier; enemy relocates unseen behind distant wall at 12 s
//   buried_order_compat   30 s, 4 trials: RED attacking subordinate with buried private doMove 45 m east + cover request west
//   player_engage_compat  30 s, 4 trials: player-led (stubbed) subordinate in ATTACK behind low barrier with cover hold + incoming fire

call compile preprocessFileLineNumbers "bench\helpers.sqf";

private _savedDetail = bcombat_degradation_distance;
private _savedDanger = bcombat_danger_max_distance;
private _savedSides = +bcombat_allowed_sides;
private _savedSmoke = bcombat_allow_smoke_grenades;
private _savedHop = bcombat_allow_driven_movement;
private _savedHalt = bcombat_allow_halt_cover;
private _savedInit = bcombat_allow_initiative;
private _savedPlayerCover = bcombat_allow_player_group_cover;
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_smoke_grenades = false;
bcombat_allowed_sides = [west];

private _scenarios = [
	["travel_native_attack", 45, 4, 0],
	["travel_hop_attack", 45, 4, 0],
	["hold_tall_blind", 45, 4, 0],
	["hold_low_productive", 45, 4, 0],
	["hold_contact_loss", 45, 4, 0],
	["buried_order_compat", 30, 4, 0],
	["player_engage_compat", 30, 4, 0]
];

private _atkCmds = ["ATTACK", "ATTACKFIRE", "ATTACK AND FIRE"];

// Independent observer torso screening count against true enemy eyePos (0..3).
private _obsScreen = {
	params ["_actor", "_enemy", "_walls"];
	if (isNull _enemy || { !alive _enemy } || { _walls isEqualTo [] }) exitWith { 0 };
	private _from = eyePos _enemy;
	{
		private _to = _actor modelToWorldWorld (_actor selectionPosition [_x, "HitPoints"]);
		private _hit = (lineIntersectsSurfaces [_from, _to, _actor, _enemy, true, 1, "FIRE", "GEOM"]) param [0, []];
		(_walls findIf { _x in _hit }) >= 0
	} count ["pelvis", "spine2", "spine3"]
};

// Independent observer clear sight + fresh personal knowledge check.
private _obsSight = {
	params ["_actor", "_enemy"];
	if (isNull _enemy || { !alive _enemy }) exitWith { false };
	private _raw = _actor targetKnowledge _enemy;
	if !((_raw select 1) && { (_raw select 2) > 0 } && { time - (_raw select 2) <= 2 } && { (_raw select 6) distance2D _enemy < 2.5 }) exitWith { false };
	private _v = [_actor, "VIEW", _enemy];
	(_v checkVisibility [eyePos _actor, eyePos _enemy]) > 0.5
		|| { (_v checkVisibility [eyePos _actor, aimPos _enemy]) > 0.5 }
};

private _logTrace = {
	params ["_scen", "_t", "_base", "_actor", "_enemy", "_screen", "_sight", "_shots", "_pinned", "_choice"];
	private _ap = getPosATL _actor;
	private _ep = getPosATL _enemy;
	private _cmd = (currentCommand _actor splitString " ") joinString "_";
	if (_cmd == "") then { _cmd = "NONE"; };
	private _ch = if (_choice == "") then { "-" } else { _choice };
	diag_log format [
		"[ATA_TRACE] scen=%1 t=%2 ux=%3 uy=%4 dir=%5 st=%6 cmd=%7 cm=%8 fs=%9 sup=%10 sc=%11 si=%12 sh=%13 pin=%14 ch=%15 ex=%16 ey=%17",
		_scen, _t toFixed 2,
		((_ap select 0) - (_base select 0)) toFixed 2, ((_ap select 1) - (_base select 1)) toFixed 2,
		round (getDir _actor), stance _actor, _cmd, unitCombatMode _actor,
		(getForcedSpeed _actor) toFixed 2, round (_actor getVariable ["bcombat_suppression_level", 0]),
		_screen, [0, 1] select _sight, _shots, [0, 1] select _pinned, _ch,
		((_ep select 0) - (_base select 0)) toFixed 1, ((_ep select 1) - (_base select 1)) toFixed 1
	];
};

private _gridPos = {
	params ["_t"];
	[1400 + (_t mod 2) * 3200, 1400 + floor (_t / 2) * 3200, 0]
};

{
	_x params ["_name", "_window", "_trials"];
	if !([_name] call BCB_runScenario) then { continue; };

	call BCB_beginIsolationCheck;
	BCB_shots = createHashMap;
	BCB_lastShot = createHashMap;
	private _cleanup = [];
	private _cases = [];
	private _origPlayerLed = bcombat_fnc_is_player_led;
	private _playerGroups = [];

	bcombat_allow_halt_cover = false;
	bcombat_allow_initiative = true;
	bcombat_allow_driven_movement = !(_name in ["travel_native_attack", "buried_order_compat"]);
	bcombat_allow_player_group_cover = true;

	for "_t" from 0 to (_trials - 1) do {
		private _base = [_t] call _gridPos;
		private _walls = [];
		private _wallSpecs = [];
		private _grp = createGroup [west, true];
		private _units = [];
		private _enemy = objNull;
		private _extraWalls = [];

		switch (_name) do {
			case "travel_native_attack";
			case "travel_hop_attack": {
				private _wx = [-16, -8] select (_name == "travel_hop_attack");
				private _w = createVehicle ["Land_CncWall4_F", _base vectorAdd [_wx, 2, 0], [], 0, "CAN_COLLIDE"];
				_w setDir 0;
				_w setPosATL (_base vectorAdd [_wx, 2, 0]);
				_walls pushBack _w;
				_wallSpecs pushBack ["Land_CncWall4_F", _wx, 2, 0];
				private _spawns = if (_name == "travel_hop_attack") then {
					[[4, -2, 0], [0, -2, 0], [0, 0, 0], [0, 2, 0]]
				} else {
					[[6, -2, 0], [0, -2, 0], [0, 0, 0], [0, 2, 0]]
				};
				{
					private _u = _grp createUnit ["B_Soldier_F", _base vectorAdd _x, [], 0, "NONE"];
					_u allowDamage false;
					_u allowFleeing 0;
					_u setDir 0;
					[_u, _t] call BCB_watchTrialUnit;
					[_u] call BCB_trackShots;
					_units pushBack _u;
				} forEach _spawns;
				(leader _grp) disableAI "PATH";
				(leader _grp) disableAI "FIREWEAPON";
				_grp setBehaviour "COMBAT";
				_grp setCombatMode "RED";
				_enemy = [east, _base vectorAdd [0, 95, 0]] call BCT_spawnUnit;
				_enemy allowDamage false;
				_enemy allowFleeing 0;
				_enemy disableAI "PATH";
				_enemy setUnitPos "UP";
				_enemy setDir 180;
				(group _enemy) setBehaviour "COMBAT";
				(group _enemy) setCombatMode "YELLOW";
				[_enemy, _t] call BCB_watchTrialUnit;
				_cases pushBack [_t, _base, _grp, _units, _enemy, _walls, _wallSpecs, _base vectorAdd [_wx, -0.5, 0], createHashMap];
			};
			case "hold_tall_blind";
			case "hold_low_productive";
			case "hold_contact_loss";
			case "player_engage_compat": {
				private _wallClass = switch (_name) do {
					case "hold_tall_blind": { "Land_CncWall4_F" };
					case "hold_low_productive": { "Land_HBarrier_3_F" };
					default { "Land_CncBarrier_F" };
				};
				private _wallDz = [0, -0.23] select (_name == "hold_low_productive");
				private _offsets = if (_name == "hold_tall_blind") then { [[0, 0, 0]] } else { [[-3, 0, _wallDz], [0, 0, _wallDz], [3, 0, _wallDz]] };
				{
					_wallSpecs pushBack [_wallClass, _x select 0, _x select 1, _x select 2];
				} forEach _offsets;
				private _ldr = _grp createUnit ["B_Soldier_F", _base vectorAdd (if (_name == "hold_contact_loss") then { [0, -45, 0] } else { [-6, -5, 0] }), [], 0, "NONE"];
				private _actorOff = switch (_name) do {
					case "hold_tall_blind": { [0, -1.4, 0] };
					case "hold_low_productive": { [0, -1.8, 0] };
					default { [0, -1.45, 0] };
				};
				private _actor = _grp createUnit ["B_Soldier_F", _base vectorAdd _actorOff, [], 0, "NONE"];
				private _extra1 = _grp createUnit ["B_Soldier_F", _base vectorAdd (if (_name == "hold_contact_loss") then { [-3, -45, 0] } else { [-10, -5, 0] }), [], 0, "NONE"];
				_units = [_ldr, _actor, _extra1];
				{
					_x allowDamage false;
					_x allowFleeing 0;
					_x setDir 0;
					[_x, _t] call BCB_watchTrialUnit;
					[_x] call BCB_trackShots;
				} forEach _units;
				{ _x disableAI "PATH"; _x disableAI "MOVE"; _x disableAI "FIREWEAPON"; } forEach [_ldr, _extra1];
				if (_name == "hold_contact_loss") then {
					{
						_x setUnitPos "DOWN";
					} forEach [_ldr, _extra1];
					{
						_x params ["_ox", "_oy", "_od"];
						private _bw = createVehicle ["Land_Stone_8m_F", _base vectorAdd [_ox, -45 + _oy, 0], [], 0, "CAN_COLLIDE"];
						_bw setDir _od;
						_bw setPosATL (_base vectorAdd [_ox, -45 + _oy, 0]);
						_cleanup pushBack _bw;
					} forEach [[0, 4, 0], [0, -4, 0], [4, 0, 90], [-4, 0, 90]];
				};
				_actor setPosATL (_base vectorAdd _actorOff);
				_actor setUnitPosWeak "Middle";
				_actor setVariable ["bcombat_stance", "Middle"];
				_actor disableAI "PATH";
				_actor disableAI "FIREWEAPON";
				_grp setBehaviour "COMBAT";
				_grp setCombatMode "BLUE";
				if (_name == "player_engage_compat") then { _playerGroups pushBack _grp; };
				private _eDist = [70, 65] select (_name == "hold_contact_loss");
				_enemy = [east, _base vectorAdd [0, _eDist, 0]] call BCT_spawnUnit;
				_enemy allowDamage false;
				_enemy allowFleeing 0;
				_enemy disableAI "PATH";
				_enemy disableAI "FIREWEAPON";
				_enemy setUnitPos "UP";
				_enemy setDir 180;
				(group _enemy) setBehaviour "COMBAT";
				(group _enemy) setCombatMode "BLUE";
				[_enemy, _t] call BCB_watchTrialUnit;
				_cases pushBack [_t, _base, _grp, _units, _enemy, _walls, _wallSpecs, _base vectorAdd _actorOff, createHashMap];
			};
			case "buried_order_compat": {
				private _w = createVehicle ["Land_CncWall4_F", _base vectorAdd [-14, 2, 0], [], 0, "CAN_COLLIDE"];
				_w setDir 0;
				_w setPosATL (_base vectorAdd [-14, 2, 0]);
				_walls pushBack _w;
				_wallSpecs pushBack ["Land_CncWall4_F", -14, 2, 0];
				for "_i" from 0 to 3 do {
					private _u = _grp createUnit ["B_Soldier_F", _base vectorAdd [_i * 3, 0, 0], [], 0, "NONE"];
					_u allowDamage false;
					_u allowFleeing 0;
					_u setDir 0;
					[_u, _t] call BCB_watchTrialUnit;
					[_u] call BCB_trackShots;
					_units pushBack _u;
				};
				(leader _grp) disableAI "PATH";
				(leader _grp) disableAI "FIREWEAPON";
				_grp setBehaviour "COMBAT";
				_grp setCombatMode "RED";
				_enemy = [east, _base vectorAdd [0, 90, 0]] call BCT_spawnUnit;
				_enemy allowDamage false;
				_enemy allowFleeing 0;
				_enemy disableAI "PATH";
				_enemy disableAI "FIREWEAPON";
				_enemy setUnitPos "UP";
				_enemy setDir 180;
				(group _enemy) setBehaviour "COMBAT";
				(group _enemy) setCombatMode "BLUE";
				[_enemy, _t] call BCB_watchTrialUnit;
				_cases pushBack [_t, _base, _grp, _units, _enemy, _walls, _wallSpecs, _base vectorAdd [-14, -0.5, 0], createHashMap];
			};
		};
		_cleanup append _units;
		_cleanup append _walls;
		_cleanup append [_grp, _enemy, group _enemy];
	};

	if (_name == "player_engage_compat") then {
		BCT_ataPlayerGrps = _playerGroups;
		bcombat_fnc_is_player_led = { params [["_u", objNull]]; !isNull _u && { (group _u) in BCT_ataPlayerGrps } };
	};

	private _ready = true;
	{
		_x params ["", "", "", "_units", "_enemy"];
		{ if !([_x, 8] call BCT_waitUnitInit) then { _ready = false; }; } forEach (_units + [_enemy]);
	} forEach _cases;
	[_ready, format ["%1: fixture units initialized", _name]] call BCT_assertTrue;

	// Setup phase: establish personal sight (for hold cases), spawn barriers, then establish ATTACK before t = 0.
	{
		_x params ["_t", "_base", "_grp", "_units", "_enemy", "_walls", "_wallSpecs", "_coverPos", "_st"];
		if (_t == 0) then {
			diag_log format ["[ATA_WALLS] scen=%1 walls=%2", _name, _wallSpecs];
		};
		{ _x reveal [_enemy, 4]; } forEach _units;
		_enemy reveal [_units select 1, 4];
		if (_name in ["hold_tall_blind", "hold_low_productive", "hold_contact_loss", "player_engage_compat"]) then {
			(_units select 1) doWatch _enemy;
		};
	} forEach _cases;

	if (_name in ["hold_tall_blind", "hold_low_productive", "hold_contact_loss", "player_engage_compat"]) then {
		// Stage 1: acquire personal sight while crouched and BLUE (zero shots fired).
		[{
			_cases findIf {
				_x params ["", "", "", "_units", "_enemy"];
				private _a = _units select 1;
				!((_a targetKnowledge _enemy) select 1) || { stance _a != "CROUCH" }
			} < 0
		}, 10, 0.1] call BCT_waitUntil;

		// Stage 2: spawn cover barriers, issue buried STOP, switch to RED, and wait for ATTACK to stack over STOP.
		{
			_x params ["", "_base", "_grp", "_units", "_enemy", "_walls", "_wallSpecs"];
			{
				_x params ["_cls", "_wx", "_wy", "_wz"];
				private _p = _base vectorAdd [_wx, _wy, _wz];
				private _w = createVehicle [_cls, _p, [], 0, "CAN_COLLIDE"];
				_w setDir 0;
				_w setPosATL _p;
				_walls pushBack _w;
				_cleanup pushBack _w;
			} forEach _wallSpecs;
			private _a = _units select 1;
			_a doWatch objNull;
			doStop _a;
			_a enableAI "FIREWEAPON";
			_grp setCombatMode "RED";
			_a setUnitCombatMode "RED";
			_a doTarget _enemy;
		} forEach _cases;

		[{
			_cases findIf {
				_x params ["", "", "", "_units"];
				!(currentCommand (_units select 1) in _atkCmds)
			} < 0
		}, 15, 0.1] call BCT_waitUntil;

		{
			_x params ["", "", "", "", "_enemy"];
			if (_name in ["hold_tall_blind", "hold_low_productive"]) then {
				(group _enemy) setCombatMode "YELLOW";
				_enemy enableAI "FIREWEAPON";
			};
		} forEach _cases;
	} else {
		[{
			_cases findIf {
				_x params ["", "", "", "_units"];
				((_units select [1, 3]) findIf { currentCommand _x in _atkCmds }) < 0
			} < 0
		}, 15, 0.1] call BCT_waitUntil;
	};

	// Bind subjects, attach FiredMan/HitPart tracking, and trigger t=0 stimulus
	private _t0 = time;
	{
		_x params ["_t", "_base", "_grp", "_units", "_enemy", "_walls", "_wallSpecs", "_coverPos", "_st"];
		private _actor = if (_name in ["hold_tall_blind", "hold_low_productive", "hold_contact_loss", "player_engage_compat"]) then {
			_units select 1
		} else {
			private _atks = (_units select [1, 3]) select { currentCommand _x in _atkCmds };
			if (_atks isNotEqualTo []) then { _atks select 0 } else { _units select 1 }
		};
		_st set ["actor", _actor];
		_st set ["preAttack", [0, 1] select (currentCommand _actor in _atkCmds)];
		_st set ["startPos", getPosATL _actor];
		_st set ["lastTrace", -10];
		// FiredMan runs later, outside the scenario loop's local scope.
		private _minScreen = [2, 1] select (_name in ["hold_contact_loss", "hold_low_productive"]);
		_actor setVariable ["ATA_ctx", [_enemy, _walls, _st, _minScreen]];
		_actor addEventHandler ["FiredMan", {
			params ["_a", "_wep", "", "", "", "", "_proj"];
			if (_wep != primaryWeapon _a) exitWith {};
			(_a getVariable "ATA_ctx") params ["_e", "_ws", "_s", "_minScreen"];
			_s set ["shots", (_s getOrDefault ["shots", 0]) + 1];
			private _tRel = time - (_s getOrDefault ["t0", time]);
			if (_tRel < 12) then { _s set ["preShots", (_s getOrDefault ["preShots", 0]) + 1]; };
			if (_tRel >= 5) then { _s set ["shotsAfter", (_s getOrDefault ["shotsAfter", 0]) + 1]; };
			private _from = eyePos _e;
			private _sc = {
				private _to = _a modelToWorldWorld (_a selectionPosition [_x, "HitPoints"]);
				private _hit = (lineIntersectsSurfaces [_from, _to, _a, _e, true, 1, "FIRE", "GEOM"]) param [0, []];
				(_ws findIf { _x in _hit }) >= 0
			} count ["pelvis", "spine2", "spine3"];
			if (_sc >= _minScreen) then { _s set ["screenShots", (_s getOrDefault ["screenShots", 0]) + 1]; };
			_proj setVariable ["ATA_shot", [_a, _sc, _tRel]];
		}];
		_enemy addEventHandler ["HitPart", {
			(_this select 0) params ["", "_from", "_proj"];
			(_proj getVariable ["ATA_shot", [objNull, 0, 0]]) params ["_a", "_sc", "_tRel"];
			if (isNull _a || { _a != _from }) exitWith {};
			_proj setVariable ["ATA_shot", nil];
			private _s = (_a getVariable "ATA_ctx") select 2;
			_s set ["impactHits", (_s getOrDefault ["impactHits", 0]) + 1];
			if (_sc >= 2 || { _sc >= 1 && { (_a distance2D (_s get "startPos")) <= 3.0 } }) then {
				_s set ["screenHits", (_s getOrDefault ["screenHits", 0]) + 1];
				if (_tRel < 12) then { _s set ["preScreenHits", (_s getOrDefault ["preScreenHits", 0]) + 1]; };
			};
		}];
		_st set ["t0", _t0];

		switch (_name) do {
			case "travel_native_attack";
			case "travel_hop_attack": {
				_actor setVariable ["bcombat_owner_log", []];
				([_actor, _enemy] call bcombat_fnc_get_threat_anchor) params ["", "_tASL"];
				if (_tASL isEqualTo []) then { _tASL = eyePos _enemy; };
				private _meta = createHashMapFromArray [["class", "hard"], ["height", "full"], ["threatASL", _tASL]];
				private _ok = [_actor, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_coverPos, _walls select 0, 2, _meta], _enemy, "incoming fire"]] call bcombat_fnc_task_set;
				_st set ["requested", [0, 1] select _ok];
				if (_name == "travel_hop_attack") then { [_actor, _enemy] call BCB_closePass; };
			};
			case "hold_tall_blind";
			case "hold_low_productive";
			case "hold_contact_loss";
			case "player_engage_compat": {
				private _ldr = _units select 0;
				private _holdPos = getPosATL _actor;
				isNil {
					_actor enableAI "PATH";
					[_actor, _ldr, _holdPos, []] call bcombat_fnc_cover_claim_move;
					[_actor, "move", ["STOP", _holdPos]] call bcombat_fnc_owner_note_issued;
					[_actor, time + 4, time + 38, 4, _enemy] call bcombat_fnc_cover_hold_begin;
				};
				if (_name == "hold_tall_blind") then {
					[_actor, 1, 45, time + 6, time + 12, time + 20, _enemy] call bcombat_fnc_fsm_trigger;
				};
				if (_name == "hold_low_productive") then {
					[_actor, 1, 30, time + 5, time + 10, time + 18, _enemy] call bcombat_fnc_fsm_trigger;
				};
				if (_name == "player_engage_compat") then {
					[_actor, 1, 40, time + 6, time + 12, time + 20, _enemy] call bcombat_fnc_fsm_trigger;
				};
			};
			case "buried_order_compat": {
				private _privGoal = (getPosATL _actor) vectorAdd [45, -4, 0];
				_privGoal set [2, 0];
				_st set ["privGoal", _privGoal];
				_actor doMove _privGoal;
				_actor setVariable ["bcombat_owner_log", []];
				private _meta = createHashMapFromArray [["class", "hard"], ["height", "full"], ["threatASL", eyePos _enemy]];
				[_actor, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_coverPos, _walls select 0, 2, _meta], _enemy, "incoming fire"]] call bcombat_fnc_task_set;
			};
		};
	} forEach _cases;

	// Main sampling loop (0.1 s cadence, 0.5 s trace output for trial 0)
	while { time - _t0 < _window } do {
		private _dt = time - _t0;
		{
			_x params ["_t", "_base", "_grp", "_units", "_enemy", "_walls", "", "_coverPos", "_st"];
			(_units + [_enemy]) call BCB_sampleTrialTargets;
			private _actor = _st get "actor";

			// Mid-scenario stimuli
			if (_name == "travel_hop_attack" && { _dt >= 10 } && { !(_st getOrDefault ["ceasefire", false]) }) then {
				_st set ["ceasefire", true];
				(group _enemy) setCombatMode "BLUE";
				_enemy disableAI "FIREWEAPON";
			};
			if (_name == "hold_tall_blind" && { _dt >= 5 } && { !(_st getOrDefault ["ceasefire", false]) }) then {
				_st set ["ceasefire", true];
				(group _enemy) setCombatMode "BLUE";
				_enemy disableAI "FIREWEAPON";
			};
			if (_name == "hold_low_productive" && { _dt >= 4 } && { !(_st getOrDefault ["ceasefire", false]) }) then {
				_st set ["ceasefire", true];
				(group _enemy) setCombatMode "BLUE";
				_enemy disableAI "FIREWEAPON";
			};
			if (_name == "hold_contact_loss" && { _dt >= 12 } && { !(_st getOrDefault ["movedEnemy", false]) }) then {
				_st set ["movedEnemy", true];
				private _hw = createVehicle ["Land_Stone_8m_F", _base vectorAdd [30, 62, 0], [], 0, "CAN_COLLIDE"];
				_hw setDir 0;
				_hw setPosATL (_base vectorAdd [30, 62, 0]);
				private _hw2 = createVehicle ["Land_Stone_8m_F", _base vectorAdd [26, 66, 0], [], 0, "CAN_COLLIDE"];
				_hw2 setDir 90;
				_hw2 setPosATL (_base vectorAdd [26, 66, 0]);
				_cleanup append [_hw, _hw2];
				_enemy setPosATL (_base vectorAdd [30, 67, 0]);
				_st set ["posAtLoss", getPosATL _actor];
			};
			if (_name == "buried_order_compat" && { _dt >= 10 } && { !(_st getOrDefault ["killedEnemy", false]) }) then {
				_st set ["killedEnemy", true];
				_enemy allowDamage true;
				_enemy setDamage 1;
			};
			if (_name == "travel_hop_attack" && { _dt < 9.5 } && { _dt - (_st getOrDefault ["lastPass", -10]) >= 2.0 }) then {
				_st set ["lastPass", _dt];
				[_actor, _enemy] call BCB_closePass;
			};

			private _sc = [_actor, _enemy, _walls] call _obsScreen;
			private _si = [_actor, _enemy] call _obsSight;
			private _inAtk = currentCommand _actor in _atkCmds;
			private _pinned = !isNil { _actor getVariable "bcombat_cover_pause" } && { getForcedSpeed _actor == 0.01 };
			private _choice = if (_pinned) then { "paused" } else { "" };
			private _startPos = _st get "startPos";
			private _distStart = _actor distance2D _startPos;

			_st set ["samples", (_st getOrDefault ["samples", 0]) + 1];
			if (_sc >= 2) then { _st set ["screenS", (_st getOrDefault ["screenS", 0]) + 1]; };
			if (_sc >= 2 && { _si }) then { _st set ["jointS", (_st getOrDefault ["jointS", 0]) + 1]; };
			if (_sc == 0) then { _st set ["exposedS", (_st getOrDefault ["exposedS", 0]) + 1]; };
			if (_pinned) then { _st set ["pinnedS", (_st getOrDefault ["pinnedS", 0]) + 1]; };
			if (_inAtk) then { _st set ["atkS", (_st getOrDefault ["atkS", 0]) + 1]; };
			if (_distStart <= 3.0) then { _st set ["within3S", (_st getOrDefault ["within3S", 0]) + 1]; };
			if ([_actor] call BCB_isIdleWithKnowledge && { [_actor, "move"] call bcombat_fnc_owner_holds }) then {
				_st set ["idleHoldS", (_st getOrDefault ["idleHoldS", 0]) + 1];
			};

			// Scenario-specific event timestamps
			if (_name in ["travel_native_attack", "travel_hop_attack"]) then {
				if (_sc == 3 && { !("tProtect" in _st) }) then { _st set ["tProtect", _dt]; };
				if (_dt <= 10) then {
					_st set ["ufN", (_st getOrDefault ["ufN", 0]) + 1];
					if (_sc >= 2) then { _st set ["ufScreen", (_st getOrDefault ["ufScreen", 0]) + 1]; };
					if (_sc == 0) then { _st set ["ufExp", (_st getOrDefault ["ufExp", 0]) + 1]; };
				} else {
					if (_actor distance2D _coverPos > 3.0 && { "tProtect" in _st } && { !("tDepartAfterQuiet" in _st) }) then {
						_st set ["tDepartAfterQuiet", _dt - 10];
					};
				};
				private _entries = _actor getVariable ["bcombat_owner_log", []];
				if ((_entries findIf { (_x select 1) == "cover" && { (_x select 2) in ["holding", "arrived"] } }) >= 0 && { !("arrivedAt" in _st) }) then {
					_st set ["arrivedAt", _dt];
				};
				if ("arrivedAt" in _st && { _dt - (_st get "arrivedAt") >= 0.5 } && { _inAtk } && { !("atkRetT" in _st) }) then {
					_st set ["atkRetT", _dt - (_st get "arrivedAt")];
				};
			};
			if (_name == "hold_tall_blind") then {
				if (_dt <= 5) then {
					_st set ["ufN", (_st getOrDefault ["ufN", 0]) + 1];
					if (_sc >= 2) then { _st set ["ufScreen", (_st getOrDefault ["ufScreen", 0]) + 1]; };
				} else {
					if (_distStart > 3.0 && { !("tDepart3m" in _st) }) then { _st set ["tDepart3m", _dt - 5]; };
					if (_distStart > 3.0 && { _si }) then { _st set ["reacqSight", 1]; };
				};
			};
			if (_name == "hold_contact_loss") then {
				if (_dt < 12) then {
					_st set ["preN", (_st getOrDefault ["preN", 0]) + 1];
					if (_distStart <= 3.0) then { _st set ["preStay", (_st getOrDefault ["preStay", 0]) + 1]; };
				} else {
					private _pLoss = _st getOrDefault ["posAtLoss", _startPos];
					private _dLoss = _actor distance2D _pLoss;
					_st set ["maxPostMove", (_st getOrDefault ["maxPostMove", 0]) max _dLoss];
					if (_dLoss > 3.0 && { !("tDepartLoss" in _st) }) then { _st set ["tDepartLoss", _dt - 12]; };
					if (_dLoss > 3.0 && { _si }) then { _st set ["reacqAfterLoss", 1]; };
				};
			};
			if (_name == "player_engage_compat") then {
				if (getForcedSpeed _actor == 0 || { _actor getVariable ["bcombat_fire_stopped", false] }) then { _st set ["fsZeroS", (_st getOrDefault ["fsZeroS", 0]) + 1]; };
				if (unitCombatMode _actor == "BLUE") then { _st set ["sawBlue", 1]; };
			};

			if (_t == 0 && { _dt - (_st get "lastTrace") >= 0.48 }) then {
				_st set ["lastTrace", _dt];
				[_name, _dt, _base, _actor, _enemy, _sc, _si, _st getOrDefault ["shots", 0], _pinned, _choice] call _logTrace;
			};
		} forEach _cases;
		sleep 0.1;
	};

	// Emit per-trial rows
	{
		_x params ["_t", "_base", "", "", "_enemy", "", "", "_coverPos", "_st"];
		private _actor = _st get "actor";
		private _n = (_st getOrDefault ["samples", 0]) max 1;
		private _entries = _actor getVariable ["bcombat_owner_log", []];
		private _arrived = [0, 1] select ((_entries findIf { (_x select 1) == "cover" && { (_x select 2) in ["holding", "arrived"] } }) >= 0);
		private _abandoned = [0, 1] select ((_entries findIf { (_x select 1) == "cover" && { (_x select 2) == "abandoned" } }) >= 0);
		private _claimed = [0, 1] select ((_entries findIf { (_x select 1) == "cover" && { (_x select 2) == "moving" } }) >= 0);
		private _pairs = [];
		switch (_name) do {
			case "travel_native_attack": {
				_pairs = [
					["preAttack", _st get "preAttack"],
					["claimed", _claimed],
					["arrived", _arrived],
					["abandoned", _abandoned],
					["tProtect", if ("tProtect" in _st) then { (_st get "tProtect") toFixed 2 } else { "na" }],
					["exposedFrac", ((_st getOrDefault ["exposedS", 0]) / _n) toFixed 3],
					["screenFrac", ((_st getOrDefault ["screenS", 0]) / _n) toFixed 3],
					["shots", _st getOrDefault ["shots", 0]],
					["screenHits", _st getOrDefault ["screenHits", 0]],
					["attackReturned", [0, 1] select ("atkRetT" in _st)],
					["endDistCover", (_actor distance2D _coverPos) toFixed 1]
				];
			};
			case "travel_hop_attack": {
				private _ufN = (_st getOrDefault ["ufN", 0]) max 1;
				_pairs = [
					["preAttack", _st get "preAttack"],
					["arrived", _arrived],
					["tProtect", if ("tProtect" in _st) then { (_st get "tProtect") toFixed 2 } else { "na" }],
					["screenUnderFire", ((_st getOrDefault ["ufScreen", 0]) / _ufN) toFixed 3],
					["exposedUnderFire", ((_st getOrDefault ["ufExp", 0]) / _ufN) toFixed 3],
					["tDepartAfterQuiet", if ("tDepartAfterQuiet" in _st) then { (_st get "tDepartAfterQuiet") toFixed 2 } else { "na" }],
					["shots", _st getOrDefault ["shots", 0]],
					["pinnedFrac", ((_st getOrDefault ["pinnedS", 0]) / _n) toFixed 3]
				];
			};
			case "hold_tall_blind": {
				private _ufN = (_st getOrDefault ["ufN", 0]) max 1;
				_pairs = [
					["preAttack", _st get "preAttack"],
					["screenUnderFire", ((_st getOrDefault ["ufScreen", 0]) / _ufN) toFixed 3],
					["departed", [0, 1] select ("tDepart3m" in _st)],
					["tDepart3m", if ("tDepart3m" in _st) then { (_st get "tDepart3m") toFixed 2 } else { "na" }],
					["reacqSight", _st getOrDefault ["reacqSight", 0]],
					["shotsAfter", _st getOrDefault ["shotsAfter", 0]],
					["impactHits", _st getOrDefault ["impactHits", 0]],
					["idleHoldFrac", ((_st getOrDefault ["idleHoldS", 0]) / _n) toFixed 3],
					["pinnedFrac", ((_st getOrDefault ["pinnedS", 0]) / _n) toFixed 3],
					["endStop", [0, 1] select (currentCommand _actor == "STOP")]
				];
			};
			case "hold_low_productive": {
				_pairs = [
					["preAttack", _st get "preAttack"],
					["stayWithin3mFrac", ((_st getOrDefault ["within3S", 0]) / _n) toFixed 3],
					["screenFrac", ((_st getOrDefault ["screenS", 0]) / _n) toFixed 3],
					["jointFrac", ((_st getOrDefault ["jointS", 0]) / _n) toFixed 3],
					["exposedOpenFrac", ((_st getOrDefault ["exposedS", 0]) / _n) toFixed 3],
					["shots", _st getOrDefault ["shots", 0]],
					["screenShots", _st getOrDefault ["screenShots", 0]],
					["screenHits", _st getOrDefault ["screenHits", 0]],
					["pinnedFrac", ((_st getOrDefault ["pinnedS", 0]) / _n) toFixed 3]
				];
			};
			case "hold_contact_loss": {
				private _preN = (_st getOrDefault ["preN", 0]) max 1;
				_pairs = [
					["preAttack", _st get "preAttack"],
					["preStayFrac", ((_st getOrDefault ["preStay", 0]) / _preN) toFixed 3],
					["preShots", _st getOrDefault ["preShots", 0]],
					["preScreenHits", _st getOrDefault ["preScreenHits", 0]],
					["postDeparted", [0, 1] select ("tDepartLoss" in _st)],
					["tDepartAfterLoss", if ("tDepartLoss" in _st) then { (_st get "tDepartLoss") toFixed 2 } else { "na" }],
					["postDistMoved", (_st getOrDefault ["maxPostMove", 0]) toFixed 1],
					["reacqAfterLoss", _st getOrDefault ["reacqAfterLoss", 0]],
					["pinnedFrac", ((_st getOrDefault ["pinnedS", 0]) / _n) toFixed 3]
				];
			};
			case "buried_order_compat": {
				private _goal = _st get "privGoal";
				private _dGoal = _actor distance2D _goal;
				private _prog = ((_st get "startPos") distance2D _goal) - _dGoal;
				_pairs = [
					["preAttack", _st get "preAttack"],
					["attackClaimed", _claimed],
					["buriedSurvived", [0, 1] select (_prog >= 15)],
					["progressEast", _prog toFixed 1],
					["goalDistEnd", _dGoal toFixed 1]
				];
			};
			case "player_engage_compat": {
				_pairs = [
					["preAttack", _st get "preAttack"],
					["attackFrac", ((_st getOrDefault ["atkS", 0]) / _n) toFixed 3],
					["sampledBlue", _st getOrDefault ["sawBlue", 0]],
					["interruptions", { (_x select 1) == "attack" && { (_x select 2) in ["interrupted","yielded"] } } count _entries],
					["neverPinned", [0, 1] select ((_st getOrDefault ["pinnedS", 0]) == 0)],
					["fsZeroFrac", ((_st getOrDefault ["fsZeroS", 0]) / _n) toFixed 3],
					["movedAway", ((_actor distance2D (_st get "startPos"))) toFixed 1]
				];
			};
		};
		[_name, _t, _pairs] call BCB_emit;
	} forEach _cases;

	if (_name == "player_engage_compat") then {
		bcombat_fnc_is_player_led = _origPlayerLed;
		BCT_ataPlayerGrps = nil;
	};
	[_cleanup] call BCT_cleanup;
	[_name] call BCB_endIsolationCheck;
	BCB_shots = nil;
	BCB_lastShot = nil;
	sleep 0.5;
} forEach _scenarios;

bcombat_degradation_distance = _savedDetail;
bcombat_danger_max_distance = _savedDanger;
bcombat_allowed_sides = _savedSides;
bcombat_allow_smoke_grenades = _savedSmoke;
bcombat_allow_driven_movement = _savedHop;
bcombat_allow_halt_cover = _savedHalt;
bcombat_allow_initiative = _savedInit;
bcombat_allow_player_group_cover = _savedPlayerCover;
bcombat_player_positions_until = -1;
