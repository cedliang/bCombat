// A/B benchmark: fire from settled squadmates while one of them crosses open ground under fire.
// Each squad is one west squad of six in COMBAT with no waypoint. Four soldiers ("settled") stand in a line
// formation behind low concrete barriers, facing three east riflemen behind barriers 170 m north (90 m in
// close). The east riflemen are PATH-locked so they keep their places; bCombat still runs on them.
// Two soldiers ("movers") wait behind a tall wall at the east end of the line, held by a speed cap. After 20 s
// of exchanged fire mover 1 is sent to cover by the bench, and 25 s later mover 2: the same bCombat cover task
// (trigger "incoming fire") on both builds, so the run is identical and only what the others do differs. As each
// run starts the east riflemen are shown the runner and told to target him (reveal 4, doTarget), as an enemy who
// sees a man break cover would. Nobody takes damage except the movers, whose damage the bench counts and then
// discards.
//   flank     the run goes 40 m east along the line, away from every settled soldier's line to the enemy
//   forward   the run goes about 35 m forward and left, across the front of the eastern settled soldiers
//   close     as flank with the enemy at 90 m, where a suppressive burst fires about twice as fast as at 170 m
//   screened  as flank, but from 6 s before each run until its end reeds stand 20 m in front of each east rifleman, on
//             the lines between him and the settled soldiers. They hide the two sides from each other and stop no
//             round. The runner, off to the side, stays in plain view of the enemy. So the men who could cover him
//             know where the enemy is and cannot see him.
//   screened_close  the same with the enemy at 90 m
// Suppressive bursts have their shipped length (rifle 1.5 s, machine gun 4 s) on both builds.
// One row per crossing (trial = 2 x squad + crossing, so a scenario's eight rows come from four squads), measured
// from the order to arrival or 14 s. A pre window of the same length before the order gives the settled fire with
// nobody running. Metrics:
//   contact            the east riflemen fired in the pre window or the window
//   arrived, took      the mover reached within 2.5 m of the spot, and the seconds it took ("na" if not)
//   exposed            share of the window in which at least one enemy had a FIRE-LOD line to the mover's chest
//   eShots, eNear      enemy rounds fired, and those that passed the mover close enough for Arma's Suppressed event
//   hits, parts        enemy rounds that struck the mover (HandleDamage per frame and shooter, HitPart per round)
//   sShots, sPre       rounds fired by the four settled soldiers in the window and in the pre window
//   sNear, sNearPre    their rounds that passed an east rifleman close enough for his Suppressed event
//   sFiring            settled soldiers with at least two rounds in the window
//   sBurst             settled soldiers holding a bCombat suppressive burst at some moment of the window
//   sCover             settled soldiers whose fire task was covering a run at some moment (0 without covering fire)
//   sPoint             settled soldiers who fired at a remembered place at some moment (0 without that burst)
//   cShots, cNear      sShots and sNear counting only rounds fired during a covering burst (0 without covering fire)
//   eSup, eLevel       mean Arma suppression (getSuppression) and bCombat suppression level of the east riflemen
//   sLevel             mean bCombat suppression level of the settled soldiers
//   ffNear, ffMin      west rounds that passed a west soldier close enough for his Suppressed event, and the
//                      closest such pass in metres ("na" if none). ffHits: west rounds that struck a west soldier.
//   ffLine, ffRunner   west rounds whose initial line passed within 1.5 m of another man of the squad, and of the
//                      runner; ffLineMin the closest such line within 3 m ("na" if none). Measured from the round's
//                      velocity at the muzzle, so walls in between are ignored: an upper bound on endangered men.
//   ffCover            ffLine counting only rounds fired during a covering burst; each such round is also logged
//   hidden, plain      share of the settled soldiers' lines to the east riflemen that are closed to the eye, and of the
//                      east riflemen's lines to the runner that are open, over the window
//   drift              mean distance in metres the settled soldiers stood from their start at the window's end
call compile preprocessFileLineNumbers "bench\helpers.sqf";

// True while _u lays a covering burst: his fire task carries a live covering record and the burst runs. Always
// false on a build without covering fire.
BCB_cfCovering = {
	params ["_u"];
	private _c = (_u getVariable ["bcombat_fire_state", createHashMap]) getOrDefault ["covering", []];
	count _c >= 2 && { (_c select 1) > 0 } && { !isNil { _u getVariable "bcombat_suppress_burst" } }
};

private _scenarios = [
	["flank", 80, 8, [40, 0]],
	["forward", 80, 8, [-16, 33]],
	["close", 80, 8, [40, 0], 90],
	["screened", 80, 8, [40, 0], 170, true],
	["screened_close", 80, 8, [40, 0], 90, true]
];

private _savedSmoke = bcombat_allow_smoke_grenades;
private _savedDetail = bcombat_degradation_distance;
private _savedDanger = bcombat_danger_max_distance;
private _savedWaypointless = bcombat_allow_waypointless_pursuit;
bcombat_allow_smoke_grenades = false;
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
// The squad holds its line: no waypointless pursuit or gunfire investigation walks it off.
bcombat_allow_waypointless_pursuit = false;
// The shipped burst lengths, [rifle, machine gun]. The test mission's settings file forces riflemen to 0.2 s.
private _savedBurst = bcombat_suppressive_fire_duration;
bcombat_suppressive_fire_duration = [1.5, 4];

{
	_x params ["_name", "_window", "_trials", "_run", ["_range", 170], ["_screened", false]];
	if !([_name] call BCB_runScenario) then { continue };
	call BCB_beginIsolationCheck;
	BCB_cfShots = [];
	BCB_cfPasses = [];
	BCB_cfHits = [];
	BCB_cfParts = [];
	BCB_cfDanger = [];
	private _all = [];
	private _cases = [];
	for "_t" from 0 to (_trials / 2 - 1) do {
		private _base = [1500 + 3000 * (_t mod 2), 1500 + 3000 * floor (_t / 2), 0];
		private _g = createGroup [west, true];
		private _settled = [];
		{
			private _u = _g createUnit [_x, _base vectorAdd [-9 + 6 * _forEachIndex, 0, 0], [], 0, "CAN_COLLIDE"];
			_settled pushBack _u;
		} forEach ["B_Soldier_TL_F", "B_soldier_AR_F", "B_Soldier_F", "B_Soldier_F"];
		private _movers = [];
		{
			private _u = _g createUnit ["B_Soldier_F", _base vectorAdd [_x, -0.6, 0], [], 0, "CAN_COLLIDE"];
			_u forceSpeed 0;
			_movers pushBack _u;
		} forEach [17, 19.5];
		_g selectLeader (_settled select 0);
		_g setFormation "LINE";
		_g setFormDir 0;
		_g setBehaviour "COMBAT";
		_g setCombatMode "YELLOW";
		{ _x setDir 0 } forEach (_settled + _movers);
		// Stand each settled follower on his line slot, so that formation keeps rather than pulls him.
		private _slotWait = time + 1;
		waitUntil { sleep 0.1; time >= _slotWait };
		{
			private _slot = formationPosition _x;
			if (_x != leader _g && { count _slot >= 2 } && { (_slot distance2D _base) < 30 }) then {
				_x setPosATL [_slot select 0, _slot select 1, 0];
			};
		} forEach _settled;
		private _objs = [];
		{
			private _o = createVehicle ["Land_CncBarrier_F", (getPosATL _x) vectorAdd [0, 1.3, 0], [], 0, "CAN_COLLIDE"];
			_o setDir 0;
			_objs pushBack _o;
		} forEach _settled;
		private _startWall = createVehicle ["Land_CncWall4_F", _base vectorAdd [18.25, 1.0, 0], [], 0, "CAN_COLLIDE"];
		_objs pushBack _startWall;
		private _goals = [];
		{
			private _goal = _base vectorAdd [18.25 + (_run select 0) + ([-1.2, 1.2] select _forEachIndex), _run select 1, 0];
			_goals pushBack _goal;
		} forEach _movers;
		private _goalWall = createVehicle ["Land_CncWall4_F", (_base vectorAdd [18.25 + (_run select 0), _run select 1, 0]) vectorAdd [0, 1.6, 0], [], 0, "CAN_COLLIDE"];
		_objs pushBack _goalWall;

		private _foes = createGroup [east, true];
		private _enemies = [];
		{
			private _spot = _base vectorAdd [_x, _range, 0];
			private _e = _foes createUnit [["O_Soldier_F", "O_Soldier_AR_F", "O_Soldier_F"] select _forEachIndex, _spot, [], 0, "CAN_COLLIDE"];
			_e setDir 180;
			_e disableAI "PATH";
			_enemies pushBack _e;
			private _o = createVehicle ["Land_CncBarrier_F", _spot vectorAdd [0, -1.3, 0], [], 0, "CAN_COLLIDE"];
			_o setDir 0;
			_objs pushBack _o;
		} forEach [-10, 0, 10];
		_foes setBehaviour "COMBAT";
		_foes setCombatMode "YELLOW";

		{
			_x allowFleeing 0;
			_x setVariable ["BCB_role", "s"];
			_x allowDamage false;
		} forEach _settled;
		{
			_x allowFleeing 0;
			_x setVariable ["BCB_role", "m"];
			// Count the rounds that strike the runner without letting them change the fight.
			_x addEventHandler ["HandleDamage", {
				params ["_unit", "", "", "_source", "", "", "_instigator"];
				private _who = [_source, _instigator] select (!isNull _instigator);
				private _key = format ["%1/%2", diag_frameNo, netId _who];
				if (_key != (_unit getVariable ["BCB_lastHit", ""])) then {
					_unit setVariable ["BCB_lastHit", _key];
					BCB_cfHits pushBack [time, netId _unit, _who getVariable ["BCB_role", "?"]];
				};
				0
			}];
		} forEach _movers;
		{
			_x allowFleeing 0;
			_x setVariable ["BCB_role", "e"];
			_x allowDamage false;
		} forEach _enemies;
		{
			[_x, _t] call BCB_watchTrialUnit;
			_x addEventHandler ["FiredMan", {
				params ["_who", "", "", "", "", "", "_projectile"];
				private _cov = [_who] call BCB_cfCovering;
				BCB_cfShots pushBack [time, netId _who, _cov];
				// How close the round's initial line passes the chest of each other west soldier of the squad, up to
				// 400 m: a build-independent measure of rounds that endanger a friendly.
				if (side group _who == west && { !isNull _projectile }) then {
					private _from = getPosASL _projectile;
					private _dir = vectorNormalized velocity _projectile;
					private _min = 1e9;
					private _near = objNull;
					private _at = 0;
					{
						if (_x != _who && { alive _x }) then {
							private _rel = ((getPosASL _x) vectorAdd [0, 0, [1.0, 0.35] select (stance _x == "PRONE")]) vectorDiff _from;
							private _along = _rel vectorDotProduct _dir;
							if (_along > 0 && { _along < 400 }) then {
								private _off = vectorMagnitude (_rel vectorDiff (_dir vectorMultiply _along));
								if (_off < _min) then { _min = _off; _near = _x; _at = _along; };
							};
						};
					} forEach units group _who;
					if (_min < 3) then {
						BCB_cfDanger pushBack [time, netId _who, netId _near, _min, _cov];
						if (_cov) then {
							diag_log text format ["[BCOMBAT_BENCH] covering round near a friendly shooter=%1 near=%2 miss=%3 along=%4 shooterPos=%5 nearPos=%6 nearSpeed=%7",
								_who, _near, _min toFixed 2, _at toFixed 1, (getPosATL _who) apply { round _x }, (getPosATL _near) apply { _x toFixed 1 }, (vectorMagnitude velocity _near) toFixed 1];
						};
					};
				};
			}];
			_x addEventHandler ["Suppressed", {
				params ["_unit", "_distance", "_shooter", "_instigator"];
				private _who = [_shooter, _instigator] select (!isNull _instigator);
				BCB_cfPasses pushBack [time, netId _unit, netId _who, _distance, [_who] call BCB_cfCovering];
			}];
			_x addEventHandler ["HitPart", {
				{
					_x params ["_target", "_shooter"];
					BCB_cfParts pushBack [time, netId _target, netId _shooter];
				} forEach _this;
			}];
			_all pushBack _x;
		} forEach (_settled + _movers + _enemies);
		_all append _objs;
		_cases pushBack createHashMapFromArray [["g", _g], ["settled", _settled], ["movers", _movers], ["enemies", _enemies],
			["goals", _goals], ["starts", _settled apply { getPosATL _x }], ["trial", _t], ["base", _base]];
	};

	private _ready = true;
	{ { if !([_x, 8] call BCT_waitUnitInit) then { _ready = false } } forEach ((_x get "settled") + (_x get "movers") + (_x get "enemies")) } forEach _cases;
	[_ready, _name + ": fixture units should initialize"] call BCT_assertTrue;

	// Both sides know each other from the start, so every squad is in the same fight when the first run starts.
	{
		private _g = _x get "g";
		private _foes = group ((_x get "enemies") select 0);
		{ _g reveal [_x, 4] } forEach (_x get "enemies");
		{ _foes reveal [_x, 4] } forEach (_x get "settled");
	} forEach _cases;
	private _t0 = time;

	private _crossings = [];
	{
		private _k = _forEachIndex;
		private _at = _t0 + _x;
		if (_screened) then {
			waitUntil { sleep 0.5; { ((_x get "settled") + (_x get "movers")) call BCB_sampleTrialTargets } forEach _cases; time >= _at - 6 };
			{
				private _case = _x;
				private _reeds = [];
				{
					// The settled soldiers' lines to him are 2.1 m apart here, the runner's 2 m further out and more.
					private _at = (_case get "base") vectorAdd [0.88 * ((getPosATL _x select 0) - (_case get "base" select 0)), 0.88 * _range, 0];
					{ _reeds pushBack createSimpleObject ["a3\plants_f\Bush\b_arundoD2s_F.p3d", AGLToASL (_at vectorAdd [_x, 0, 0])]; } forEach [-0.8, 0.2];
				} forEach (_case get "enemies");
				_case set ["reeds", _reeds];
				_all append _reeds;
			} forEach _cases;
		};
		waitUntil { sleep 0.5; { ((_x get "settled") + (_x get "movers")) call BCB_sampleTrialTargets } forEach _cases; time >= _at };
		private _batch = [];
		isNil {
			{
				private _case = _x;
				private _m = (_case get "movers") select _k;
				private _goal = (_case get "goals") select _k;
				private _enemies = _case get "enemies";
				private _centre = getPosASL (_enemies select 1);
				_m forceSpeed -1;
				private _meta = createHashMapFromArray [["threatASL", _centre vectorAdd [0, 0, 1.4]]];
				private _ok = [_m, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_goal, objNull, 2, _meta], _enemies select 1, "incoming fire"]] call bcombat_fnc_task_set;
				[_ok, format ["%1: cover task %2 accepted", _name, _k]] call BCT_assertTrue;
				{ _x reveal [_m, 4]; _x doTarget _m } forEach _enemies;
				private _rec = createHashMapFromArray [
					["case", _case], ["m", _m], ["goal", _goal], ["k", _k], ["t0", time], ["last", time], ["end", -1], ["exposed", 0],
					["samples", 0], ["eSup", 0], ["eLevel", 0], ["sLevel", 0], ["burst", []], ["cover", []], ["point", []],
					["looks", 0], ["hidden", 0], ["plain", 0]
				];
				_batch pushBack _rec;
				[{
					params ["_rec", "_handle"];
					private _m = _rec get "m";
					private _case = _rec get "case";
					private _now = time - (_rec get "t0");
					private _dt = time - (_rec get "last");
					_rec set ["last", time];
					if ((_rec get "end") >= 0) exitWith { [_handle] call CBA_fnc_removePerFrameHandler };
					if (_now >= 14 || { !alive _m }) exitWith {
						_rec set ["end", _now];
						private _drift = 0;
						{ _drift = _drift + ((getPosATL _x) distance2D ((_case get "starts") select _forEachIndex)) } forEach (_case get "settled");
						_rec set ["drift", _drift / 4];
					};
					if ((_rec getOrDefault ["took", -1]) < 0 && { _now > 0.5 } && { _m distance2D (_rec get "goal") <= 2.5 } && { !([_m] call bcombat_fnc_cover_moving) }) then {
						_rec set ["took", _now];
					};
					private _enemies = (_case get "enemies") select { alive _x };
					if ((_enemies findIf { [_m, _x] call BCB_isExposed }) >= 0) then { _rec set ["exposed", (_rec get "exposed") + _dt] };
					_rec set ["samples", (_rec get "samples") + 1];
					_rec set ["eSup", (_rec get "eSup") + ((_enemies apply { getSuppression _x }) call { private _s = 0; { _s = _s + _x } forEach _this; _s / ((count _this) max 1) })];
					_rec set ["eLevel", (_rec get "eLevel") + ((_enemies apply { _x getVariable ["bcombat_suppression_level", 0] }) call { private _s = 0; { _s = _s + _x } forEach _this; _s / ((count _this) max 1) })];
					private _settled = _case get "settled";
					if ((_rec get "samples") mod 5 == 1 && { _enemies isNotEqualTo [] }) then {
						_rec set ["looks", (_rec get "looks") + 1];
						private _closed = 0;
						{
							private _e = _x;
							_closed = _closed + ({ ([_x, "VIEW", _e] checkVisibility [eyePos _x, aimPos _e]) < 0.1 } count _settled);
						} forEach _enemies;
						_rec set ["hidden", (_rec get "hidden") + _closed / (count _enemies * count _settled)];
						_rec set ["plain", (_rec get "plain") + ({ ([_x, "VIEW", _m] checkVisibility [eyePos _x, aimPos _m]) > 0.3 } count _enemies) / count _enemies];
					};
					_rec set ["sLevel", (_rec get "sLevel") + ((_settled apply { _x getVariable ["bcombat_suppression_level", 0] }) call { private _s = 0; { _s = _s + _x } forEach _this; _s / ((count _this) max 1) })];
					{ if (!isNil { _x getVariable "bcombat_suppress_burst" }) then { (_rec get "burst") pushBackUnique netId _x } } forEach _settled;
					// Read on both builds; only a build with covering fire records a run in the fire task.
					{ if ("covering" in (_x getVariable ["bcombat_fire_state", createHashMap])) then { (_rec get "cover") pushBackUnique netId _x } } forEach _settled;
					{ if (!isNil { _x getVariable "bcombat_covering_point" }) then { (_rec get "point") pushBackUnique netId _x } } forEach _settled;
				}, 0.1, _rec] call CBA_fnc_addPerFrameHandler;
			} forEach _cases;
		};
		_crossings append _batch;
		waitUntil { sleep 0.25; (_batch findIf { (_x get "end") < 0 }) < 0 };
		{ (_x get "m") forceSpeed 0 } forEach _batch;
		{ { deleteVehicle _x } forEach (_x getOrDefault ["reeds", []]) } forEach _cases;
	} forEach [20, 45];
	sleep 1;

	{
		private _rec = _x;
		private _case = _rec get "case";
		private _ids = createHashMap;
		{ _ids set [netId _x, "s"] } forEach (_case get "settled");
		{ _ids set [netId _x, "m"] } forEach (_case get "movers");
		{ _ids set [netId _x, "e"] } forEach (_case get "enemies");
		private _mover = netId (_rec get "m");
		private _from = _rec get "t0";
		private _to = _from + (_rec get "end");
		private _preFrom = _from - 14;
		private _in = { params ["_t", "_a", "_b"]; _t >= _a && { _t < _b } };
		private _shotsBy = {
			params ["_role", "_a", "_b"];
			BCB_cfShots select { (_ids getOrDefault [_x select 1, ""]) == _role && { [_x select 0, _a, _b] call _in } }
		};
		private _passes = {
			params ["_victim", "_shooter", "_a", "_b"];
			BCB_cfPasses select { [_x select 0, _a, _b] call _in && { (_ids getOrDefault [_x select 1, ""]) in _victim } && { (_ids getOrDefault [_x select 2, ""]) in _shooter } }
		};
		private _sShots = ["s", _from, _to] call _shotsBy;
		private _byShooter = createHashMap;
		{ _byShooter set [_x select 1, (_byShooter getOrDefault [_x select 1, 0]) + 1] } forEach _sShots;
		private _ff = BCB_cfPasses select {
			[_x select 0, _from, _to] call _in && { (_ids getOrDefault [_x select 1, ""]) in ["s", "m"] }
				&& { (_ids getOrDefault [_x select 2, ""]) in ["s", "m"] } && { (_x select 1) != (_x select 2) }
		};
		private _ffMin = 1e9;
		{ _ffMin = _ffMin min (_x select 3) } forEach _ff;
		private _ffHits = BCB_cfParts select {
			[_x select 0, _from, _to] call _in && { (_ids getOrDefault [_x select 1, ""]) in ["s", "m"] }
				&& { (_ids getOrDefault [_x select 2, ""]) in ["s", "m"] } && { (_x select 1) != (_x select 2) }
		};
		private _danger = BCB_cfDanger select { [_x select 0, _from, _to] call _in && { (_ids getOrDefault [_x select 1, ""]) != "" } };
		private _dangerMin = 1e9;
		{ _dangerMin = _dangerMin min (_x select 3) } forEach _danger;
		private _n = (_rec get "samples") max 1;
		private _took = _rec getOrDefault ["took", -1];
		[_name, 2 * (_case get "trial") + (_rec get "k"), [
			["crossing", _rec get "k"],
			["contact", parseNumber ((["e", _preFrom, _to] call _shotsBy) isNotEqualTo [])],
			["arrived", parseNumber (_took >= 0)], ["took", if (_took >= 0) then { _took toFixed 2 } else { "na" }],
			["exposed", ((_rec get "exposed") / ((_rec get "end") max 0.1)) toFixed 2],
			["eShots", count (["e", _from, _to] call _shotsBy)],
			["eNear", count (BCB_cfPasses select { [_x select 0, _from, _to] call _in && { (_x select 1) == _mover } && { (_ids getOrDefault [_x select 2, ""]) == "e" } })],
			["hits", { (_x select 1) == _mover && { (_x select 2) == "e" } && { [_x select 0, _from, _to] call _in } } count BCB_cfHits],
			["parts", { (_x select 1) == _mover && { (_ids getOrDefault [_x select 2, ""]) == "e" } && { [_x select 0, _from, _to] call _in } } count BCB_cfParts],
			["sShots", count _sShots], ["sPre", count (["s", _preFrom, _from] call _shotsBy)],
			["sNear", count ([["e"], ["s"], _from, _to] call _passes)], ["sNearPre", count ([["e"], ["s"], _preFrom, _from] call _passes)],
			["sFiring", { _x >= 2 } count (values _byShooter)], ["sBurst", count (_rec get "burst")], ["sCover", count (_rec get "cover")], ["sPoint", count (_rec get "point")],
			["cShots", { _x select 2 } count _sShots], ["cNear", { _x select 4 } count ([["e"], ["s"], _from, _to] call _passes)],
			["eSup", ((_rec get "eSup") / _n) toFixed 2], ["eLevel", ((_rec get "eLevel") / _n) toFixed 1], ["sLevel", ((_rec get "sLevel") / _n) toFixed 1],
			["ffNear", count _ff], ["ffMin", if (_ff isEqualTo []) then { "na" } else { _ffMin toFixed 2 }], ["ffHits", count _ffHits],
			["ffLine", { (_x select 3) < 1.5 } count _danger], ["ffRunner", { (_x select 3) < 1.5 && { (_x select 2) == _mover } } count _danger],
			["ffLineMin", if (_danger isEqualTo []) then { "na" } else { _dangerMin toFixed 2 }],
			["ffCover", { (_x select 3) < 1.5 && { _x select 4 } } count _danger],
			["hidden", ((_rec get "hidden") / ((_rec get "looks") max 1)) toFixed 2], ["plain", ((_rec get "plain") / ((_rec get "looks") max 1)) toFixed 2],
			["drift", (_rec getOrDefault ["drift", 0]) toFixed 1]
		]] call BCB_emit;
	} forEach _crossings;

	[_name] call BCB_endIsolationCheck;
	[_all] call BCT_cleanup;
	BCB_cfShots = nil;
	BCB_cfPasses = nil;
	BCB_cfHits = nil;
	BCB_cfParts = nil;
	BCB_cfDanger = nil;
} forEach _scenarios;
BCB_cfCovering = nil;

bcombat_allow_smoke_grenades = _savedSmoke;
bcombat_degradation_distance = _savedDetail;
bcombat_danger_max_distance = _savedDanger;
bcombat_allow_waypointless_pursuit = _savedWaypointless;
bcombat_suppressive_fire_duration = _savedBurst;
