// Shared helpers for the native ATTACK authority probes. Observer only: nothing here issues an order
// to an observed soldier. Scenes issue their own interventions and record them as "act" rows.
// Rows are buffered and flushed every few seconds so RPT traffic stays out of the sampled frames.
AA_rows = [];
AA_loaded = _mode != "native";
AA_case = _case;
AA_cycle = _cycles;
AA_t0 = time;
AA_log = { AA_rows pushBack _this };
AA_flush = {
	private _rows = AA_rows;
	AA_rows = [];
	{ diag_log text format ["[BCR] %1", _x] } forEach _rows;
};
AA_flushLoop = [] spawn { while { true } do { sleep 4; call AA_flush; }; };

// Nine sites 3 km apart, kept inside the VR terrain and clear of the stock HC slot at [1000,1000].
AA_site = {
	params ["_i"];
	[1500 + 3000 * (_i mod 3), 1200 + 2800 * floor (_i / 3), 0]
};

AA_westClasses = ["B_Soldier_TL_F", "B_Soldier_AR_F", "B_Soldier_F", "B_Soldier_F", "B_Soldier_F", "B_Soldier_F"];
AA_eastClasses = ["O_Soldier_TL_F", "O_Soldier_AR_F", "O_Soldier_F", "O_Soldier_F"];
AA_wedge = [[0,0,0], [-6,-5,0], [6,-5,0], [-12,-10,0], [12,-10,0], [0,-12,0]];
AA_line = [[0,0,0], [-6,0,0], [6,0,0], [-12,0,0], [12,0,0], [18,0,0]];

// Creates a group on foot. _damage false makes every member invulnerable.
AA_squad = {
	params ["_side", "_base", "_classes", ["_offsets", AA_wedge], ["_damage", false], ["_dir", 0]];
	private _g = createGroup [_side, true];
	private _units = [];
	{
		private _p = _base vectorAdd (_offsets select _forEachIndex);
		private _u = _g createUnit [_x, _p, [], 0, "NONE"];
		_u setPosATL _p;
		_u setDir _dir;
		_u allowDamage _damage;
		_u allowFleeing 0;
		_u setSkill 0.5;
		_units pushBack _u;
	} forEach _classes;
	_g selectLeader (_units select 0);
	_units
};

// Per-unit shot and impact counters. HitPart fires on projectile impact even with damage disabled.
AA_watch = {
	params ["_u", "_site", "_side", "_idx"];
	_u setVariable ["AA_id", [_site, _side, _idx]];
	_u setVariable ["AA_shots", 0];
	_u setVariable ["AA_hitsIn", 0];
	_u addEventHandler ["FiredMan", {
		params ["_u"];
		_u setVariable ["AA_shots", (_u getVariable ["AA_shots", 0]) + 1];
	}];
	_u addEventHandler ["HitPart", {
		(_this select 0) params ["_target", "_shooter", "_projectile", "", "", "", "", "", "", "", "_direct"];
		if (!_direct || { isNull _shooter }) exitWith {};
		// One count per projectile and target, however many parts it struck.
		if ((_target getVariable ["AA_lastProj", objNull]) isEqualTo _projectile && { !isNull _projectile }) exitWith {};
		_target setVariable ["AA_lastProj", _projectile];
		_target setVariable ["AA_hitsIn", (_target getVariable ["AA_hitsIn", 0]) + 1];
		private _sid = _shooter getVariable ["AA_id", []];
		if (_sid isNotEqualTo []) then {
			_shooter setVariable ["AA_hitsOut", (_shooter getVariable ["AA_hitsOut", 0]) + 1];
			["hit", time - AA_t0, _sid, _target getVariable ["AA_id", []]] call AA_log;
		};
	}];
};

AA_idx = {
	params ["_obj", "_list"];
	if (isNull _obj) exitWith { -1 };
	private _i = _list find _obj;
	if (_i < 0) exitWith { -2 };
	_i
};

// Runs _code with [_arg] once, on the first frame after this one (unscheduled, no CBA needed).
AA_nextFrame = {
	params ["_arg", "_code"];
	private _id = addMissionEventHandler ["EachFrame", {
		_thisArgs params ["_frame", "_arg", "_code"];
		if (diag_frameNo <= _frame) exitWith {};
		removeMissionEventHandler ["EachFrame", _thisEventHandler];
		[_arg] call _code;
	}, [diag_frameNo, _arg, _code]];
	_id
};

// One-frame unit combat mode BLUE, then the unit's previous mode. A diagnostic intervention: it ends an engine ATTACK
// in the same frame and surfaces a command that the ATTACK buried. Returns false when the unit is already BLUE.
AA_pulse = {
	params ["_u"];
	private _m = unitCombatMode _u;
	if (_m == "BLUE") exitWith { false };
	_u setUnitCombatMode "BLUE";
	[[_u, _m], { (_this select 0) params ["_u", "_m"]; _u setUnitCombatMode _m; }] call AA_nextFrame;
	true
};

AA_r1 = { round (_this * 10) / 10 };
AA_r2 = { round (_this * 100) / 100 };

// One compact observation of a soldier. Enemy references are indices into _enemies (-1 none, -2 other).
AA_state = {
	params ["_u", "_enemies", "_friends"];
	private _e = expectedDestination _u;
	private _ep = _e param [0, [0,0,0]];
	private _p = getPosATL _u;
	private _kn = 0;
	{ _kn = _kn max (_u knowsAbout _x) } forEach _enemies;
	[
		currentCommand _u,
		[getAttackTarget _u, _enemies] call AA_idx,
		[assignedTarget _u, _enemies] call AA_idx,
		[(_ep select 0) call AA_r1, (_ep select 1) call AA_r1],
		_e param [1, ""],
		[(_p select 0) call AA_r1, (_p select 1) call AA_r1],
		(vectorMagnitude velocity _u) call AA_r1,
		stance _u,
		behaviour _u,
		unitCombatMode _u,
		_u getVariable ["AA_shots", 0],
		_u getVariable ["AA_hitsOut", 0],
		_u getVariable ["AA_hitsIn", 0],
		(getSuppression _u) call AA_r2,
		_kn call AA_r2,
		[formationLeader _u, _friends] call AA_idx,
		alive _u,
		getUnitState _u,
		if (AA_loaded) then { round (_u getVariable ["bcombat_suppression_level", 0]) } else { -1 },
		if (AA_loaded) then { [_u, "move"] call bcombat_fnc_owner_holds } else { false }
	]
};

// Every-frame sampler at a fixed period. Each entry of AA_tracks is [site, west units, east units].
AA_tracks = [];
AA_period = 0.5;
AA_nextSample = 0;
AA_startSampler = {
	AA_sampler = addMissionEventHandler ["EachFrame", {
		if (time < AA_nextSample) exitWith {};
		AA_nextSample = time + AA_period;
		private _t = (time - AA_t0) call AA_r2;
		{
			_x params ["_site", "_west", "_east"];
			{
				if (!isNull _x) then {
					["s", _t, _site, _forEachIndex, [_x, _east, _west] call AA_state] call AA_log;
				};
			} forEach _west;
		} forEach AA_tracks;
	}];
};
AA_stopSampler = { removeMissionEventHandler ["EachFrame", AA_sampler]; };

// Mirrors bCombat's decision log and travel method into the probe rows on loaded arms (observation only).
AA_wrapOwner = {
	if (!AA_loaded) exitWith {};
	bcombat_owner_log_size = 400;
	AA_origOwnerLog = bcombat_fnc_owner_log;
	bcombat_fnc_owner_log = {
		private _id = (_this select 0) getVariable ["AA_id", []];
		if (_id isNotEqualTo []) then {
			["o", (time - AA_t0) call AA_r2, _id, _this select [1, 5], currentCommand (_this select 0)] call AA_log;
		};
		_this call AA_origOwnerLog;
	};
};

// Mirrors the bCombat calls that can hand the engine a target, with the soldier's command before and after
// (observation only; each original runs unchanged). Knowledge rows only when a reveal raised knowledge.
AA_noTarget = false;
AA_wrapCmds = {
	if (!AA_loaded) exitWith {};
	AA_origReveal = bcombat_fnc_reveal;
	bcombat_fnc_reveal = {
		if (canSuspend) exitWith { [bcombat_fnc_reveal, _this] call CBA_fnc_directCall };
		params ["_u", "_e"];
		private _k = _u knowsAbout _e;
		private _c = currentCommand _u;
		_this call AA_origReveal;
		if ((_u knowsAbout _e) > _k && { (_u getVariable ["AA_id", []]) isNotEqualTo [] }) then {
			["rv", (time - AA_t0) call AA_r2, _u getVariable "AA_id", _e getVariable ["AA_id", []], _k call AA_r2, (_u knowsAbout _e) call AA_r2, _c, currentCommand _u] call AA_log;
		};
	};
	AA_origEngage = bcombat_fnc_task_fire_engage;
	bcombat_fnc_task_fire_engage = {
		if (canSuspend) exitWith { [bcombat_fnc_task_fire_engage, _this] call CBA_fnc_directCall };
		private _u = _this select 0;
		private _c = currentCommand _u;
		// AA_noTarget: the engage step alone sees a zero targeting distance, so it issues no doTarget.
		private _save = bcombat_targeting_max_distance;
		if (AA_noTarget) then { bcombat_targeting_max_distance = [0, 0]; };
		private _r = _this call AA_origEngage;
		bcombat_targeting_max_distance = _save;
		private _id = _u getVariable ["AA_id", []];
		if (_id isNotEqualTo [] && { _c != currentCommand _u || { time - (_u getVariable ["AA_feT", -9]) > 3 } }) then {
			_u setVariable ["AA_feT", time];
			["fe", (time - AA_t0) call AA_r2, _id, _c, currentCommand _u, ((_this select 1) get "enemy") getVariable ["AA_id", []]] call AA_log;
		};
		if (isNil "_r") then { nil } else { _r }
	};
	AA_origSuppress = bcombat_fnc_suppress;
	bcombat_fnc_suppress = {
		private _u = _this select 0;
		private _c = currentCommand _u;
		private _r = _this call AA_origSuppress;
		private _id = _u getVariable ["AA_id", []];
		if (_id isNotEqualTo [] && { !isNil "_r" } && { _r isEqualTo true }) then {
			["su", (time - AA_t0) call AA_r2, _id, _c, currentCommand _u] call AA_log;
		};
		if (isNil "_r") then { nil } else { _r }
	};
	AA_origHandback = bcombat_fnc_initiative_can_handback;
	bcombat_fnc_initiative_can_handback = {
		private _r = _this call AA_origHandback;
		private _id = (_this select 0) getVariable ["AA_id", []];
		if (_r && { _id isNotEqualTo [] }) then { ["hb", (time - AA_t0) call AA_r2, _id, currentCommand (_this select 0)] call AA_log; };
		_r
	};
};

// Full bCombat detail without a player body, as the benchmarks do.
AA_fullDetail = {
	if (!AA_loaded) exitWith {};
	bcombat_degradation_distance = -1;
	bcombat_danger_max_distance = -1;
	bcombat_player_positions_until = -1;
};

AA_waitInit = {
	params ["_units"];
	if (!AA_loaded) exitWith { sleep 1; true };
	private _ok = true;
	{ if !([_x, 10] call BCT_waitUnitInit) then { _ok = false; }; } forEach _units;
	sleep 1;
	_ok
};

AA_finish = {
	params ["_objects"];
	call AA_stopSampler;
	{
		_x params ["_site", "_west", "_east"];
		{ ["end", _site, "w", _forEachIndex, alive _x, _x getVariable ["AA_shots", 0], _x getVariable ["AA_hitsOut", 0], _x getVariable ["AA_hitsIn", 0]] call AA_log; } forEach _west;
		{ ["end", _site, "e", _forEachIndex, alive _x, _x getVariable ["AA_shots", 0], _x getVariable ["AA_hitsOut", 0], _x getVariable ["AA_hitsIn", 0]] call AA_log; } forEach _east;
	} forEach AA_tracks;
	terminate AA_flushLoop;
	call AA_flush;
	[_objects] call BCT_cleanup;
};
