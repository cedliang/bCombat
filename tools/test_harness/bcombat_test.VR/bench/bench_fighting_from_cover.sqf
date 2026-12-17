// A/B benchmark: fighting from an existing cover position.
// Uses only entry points present in the baseline build (optional new-helper runtime probe is guarded).
// Observer ground truth is strictly independent of decision inputs.
//
// Scenarios:
//   hold_geometry (45 s, 7 lanes, 3050 m grid spacing):
//     0 rise_sustained    real approach under fire to lowered H-barrier (-0.23 m), sustained enemy 75 m north
//     1 low_productive    0.71 m concrete barrier where crouching already provides a working opening
//     2 edge_productive   concrete wall edge where crouching already sees around cover
//     3 tall_blocked      2.6 m stone wall center, fully blocking (no rise available)
//     4 rise_short_window lowered H-barrier (-0.23 m), shutter wall blocks 14..22 s + renewed fire at 18 s
//     5 unseen_mover      mandatory control: enemy moves unseen behind a solid wall at t = 4 s
//     6 attack_and_order  RED fireteam with native ATTACK over cover hold + replacement Move at t = 30 s
//   approach_and_recover (40 s, 4 trials, 4800 m corner spacing):
//     Real 2-man squad approach from 6 m behind a bag-fence / lowered H-barrier line under a scripted
//     opening burst (0..2 s), natural landing, suppression recovery, renewed fire at 16 s, and
//     replacement Move at 30 s. All assignments are kept, including failed cover approaches.

call compile preprocessFileLineNumbers "bench\helpers.sqf";

private _savedDetail = bcombat_degradation_distance;
private _savedDanger = bcombat_danger_max_distance;
private _savedSides = +bcombat_allowed_sides;
private _savedSmoke = bcombat_allow_smoke_grenades;
private _savedDebug = bcombat_debug_enable;
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_smoke_grenades = false;
bcombat_debug_enable = true;

// [name, window, trials, ...]
private _scenarios = [
	["hold_geometry", 45, 7, createHashMap],
	["approach_and_recover", 40, 4, createHashMap]
];

// Independent observer screening helper: counts named barrier hits from true enemy eyePos.
BCB_ffcScreen = {
	params ["_actor", "_enemy", "_walls", "_bones", "_lod"];
	if (isNull _enemy || { !alive _enemy } || { _walls isEqualTo [] }) exitWith { 0 };
	private _from = eyePos _enemy;
	{
		private _to = _actor modelToWorldWorld (_actor selectionPosition [_x, _lod]);
		private _hit = (lineIntersectsSurfaces [_from, _to, _actor, _enemy, true, 1, "FIRE", "GEOM"]) param [0, []];
		(_walls findIf { _x in _hit }) >= 0
	} count _bones
};

// Build-independent current sight-fix + true VIEW joint observation check.
BCB_ffcJoint = {
	params ["_actor", "_enemy"];
	if (isNull _enemy || { !alive _enemy }) exitWith { false };
	private _raw = _actor targetKnowledge _enemy;
	private _fix = if (!isNil "bcombat_fnc_sight_fix") then {
		[_actor, _raw, time] call bcombat_fnc_sight_fix
	} else { [] };
	if (_fix isEqualTo []) exitWith { false };
	if ((_raw select 6) distance2D _enemy >= 2) exitWith { false };
	private _v = [_actor, "VIEW", _enemy];
	(_v checkVisibility [eyePos _actor, eyePos _enemy]) > 0.5
		|| { (_v checkVisibility [eyePos _actor, aimPos _enemy]) > 0.5 }
};

{
	_x params ["_name", "_window", "_trials"];
	if !([_name] call BCB_runScenario) then { continue; };

	call BCB_beginIsolationCheck;
	private _cleanup = [];
	private _lanes = [];

	if (_name == "hold_geometry") then {
		private _roles = ["rise_sustained", "low_productive", "edge_productive", "tall_blocked", "rise_short_window", "unseen_mover", "attack_and_order"];
		private _savedHalt = bcombat_allow_halt_cover;
		private _savedContact = bcombat_allow_contact_cover;
		private _savedIni = bcombat_allow_initiative;
		bcombat_allow_halt_cover = false;
		bcombat_allow_contact_cover = false;
		bcombat_allow_initiative = false;
		bcombat_allowed_sides = [west];
		{
			private _id = _forEachIndex;
			private _role = _x;
			private _base = [1150 + 3050 * (_id mod 3), 1150 + 3050 * floor (_id / 3), 0];
			private _coverSpecs = switch (_role) do {
				case "low_productive": { [["Land_CncBarrier_F", [-3, 0, 0]], ["Land_CncBarrier_F", [0, 0, 0]], ["Land_CncBarrier_F", [3, 0, 0]]] };
				case "edge_productive": { [["Land_CncWall4_F", [0, 0, 0]]] };
				case "tall_blocked": { [["Land_Stone_8m_F", [0, 0, 0]]] };
				case "unseen_mover": { [["Land_HBarrier_3_F", [-3, 0, -0.23]], ["Land_HBarrier_3_F", [0, 0, -0.23]], ["Land_HBarrier_3_F", [3, 0, -0.23]], ["Land_Stone_8m_F", [36, 92, 0]]] };
				default { [["Land_HBarrier_3_F", [-3, 0, -0.23]], ["Land_HBarrier_3_F", [0, 0, -0.23]], ["Land_HBarrier_3_F", [3, 0, -0.23]]] };
			};
			private _grp = createGroup [west, true];
			private _isSolo = _role == "unseen_mover";
			private _ldr = if (_isSolo) then { objNull } else { _grp createUnit ["B_Soldier_F", _base vectorAdd [-6, -5, 0], [], 0, "NONE"] };
			private _subOff = switch (_role) do {
				case "rise_sustained": { [0, -5.5, 0] };
				case "low_productive": { [0, -1.45, 0] };
				case "edge_productive": { [2.83, -6.35, 0] };
				case "tall_blocked": { [0, -1.35, 0] };
				default { [0, -1.65, 0] };
			};
			private _actor = _grp createUnit ["B_Soldier_F", _base vectorAdd _subOff, [], 0, "NONE"];
			private _enemyOff = [[0, 75, 0], [0, 38, 0]] select _isSolo;
			private _enemy = [east, _base vectorAdd _enemyOff] call BCT_spawnUnit;
			if (_isSolo) then { _ldr = _grp createUnit ["B_Soldier_F", _base vectorAdd [0, -45, 0], [], 0, "NONE"]; };
			_cleanup append [_ldr, _actor, _enemy, _grp];
			{
				[_x] call BCB_prepPassive;
				[_x, _id] call BCB_watchTrialUnit;
			} forEach [_ldr, _actor, _enemy];
			_ldr disableAI "PATH";
			_ldr disableAI "MOVE";
			_ldr disableAI "FIREWEAPON";
			if (_isSolo) then {
				_ldr setPosATL (_base vectorAdd [0, -45, 0]);
				_ldr setUnitPos "DOWN";
				// Enclose anchor leader in unseen_mover so it cannot share vision of the relocated target.
				{
					_x params ["_ox", "_oy", "_od"];
					private _bw = createVehicle ["Land_Stone_8m_F", _base vectorAdd [_ox, -45 + _oy, 0], [], 0, "CAN_COLLIDE"];
					_bw setDir _od;
					_bw setPosATL (_base vectorAdd [_ox, -45 + _oy, 0]);
					_cleanup pushBack _bw;
				} forEach [[0, 3.8, 0], [0, -3.8, 0], [3.8, 0, 90], [-3.8, 0, 90]];
			} else {
				_ldr setPosATL (_base vectorAdd [-6, -5, 0]);
			};
			_actor disableAI "PATH";
			_actor disableAI "FIREWEAPON";
			if (_isSolo) then {
				_actor setSkill ["spotTime", 1];
				_actor setSkill ["spotDistance", 1];
				_actor disableAI "FSM";
				_actor disableAI "HEARING";
				_actor disableAI "MOVE";
				_actor disableAI "COVER";
				_actor enableAI "CHECKVISIBLE";
				_actor enableAI "ANIM";
				_actor enableAI "WEAPONAIM";
				_grp setBehaviour "AWARE";
				_actor setBehaviour "AWARE";
			};
			_enemy disableAI "ALL";
			removeAllWeapons _enemy;
			_actor setPosATL (_base vectorAdd _subOff);
			_actor setDir 0;
			_enemy setPosATL (_base vectorAdd _enemyOff);
			_enemy setDir 180;
			_enemy setUnitPos "UP";
			private _wallObjs = [];
			if (_role in ["rise_sustained", "edge_productive"]) then {
				{
					_x params ["_cls", "_off"];
					private _pos = _base vectorAdd _off;
					private _w = createVehicle [_cls, _pos, [], 0, "CAN_COLLIDE"];
					_w setDir 0;
					_w setPosATL _pos;
					_wallObjs pushBack _w;
					_cleanup pushBack _w;
				} forEach _coverSpecs;
			};
			if (_role != "rise_sustained") then {
				_actor setUnitPosWeak "Middle";
				_actor setVariable ["bcombat_stance", "Middle"];
			};
			private _stats = createHashMapFromArray [
				["lastStance", ""], ["lastPeek", ""], ["movedUnseen", false],
				["shutter", objNull], ["renewed", false], ["ordered", false],
				["arrived", 0], ["lastTrace", -10], ["orderGap", -1], ["specs", _coverSpecs]
			];
			_lanes pushBack [_id, _role, _base, _actor, _ldr, _enemy, _wallObjs, _stats];
		} forEach _roles;

		{
			_x params ["", "", "", "_actor", "_ldr", "_enemy"];
			{ if (!isNull _x) then { [[_x, 8] call BCT_waitUnitInit, "hold_geometry unit init"] call BCT_assertTrue; }; } forEach [_actor, _ldr];
			if ((_x select 1) != "unseen_mover") then {
				_actor reveal [_enemy, 4];
				if (!isNull _ldr) then { _ldr reveal [_enemy, 4]; };
			} else {
				_actor doWatch _enemy;
			};
		} forEach _lanes;
		[{ (_lanes findIf { ((_x select 3) targetKnowledge (_x select 5)) select 2 < 0 }) < 0 }, 8, 0.1] call BCT_waitUntil;
		[{ (_lanes findIf { (_x select 1) != "rise_sustained" && { stance (_x select 3) != "CROUCH" } }) < 0 }, 6, 0.1] call BCT_waitUntil;
		// Issue doStop while PATH is still disabled, then spawn any deferred barriers after sighting.
		{
			_x params ["", "_role", "_base", "_actor", "", "", "_wallObjs", "_stats"];
			if (_role != "rise_sustained") then { doStop _actor; };
			if (_wallObjs isEqualTo []) then {
				{
					_x params ["_cls", "_off"];
					private _pos = _base vectorAdd _off;
					private _w = createVehicle [_cls, _pos, [], 0, "CAN_COLLIDE"];
					_w setDir 0;
					_w setPosATL _pos;
					if (_forEachIndex < 3) then { _wallObjs pushBack _w; };
					_cleanup pushBack _w;
				} forEach (_stats get "specs");
			};
		} forEach _lanes;
		// Wait for unseen_mover's natural targetKnowledge timestamp to freeze behind the barrier before resuming COMBAT.
		private _umLane = _lanes select 5;
		private _umActor = _umLane select 3;
		private _umEnemy = _umLane select 5;
		_umActor doWatch objNull;
		[{ time - ((_umActor targetKnowledge _umEnemy) select 2) > 1.5 }, 6, 0.1] call BCT_waitUntil;
		// Teleport unseen_mover's enemy behind its distant stone wall while S is frozen, then re-enable combat AI.
		private _umBase = _umLane select 2;
		private _umSideW = createVehicle ["Land_Stone_8m_F", _umBase vectorAdd [32, 90, 0], [], 0, "CAN_COLLIDE"];
		_umSideW setDir 30;
		_umSideW setPosATL (_umBase vectorAdd [32, 90, 0]);
		_cleanup pushBack _umSideW;
		_umEnemy setPosATL (_umBase vectorAdd [36, 94, 0]);
		(_umLane select 7) set ["movedUnseen", true];
		{ _umActor enableAI _x; } forEach ["FSM", "HEARING", "MOVE", "COVER"];
		(group _umActor) setBehaviour "COMBAT";
		_umActor setBehaviour "COMBAT";
		[{ (_lanes findIf { (_x select 1) != "rise_sustained" && { currentCommand (_x select 3) != "STOP" } }) < 0 }, 3, 0.05] call BCT_waitUntil;

		// Establish holds, attach independent FiredMan / HitPart linkage, and release PATH at t = 0.
		bcombat_allow_halt_cover = _savedHalt;
		bcombat_allow_contact_cover = _savedContact;
		bcombat_allow_initiative = _savedIni;
		{
			_x params ["_id", "_role", "", "_actor", "_ldr", "_enemy", "_coverWalls", "_stats"];
			_actor setVariable ["BCB_ffcCtx", [_enemy, _coverWalls, _stats]];
			_actor addEventHandler ["FiredMan", {
				params ["_a", "_wep", "", "", "", "", "_proj"];
				if (_wep != primaryWeapon _a) exitWith {};
				(_a getVariable "BCB_ffcCtx") params ["_e", "_cw", "_st"];
				_st set ["shots", (_st getOrDefault ["shots", 0]) + 1];
				private _tRef = _st getOrDefault ["t0", 0];
				if (time - _tRef >= 4) then { _st set ["lateShots", (_st getOrDefault ["lateShots", 0]) + 1]; };
				private _sc = [_a, _e, _cw, ["pelvis", "spine2", "spine3"], "HitPoints"] call BCB_ffcScreen;
				if (_sc == 3) then { _st set ["screenShots", (_st getOrDefault ["screenShots", 0]) + 1]; };
				if (_sc >= 2) then { _st set ["screen2Shots", (_st getOrDefault ["screen2Shots", 0]) + 1]; };
				if !("firstShotT" in _st) then { _st set ["firstShotT", time]; };
				_proj setVariable ["BCB_ffcShot", [_a, _sc]];
			}];
			_enemy addEventHandler ["HitPart", {
				(_this select 0) params ["", "_from", "_proj"];
				(_proj getVariable ["BCB_ffcShot", [objNull, 0]]) params ["_a", "_sc"];
				if (isNull _a || { _a != _from }) exitWith {};
				_proj setVariable ["BCB_ffcShot", nil];
				private _st = (_a getVariable "BCB_ffcCtx") select 2;
				private _k = ["otherHits", "screenHits"] select (_sc == 3);
				_st set [_k, (_st getOrDefault [_k, 0]) + 1];
				if (_sc >= 2) then { _st set ["screen2Hits", (_st getOrDefault ["screen2Hits", 0]) + 1]; };
			}];
			if (_role == "rise_sustained") then {
				_actor enableAI "FIREWEAPON";
				_actor enableAI "PATH";
				[_actor, _enemy] call BCB_closePass;
			} else {
				_actor doTarget objNull;
				_actor doWatch objNull;
				_actor enableAI "FIREWEAPON";
				isNil {
					[_actor, _ldr, getPosATL _actor, []] call bcombat_fnc_cover_claim_move;
					[_actor, "move", ["STOP", getPosATL _actor]] call bcombat_fnc_owner_note_issued;
					[_actor, time + 4, time + 35, 4, _enemy] call bcombat_fnc_cover_hold_begin;
				};
				_actor enableAI "PATH";
				_stats set ["arrived", 1];
				if (_role in ["rise_short_window", "tall_blocked", "attack_and_order"]) then {
					[_actor, 1, 32, time + 20, time + 35, time + 50, _enemy] call bcombat_fnc_fsm_trigger;
				};
				if (_role == "unseen_mover") then {
					[_actor, 1, 10, time + 12, time + 25, time + 40, _enemy] call bcombat_fnc_fsm_trigger;
				};
			};
			private _mode = ["YELLOW", "RED"] select (_role == "attack_and_order");
			(group _actor) setCombatMode _mode;
			_actor setUnitCombatMode _mode;
			if (_role == "attack_and_order") then { _actor doTarget _enemy; };
		} forEach _lanes;
	} else {
		// approach_and_recover: 4 isolated corner trials, real approach under opening burst.
		bcombat_allowed_sides = [west];
		private _corners = [[1400, 1400, 0], [6400, 1400, 0], [1400, 6400, 0], [6400, 6400, 0]];
		for "_id" from 0 to (_trials - 1) do {
			private _base = _corners select _id;
			private _cls = ["Land_BagFence_Long_F", "Land_HBarrier_3_F"] select (_id mod 2);
			private _dz = [0, -0.23] select (_id mod 2);
			private _coverWalls = [];
			{
				private _pos = _base vectorAdd [_x, 0, _dz];
				private _w = createVehicle [_cls, _pos, [], 0, "CAN_COLLIDE"];
				_w setDir 0;
				_w setPosATL _pos;
				_coverWalls pushBack _w;
				_cleanup pushBack _w;
			} forEach [-3, 0, 3];
			private _grp = createGroup [west, true];
			private _ldr = _grp createUnit ["B_Soldier_F", _base vectorAdd [-5, -6, 0], [], 0, "NONE"];
			private _actor = _grp createUnit ["B_Soldier_F", _base vectorAdd [0, -6, 0], [], 0, "NONE"];
			private _enemy = [east, _base vectorAdd [0, 75, 0]] call BCT_spawnUnit;
			_cleanup append [_ldr, _actor, _enemy, _grp];
			{
				[_x] call BCB_prepPassive;
				[_x, _id] call BCB_watchTrialUnit;
			} forEach [_ldr, _actor, _enemy];
			_ldr disableAI "PATH";
			_ldr disableAI "MOVE";
			_ldr disableAI "FIREWEAPON";
			_enemy disableAI "ALL";
			removeAllWeapons _enemy;
			_actor setDir 0;
			_enemy setDir 180;
			_enemy setUnitPos "UP";
			private _stats = createHashMapFromArray [
				["lastStance", ""], ["lastPeek", ""], ["renewed", false], ["ordered", false],
				["arrived", 0], ["burst2", false], ["lastTrace", -10], ["orderGap", -1]
			];
			_lanes pushBack [_id, _cls, _base, _actor, _ldr, _enemy, _coverWalls, _stats];
		};
		{
			_x params ["", "", "", "_actor", "_ldr", "_enemy", "_coverWalls", "_stats"];
			{ [[_x, 8] call BCT_waitUnitInit, "approach_and_recover unit init"] call BCT_assertTrue; } forEach [_actor, _ldr];
			_actor reveal [_enemy, 4];
			_ldr reveal [_enemy, 4];
			_actor setVariable ["BCB_ffcCtx", [_enemy, _coverWalls, _stats]];
			_actor addEventHandler ["FiredMan", {
				params ["_a", "_wep", "", "", "", "", "_proj"];
				if (_wep != primaryWeapon _a) exitWith {};
				(_a getVariable "BCB_ffcCtx") params ["_e", "_cw", "_st"];
				_st set ["shots", (_st getOrDefault ["shots", 0]) + 1];
				private _tRef = _st getOrDefault ["t0", 0];
				if (time - _tRef >= 4) then { _st set ["lateShots", (_st getOrDefault ["lateShots", 0]) + 1]; };
				private _sc = [_a, _e, _cw, ["pelvis", "spine2", "spine3"], "HitPoints"] call BCB_ffcScreen;
				if (_sc == 3) then { _st set ["screenShots", (_st getOrDefault ["screenShots", 0]) + 1]; };
				if (_sc >= 2) then { _st set ["screen2Shots", (_st getOrDefault ["screen2Shots", 0]) + 1]; };
				if !("firstShotT" in _st) then { _st set ["firstShotT", time]; };
				_proj setVariable ["BCB_ffcShot", [_a, _sc]];
			}];
			_enemy addEventHandler ["HitPart", {
				(_this select 0) params ["", "_from", "_proj"];
				(_proj getVariable ["BCB_ffcShot", [objNull, 0]]) params ["_a", "_sc"];
				if (isNull _a || { _a != _from }) exitWith {};
				_proj setVariable ["BCB_ffcShot", nil];
				private _st = (_a getVariable "BCB_ffcCtx") select 2;
				private _k = ["otherHits", "screenHits"] select (_sc == 3);
				_st set [_k, (_st getOrDefault [_k, 0]) + 1];
				if (_sc >= 2) then { _st set ["screen2Hits", (_st getOrDefault ["screen2Hits", 0]) + 1]; };
			}];
			(group _actor) setCombatMode "YELLOW";
			_actor setUnitCombatMode "YELLOW";
			[_actor, _enemy] call BCB_closePass;
		} forEach _lanes;
	};

	private _t0 = time;
	{ (_x select 7) set ["t0", _t0]; } forEach _lanes;
	while { time - _t0 < _window } do {
		private _t = time - _t0;
		{
			_x params ["_id", "_role", "_base", "_actor", "", "_enemy", "_coverWalls", "_stats"];
			[_actor] call BCB_sampleTrialTargets;

			// Scripted mid-scenario stimuli.
			if (_name == "hold_geometry") then {
				if (_role == "unseen_mover" && { !(_stats get "movedUnseen") } && { _t >= 5 } && { time - ((_actor targetKnowledge _enemy) select 2) > 1.5 || { _t >= 7 } }) then {
					_stats set ["movedUnseen", true];
					private _sideW = createVehicle ["Land_Stone_8m_F", _base vectorAdd [32, 90, 0], [], 0, "CAN_COLLIDE"];
					_sideW setDir 30;
					_sideW setPosATL (_base vectorAdd [32, 90, 0]);
					_cleanup pushBack _sideW;
					_enemy setPosATL (_base vectorAdd [36, 94, 0]);
				};
				if (_role == "rise_short_window") then {
					private _sh = _stats get "shutter";
					if (_t >= 14 && { _t < 22 } && { isNull _sh }) then {
						_sh = createVehicle ["Land_Stone_8m_F", _base vectorAdd [0, 35, 0], [], 0, "CAN_COLLIDE"];
						_sh setDir 0;
						_sh setPosATL (_base vectorAdd [0, 35, 0]);
						_stats set ["shutter", _sh];
						_cleanup pushBack _sh;
					};
					if (_t >= 22 && { !isNull _sh }) then {
						deleteVehicle _sh;
						_stats set ["shutter", objNull];
					};
					if (!(_stats get "renewed") && { _t >= 18 }) then {
						_stats set ["renewed", true];
						[_actor, 1, 50, time + 15, time + 25, time + 40, _enemy] call bcombat_fnc_fsm_trigger;
					};
				};
				if (_role == "attack_and_order" && { !(_stats get "ordered") } && { _t >= 30 }) then {
					_stats set ["ordered", true];
					private _goal = _base vectorAdd [0, -25, 0];
					_stats set ["orderGap", _actor distance2D _goal];
					_actor doMove _goal;
				};
			} else {
				if (!(_stats get "burst2") && { _t >= 1.2 }) then {
					_stats set ["burst2", true];
					[_actor, _enemy] call BCB_closePass;
				};
				if (!(_stats get "renewed") && { _t >= 16 }) then {
					_stats set ["renewed", true];
					[_actor, 1, 45, time + 15, time + 25, time + 40, _enemy] call bcombat_fnc_fsm_trigger;
				};
				if (!(_stats get "ordered") && { _t >= 30 }) then {
					_stats set ["ordered", true];
					private _goal = _base vectorAdd [0, -28, 0];
					_stats set ["orderGap", _actor distance2D _goal];
					_actor doMove _goal;
				};
			};

			if ((_stats get "arrived") == 0 && { ([_actor] call bcombat_fnc_cover_hold) isNotEqualTo [] } && { (([_actor] call bcombat_fnc_cover_hold) param [3, -1]) >= 0 }) then {
				_stats set ["arrived", 1];
			};

			private _body = [_actor, _enemy, _coverWalls, ["pelvis", "spine2", "spine3"], "HitPoints"] call BCB_ffcScreen;
			private _both = ([_actor, _enemy, _coverWalls, ["leftshoulder", "rightshoulder"], "Memory"] call BCB_ffcScreen) == 2;
			private _joint = [_actor, _enemy] call BCB_ffcJoint;
			private _stNow = stance _actor;
			private _pkNow = _actor getVariable ["bcombat_peek_stance", ""];
			private _holding = [_actor, "move"] call bcombat_fnc_owner_holds;
			private _inAtk = [_actor] call bcombat_fnc_in_engine_attack;
			private _kn = [_actor, _enemy] call bcombat_fnc_get_target_knowledge;
			private _actionable = (_kn select 0) && { (_kn select 1) >= 0 } && { (_kn select 1) < 30 };
			private _eyeVis = ([_actor, "VIEW", _enemy] checkVisibility [eyePos _actor, eyePos _enemy]) > 0.5;
			private _blind = _actionable && { !_eyeVis };
			private _spd = vectorMagnitude (velocity _actor);

			if ((_stats get "lastStance") != "" && { (_stats get "lastStance") != _stNow }) then {
				_stats set ["stanceChanges", (_stats getOrDefault ["stanceChanges", 0]) + 1];
			};
			_stats set ["lastStance", _stNow];
			if ((_stats get "lastPeek") != _pkNow) then {
				if ((_stats get "lastPeek") != "" || { _pkNow != "" }) then {
					_stats set ["peekChanges", (_stats getOrDefault ["peekChanges", 0]) + 1];
				};
				if (_pkNow != "" && { !("firstRise" in _stats) }) then { _stats set ["firstRise", _t]; };
			};
			_stats set ["lastPeek", _pkNow];
			if (_joint && { !("prevJoint" in _stats) }) then {
				_stats set ["reacqCount", (_stats getOrDefault ["reacqCount", 0]) + 1];
				if !("firstReacq" in _stats) then { _stats set ["firstReacq", _t]; };
			};
			if (_joint) then { _stats set ["prevJoint", true]; } else { _stats deleteAt "prevJoint"; };

			// Measure pre-order window (t < 30) for combat participation, full window for order progress.
			if (!(_stats get "ordered")) then {
				{
					if (_x select 1) then {
						private _k = _x select 0;
						_stats set [_k, (_stats getOrDefault [_k, 0]) + 1];
					};
				} forEach [
					["samples", true],
					["joint", _body == 3 && _joint],
					["screen", _body == 3],
					["partial", _body in [1, 2]],
					["shoulders", _body == 3 && _both],
					["exposed", [_actor, _enemy] call BCB_isExposed],
					["stationaryOpen", _body < 3 && { _spd < 0.5 }],
					["blindActionable", _blind],
					["crouch", _stNow == "CROUCH"],
					["stand", _stNow == "STAND"],
					["prone", _stNow == "PRONE"],
					["hold", _holding],
					["attack", _inAtk]
				];
			};

			// Compact 0.5 s trace lines for hold_geometry interactive HTML viewer.
			if (_name == "hold_geometry" && { _t - (_stats get "lastTrace") >= 0.48 }) then {
				_stats set ["lastTrace", _t];
				private _ap = getPosATL _actor;
				private _ep = getPosATL _enemy;
				private _pp = (_kn param [3, [0, 0, 0]]);
				private _dec = _actor getVariable ["bcombat_hold_decision", []];
				private _win = if (count _dec >= 2) then { _dec select 1 } else { "-" };
				diag_log format [
					"[BCOMBAT_FFC_TRACE] t=%1 lane=%2 role=%3 ux=%4 uy=%5 st=%6 pk=%7 sup=%8 sc=%9 jt=%10 bl=%11 sh=%12 ex=%13 ey=%14 px=%15 py=%16 hd=%17 ak=%18 wn=%19",
					_t toFixed 2, _id, _role,
					((_ap select 0) - (_base select 0)) toFixed 2, ((_ap select 1) - (_base select 1)) toFixed 2,
					_stNow, [_pkNow, "-"] select (_pkNow == ""),
					round (_actor getVariable ["bcombat_suppression_level", 0]),
					_body, [0, 1] select (_body == 3 && _joint), [0, 1] select _blind,
					_stats getOrDefault ["shots", 0],
					((_ep select 0) - (_base select 0)) toFixed 1, ((_ep select 1) - (_base select 1)) toFixed 1,
					((_pp select 0) - (_base select 0)) toFixed 1, ((_pp select 1) - (_base select 1)) toFixed 1,
					[0, 1] select _holding, [0, 1] select _inAtk, _win
				];
			};
		} forEach _lanes;
		sleep 0.1;
	};

	// Optional probe cost check on builds that expose cover_hold_situation.
	private _probeMs = "na";
	if (!isNil "bcombat_fnc_cover_hold_situation" && { _lanes isNotEqualTo [] }) then {
		(_lanes select 0) params ["", "", "", "_pa", "", "_pe"];
		private _elapsedMs = 0;
		isNil {
			private _ps = diag_tickTime;
			for "_k" from 1 to 10 do {
				private _s = [_pa, _pe] call bcombat_fnc_cover_hold_situation;
				[_pa, _s] call bcombat_fnc_cover_hold_choice;
			};
			_elapsedMs = ((diag_tickTime - _ps) * 1000) / 10;
		};
		_probeMs = _elapsedMs toFixed 3;
	};

	{
		_x params ["_id", "_role", "_base", "_actor", "", "", "", "_stats"];
		private _n = (_stats getOrDefault ["samples", 0]) max 1;
		private _firstShot = if ("firstShotT" in _stats) then { ((_stats get "firstShotT") - _t0) toFixed 2 } else { "na" };
		private _firstRise = if ("firstRise" in _stats) then { (_stats get "firstRise") toFixed 2 } else { "na" };
		private _firstReacq = if ("firstReacq" in _stats) then { (_stats get "firstReacq") toFixed 2 } else { "na" };
		private _goalOff = [0, -25, 0];
		if (_name == "approach_and_recover") then { _goalOff = [0, -28, 0]; };
		private _gap = _stats get "orderGap";
		private _prog = if (_gap >= 0) then { (_gap - (_actor distance2D (_base vectorAdd _goalOff))) toFixed 2 } else { "na" };
		private _adj = [0, 1] select (((toLower (animationState _actor)) find "adj") >= 0);
		private _pairs = [
			["role", _role],
			["samples", _stats getOrDefault ["samples", 0]],
			["arrived", _stats get "arrived"],
			["joint", (_stats getOrDefault ["joint", 0]) / _n],
			["screen", (_stats getOrDefault ["screen", 0]) / _n],
			["partial", (_stats getOrDefault ["partial", 0]) / _n],
			["shoulders", (_stats getOrDefault ["shoulders", 0]) / _n],
			["exposed", (_stats getOrDefault ["exposed", 0]) / _n],
			["stationaryOpen", (_stats getOrDefault ["stationaryOpen", 0]) / _n],
			["blindActionable", (_stats getOrDefault ["blindActionable", 0]) / _n],
			["crouchFrac", (_stats getOrDefault ["crouch", 0]) / _n],
			["standFrac", (_stats getOrDefault ["stand", 0]) / _n],
			["proneFrac", (_stats getOrDefault ["prone", 0]) / _n],
			["holdFrac", (_stats getOrDefault ["hold", 0]) / _n],
			["attackFrac", (_stats getOrDefault ["attack", 0]) / _n],
			["stanceChanges", _stats getOrDefault ["stanceChanges", 0]],
			["peekChanges", _stats getOrDefault ["peekChanges", 0]],
			["shots", _stats getOrDefault ["shots", 0]],
			["lateShots", _stats getOrDefault ["lateShots", 0]],
			["screenShots", _stats getOrDefault ["screenShots", 0]],
			["screenHits", _stats getOrDefault ["screenHits", 0]],
			["screen2Shots", _stats getOrDefault ["screen2Shots", 0]],
			["screen2Hits", _stats getOrDefault ["screen2Hits", 0]],
			["otherHits", _stats getOrDefault ["otherHits", 0]],
			["firstShot", _firstShot],
			["firstRise", _firstRise],
			["firstReacq", _firstReacq],
			["reacqCount", _stats getOrDefault ["reacqCount", 0]],
			["orderProgress", _prog],
			["adjustedEnd", _adj],
			["probeMs", _probeMs]
		];
		[_name, _id, _pairs] call BCB_emit;
	} forEach _lanes;

	[_cleanup] call BCT_cleanup;
	[_name] call BCB_endIsolationCheck;
} forEach _scenarios;

BCB_ffcScreen = nil;
BCB_ffcJoint = nil;
bcombat_degradation_distance = _savedDetail;
bcombat_danger_max_distance = _savedDanger;
bcombat_allowed_sides = _savedSides;
bcombat_allow_smoke_grenades = _savedSmoke;
bcombat_debug_enable = _savedDebug;
bcombat_player_positions_until = -1;
