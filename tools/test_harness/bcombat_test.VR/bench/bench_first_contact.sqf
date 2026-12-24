// A/B benchmark: the first seconds of contact for a squad caught walking.
// Six riflemen in AWARE walk north on a MOVE waypoint, combat mode YELLOW. After 8 s three riflemen who know them,
// and whom they have not seen, open fire from the given range, 35 degrees right of the route, and keep firing for 60 s
// (skill 0.3, aiming 0.15, combat mode RED, held in place). The squad can be hurt, the ambushers cannot: a round that
// strikes one is counted. Scenarios:
//   open_<m>      nothing to hide behind within 40 m
//   cover_<m>     a low concrete barrier 6 m from each soldier toward the ambush, placed when it starts
//   hidden_<m>    as cover_<m>, and a line of smoke 12 m in front of the ambushers, laid 5 s before they open fire and
//                 renewed every 25 s, hides them. Their rounds come through it: as they cannot see the squad either, each
//                 lays a scripted suppressive burst every 3-6 s at where a living soldier is
//   *_plain       the squad without bCombat (bcombat_allowed_sides = [east]): Arma's own soldiers, for reference. The
//                 danger FSM override stays installed. Its fallback does nothing for soldiers outside bCombat's scope.
//                 In builds before 24 December 2026 it stopped them for 4-8 s when they could fire (Stop_to_fire)
//   *_bare        as *_plain with that stop switched off (bcombat_fnc_danger_fallback_may_stop gives false). The two
//                 differ only in those earlier builds
//   *_lethal      the ambushers can be killed, so returned fire can end the ambush (kills10, kills30, kills60, clearS)
//   *_nocover     bCombat with its Reactive Cover Under Fire setting off (bcombat_allow_cover false): no cover moves and
//                 no ducking behind cover, everything else as bCombat
// Every scenario uses its own ground, so no fight is fought where an earlier one was.
// Metrics, times in seconds from the ambushers' first round:
//   first       the squad's first round back ("na": none in 60 s)       firers10  soldiers who fired in the first 10 s
//   firstMean   mean of each soldier's first round, for those who fired in 60 s, and firedN how many did
//   shots10, shots30, shots60   rounds fired by the squad              hits10, hits30, hits60   rounds that struck an ambusher
//   taken10, taken30, taken60   rounds that struck the squad           dead10, dead30, dead60
//   combatS     the leader reads COMBAT                                downS     half of the living are not standing
//   exposed10   share of living soldier samples in the first 10 s that a living ambusher could hit (BCB_isExposed)
//   sight10     the same share for samples in which the soldier could see an ambusher (VIEW from his eyes)
//   moved10     soldiers who began a bCombat cover move in the first 10 s
//   sightEnd    living soldiers who can see an ambusher at the end      exposedEnd  living soldiers exposed at the end
//   kills10, kills30, kills60   ambushers dead (lethal scenarios)      clearS    the last ambusher dies ("na": not in 60 s)
// Every 0.25 s for the first 12 s, then every second, one [BCB_FC] line per soldier traces stance, speed, command,
// bCombat's task, cover hold and decision, sight, exposure and rounds (docs/research/probes/first_contact/trace.py reads them).
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _scenarios = [
	["open_80", 74, 4, 80, "open", [], []],
	["open_80_plain", 74, 4, 80, "open", [east], []],
	["open_200", 74, 4, 200, "open", [], []],
	["open_200_plain", 74, 4, 200, "open", [east], []],
	["cover_80", 74, 4, 80, "cover", [], []],
	["cover_80_plain", 74, 4, 80, "cover", [east], []],
	["cover_200", 74, 4, 200, "cover", [], []],
	["cover_200_plain", 74, 4, 200, "cover", [east], []],
	["hidden_120", 74, 4, 120, "hidden", [], []],
	["hidden_120_plain", 74, 4, 120, "hidden", [east], []],
	["open_200_bare", 74, 4, 200, "open", [east], ["bare"]],
	["cover_80_bare", 74, 4, 80, "cover", [east], ["bare"]],
	["cover_200_bare", 74, 4, 200, "cover", [east], ["bare"]],
	["hidden_120_bare", 74, 4, 120, "hidden", [east], ["bare"]],
	["open_200_lethal", 74, 4, 200, "open", [], ["lethal"]],
	["open_200_lethal_bare", 74, 4, 200, "open", [east], ["lethal", "bare"]],
	["cover_80_lethal", 74, 4, 80, "cover", [], ["lethal"]],
	["cover_80_lethal_bare", 74, 4, 80, "cover", [east], ["lethal", "bare"]],
	["cover_200_lethal", 74, 4, 200, "cover", [], ["lethal"]],
	["cover_200_lethal_bare", 74, 4, 200, "cover", [east], ["lethal", "bare"]],
	["hidden_120_lethal", 74, 4, 120, "hidden", [], ["lethal"]],
	["hidden_120_lethal_bare", 74, 4, 120, "hidden", [east], ["lethal", "bare"]],
	["cover_80_nocover", 74, 4, 80, "cover", [], ["nocover"]],
	["cover_200_nocover", 74, 4, 200, "cover", [], ["nocover"]],
	["cover_80_lethal_nocover", 74, 4, 80, "cover", [], ["lethal", "nocover"]],
	["cover_200_lethal_nocover", 74, 4, 200, "cover", [], ["lethal", "nocover"]],
	["hidden_120_lethal_nocover", 74, 4, 120, "hidden", [], ["lethal", "nocover"]]
];
private _savedSides = +bcombat_allowed_sides;
private _savedDetail = bcombat_degradation_distance;
private _savedLogSize = bcombat_owner_log_size;
private _savedCover = bcombat_allow_cover;
bcombat_degradation_distance = -1;
// Keep a whole minute of each soldier's decision log for the trace. Diagnostics only.
bcombat_owner_log_size = 80;
private _walk = 8;
private _fight = 60;
private _bearing = 35;

// Pass-through observers of bCombat's own choices, for the trace only. They log and return the original result.
private _wrap = {
	BCB_fcOrig = createHashMapFromArray [
		["task_set", bcombat_fnc_task_set], ["evasive_cover", bcombat_fnc_evasive_cover],
		["return_fire", bcombat_fnc_react_return_fire], ["suppress", bcombat_fnc_suppress]
	];
	bcombat_fnc_task_set = {
		if (canSuspend) exitWith { [bcombat_fnc_task_set, _this] call CBA_fnc_directCall };
		private _r = _this call (BCB_fcOrig get "task_set");
		_this params ["_u", ["_task", ""], ["_prio", -1], ["_args", []]];
		if (!isNil { _u getVariable "BCB_fcIdx" }) then {
			diag_log format ["[BCB_FCE] %1 %2 %3 %4 task %5 %6 %7 %8", BCB_fcScenario, _u getVariable "BCB_trial", _u getVariable "BCB_fcIdx",
				(time - BCB_fcT0) toFixed 2, _task select [12], _prio, _r, (_args param [1, -1])];
		};
		_r
	};
	bcombat_fnc_evasive_cover = {
		if (canSuspend) exitWith { [bcombat_fnc_evasive_cover, _this] call CBA_fnc_directCall };
		private _r = _this call (BCB_fcOrig get "evasive_cover");
		private _u = _this select 0;
		if (!isNil { _u getVariable "BCB_fcIdx" }) then {
			private _note = _u getVariable ["bcombat_cover_decision", []];
			diag_log format ["[BCB_FCE] %1 %2 %3 %4 cover %5 %6 %7 %8 %9", BCB_fcScenario, _u getVariable "BCB_trial", _u getVariable "BCB_fcIdx",
				(time - BCB_fcT0) toFixed 2, _this param [5, ""], [_r, "-"] select (_r == ""), _note param [1, "-"], _note param [2, []], _note param [4, []]];
		};
		_r
	};
	bcombat_fnc_react_return_fire = {
		if (canSuspend) exitWith { [bcombat_fnc_react_return_fire, _this] call CBA_fnc_directCall };
		_this params ["_u", "_shooter", ["_visible", false], ["_dist", 0], ["_speed", 0], ["_ang", 0]];
		if (!isNil { _u getVariable "BCB_fcIdx" }) then {
			diag_log format ["[BCB_FCE] %1 %2 %3 %4 returnfire %5 %6 %7 %8 %9", BCB_fcScenario, _u getVariable "BCB_trial", _u getVariable "BCB_fcIdx",
				(time - BCB_fcT0) toFixed 2, _visible, round _dist, _speed toFixed 1, round _ang, _u getVariable ["bcombat_suppression_level", 0]];
		};
		_this call (BCB_fcOrig get "return_fire")
	};
	bcombat_fnc_suppress = {
		if (canSuspend) exitWith { [bcombat_fnc_suppress, _this] call CBA_fnc_directCall };
		private _r = _this call (BCB_fcOrig get "suppress");
		private _u = _this select 0;
		if (!isNil { _u getVariable "BCB_fcIdx" }) then {
			diag_log format ["[BCB_FCE] %1 %2 %3 %4 suppress %5", BCB_fcScenario, _u getVariable "BCB_trial", _u getVariable "BCB_fcIdx",
				(time - BCB_fcT0) toFixed 2, _r];
		};
		_r
	};
};
private _unwrap = {
	bcombat_fnc_task_set = BCB_fcOrig get "task_set";
	bcombat_fnc_evasive_cover = BCB_fcOrig get "evasive_cover";
	bcombat_fnc_react_return_fire = BCB_fcOrig get "return_fire";
	bcombat_fnc_suppress = BCB_fcOrig get "suppress";
	BCB_fcOrig = nil;
};

// Can _u see any living one of _enemies from his eyes, and can any of them hit him?
private _sight = {
	params ["_u", "_enemies"];
	_enemies = _enemies select { alive _x };
	private _eye = eyePos _u;
	[
		(_enemies findIf { ([_u, "VIEW", _x] checkVisibility [_eye, aimPos _x]) > 0.5 }) >= 0,
		(_enemies findIf { [_u, _x] call BCB_isExposed }) >= 0
	]
};

{
	_x params ["_name", "_window", "_trials", "_range", "_kind", "_sides", "_flags"];
	private _scenarioIndex = _forEachIndex;
	if !([_name] call BCB_runScenario) then { continue };
	bcombat_allowed_sides = +_sides;
	BCB_fcScenario = _name;
	BCB_fcT0 = time;
	call BCB_beginIsolationCheck;
	if (_sides isEqualTo []) then { call _wrap; };
	private _bare = "bare" in _flags && { !isNil "bcombat_fnc_danger_fallback_may_stop" };
	private _lethal = "lethal" in _flags;
	bcombat_allow_cover = _savedCover && { !("nocover" in _flags) };
	if (_bare) then {
		BCB_fcFallbackStop = bcombat_fnc_danger_fallback_may_stop;
		bcombat_fnc_danger_fallback_may_stop = { false };
	};
	// Three rows of five scenarios; the next fifteen sit 250 m east of the first, still inside VR.
	private _offset = [500 * (_scenarioIndex mod 5) + 250 * floor (_scenarioIndex / 15), 1200 * (floor (_scenarioIndex / 5) mod 3), 0];
	private _cases = [];
	for "_lane" from 0 to (_trials - 1) do {
		private _base = ([1300 + 3000 * (_lane mod 2), 1300 + 3000 * floor (_lane / 2), 0]) vectorAdd _offset;
		private _g = createGroup [west, true];
		private _team = [];
		{
			private _pos = _base vectorAdd _x;
			private _class = ["B_Soldier_TL_F", "B_Soldier_AR_F"] param [_forEachIndex, "B_Soldier_F"];
			private _u = _g createUnit [_class, _pos, [], 0, "NONE"];
			[_u, _lane] call BCB_watchTrialUnit;
			_u setVariable ["BCB_fcIdx", _forEachIndex];
			_u setPosATL _pos;
			_u setDir 0;
			_u allowDamage false;
			_u allowFleeing 0;
			_u addEventHandler ["FiredMan", {
				params ["_who", "_weapon"];
				if (_weapon in ["Throw", "Put"]) exitWith {};
				(BCB_fcShots getOrDefault [netId _who, [], true]) pushBack time;
			}];
			_u addEventHandler ["Suppressed", {
				params ["_who"];
				(BCB_fcPasses getOrDefault [netId _who, [], true]) pushBack time;
			}];
			_u addEventHandler ["HitPart", {
				private _hit = (_this select 0) select 0;
				(BCB_fcTaken getOrDefault [netId _hit, [], true]) pushBack time;
			}];
			_u addEventHandler ["Killed", {
				params ["_who"];
				BCB_fcDeaths set [netId _who, time];
			}];
			_team pushBack _u;
		} forEach [[0,0,0],[5,-5,0],[-5,-5,0],[10,-10,0],[-10,-10,0],[15,-15,0]];
		_g setBehaviour "AWARE";
		_g setCombatMode "YELLOW";
		_g setFormation "WEDGE";
		_cases pushBack (createHashMapFromArray [["team", _team], ["g", _g], ["base", _base], ["lane", _lane],
			["ambushers", []], ["objects", []], ["exposed10", 0], ["sight10", 0], ["n10", 0], ["moved", []]]);
	};
	{
		{
			if (_sides isEqualTo [] || { side _x in _sides }) then { [[_x, 8] call BCT_waitUnitInit, "fixture soldier initialized"] call BCT_assertTrue };
		} forEach (_x get "team");
	} forEach _cases;
	BCB_fcShots = createHashMap;
	BCB_fcPasses = createHashMap;
	BCB_fcTaken = createHashMap;
	BCB_fcHits = createHashMap;
	BCB_fcDeaths = createHashMap;
	BCB_fcAmbushShot = createHashMap;
	{
		private _wp = (_x get "g") addWaypoint [(_x get "base") vectorAdd [0, 1400, 0], 0];
		_wp setWaypointType "MOVE";
	} forEach _cases;

	private _start = time;
	BCB_fcT0 = _start + _walk;
	private _placed = false;
	private _ambushed = false;
	private _nextTrace = 0;
	private _nextSmoke = 0;
	while { time - _start < _window } do {
		sleep 0.25;
		private _now = time;
		// Where the ambushers will be: fixed 5 s before they open fire, so a smoke screen has time to bloom.
		if (!_placed && { _now >= _start + _walk - 5 }) then {
			_placed = true;
			{ _x set ["spot", (leader (_x get "g")) getPos [_range, _bearing]]; } forEach _cases;
		};
		if (_placed && { _kind == "hidden" } && { _now >= _nextSmoke }) then {
			_nextSmoke = _now + 25;
			{
				private _front = (_x get "spot") getPos [12, _bearing + 180];
				for "_k" from -3 to 3 do {
					(_x get "objects") pushBack (createVehicle ["SmokeShell", _front getPos [5 * _k, _bearing + 90], [], 0, "CAN_COLLIDE"]);
				};
			} forEach _cases;
		};
		if (!_ambushed && { _now >= _start + _walk }) then {
			_ambushed = true;
			BCB_fcT0 = _now;
			{
				private _case = _x;
				private _team = (_case get "team") select { alive _x };
				private _spot = _case get "spot";
				_case set ["standing0", { stance _x == "STAND" } count _team];
				_case set ["speed0", (_team apply { vectorMagnitude velocity _x }) call BIS_fnc_arithmeticMean];
				if (_kind in ["cover", "hidden"]) then {
					{
						private _o = createVehicle ["Land_CncBarrier_F", (_x getPos [6, _bearing]) getPos [1.5, _bearing + 90], [], 0, "CAN_COLLIDE"];
						_o setDir _bearing;
						if (isNil "BCB_fcBarrierLogged") then {
							BCB_fcBarrierLogged = true;
							diag_log format ["[BCB_FCB] barrier box %1", boundingBoxReal _o];
						};
						(_case get "objects") pushBack _o;
					} forEach _team;
				};
				private _ag = createGroup [east, true];
				private _ambushers = [];
				for "_k" from 0 to 2 do {
					private _p = _spot getPos [6 * (_k - 1), _bearing + 90];
					private _u = _ag createUnit ["O_Soldier_F", _p, [], 0, "NONE"];
					[_u, _case get "lane"] call BCB_watchTrialUnit;
					_u allowDamage _lethal;
					_u allowFleeing 0;
					_u disableAI "PATH";
					_u setPosATL [_p select 0, _p select 1, 0];
					_u setDir (_bearing + 180);
					_u setSkill 0.3;
					_u setSkill ["aimingAccuracy", 0.15];
					_u addEventHandler ["HitPart", {
						private _hit = (_this select 0) select 0;
						(BCB_fcHits getOrDefault [netId _hit, [], true]) pushBack time;
					}];
					_u addEventHandler ["Killed", {
						params ["_who"];
						BCB_fcDeaths set [netId _who, time];
					}];
					_u addEventHandler ["FiredMan", {
						params ["_who"];
						private _lane = _who getVariable ["BCB_trial", -1];
						if !(_lane in BCB_fcAmbushShot) then { BCB_fcAmbushShot set [_lane, time]; };
					}];
					{ _u reveal [_x, 4] } forEach _team;
					_ambushers pushBack _u;
				};
				_ag setBehaviour "COMBAT";
				_ag setCombatMode "RED";
				{ _x allowDamage true } forEach _team;
				_case set ["ambushers", _ambushers];
			} forEach _cases;
		};
		if (_ambushed) then {
			private _t = _now - BCB_fcT0;
			private _trace = _t <= 12 || { _now >= _nextTrace };
			if (_trace && { _t > 12 }) then { _nextTrace = _now + 1; };
			{
				private _case = _x;
				private _team = _case get "team";
				private _lead = leader (_case get "g");
				private _ambushers = _case get "ambushers";
				(_team + _ambushers) call BCB_sampleTrialTargets;
				if (_kind == "hidden") then {
					// They cannot see the squad through the smoke. Each lays a burst at where a living soldier is.
					{
						private _a = _x;
						if (alive _a && { time > (_a getVariable ["BCB_burstUntil", 0]) }) then {
							private _living = _team select { alive _x };
							if (_living isNotEqualTo []) then {
								private _target = selectRandom _living;
								_a doSuppressiveFire ((getPosASL _target) vectorAdd [0, 0, 1]);
								_a setVariable ["BCB_burstUntil", time + 3 + random 3];
							};
						};
					} forEach _ambushers;
				};
				private _first = BCB_fcAmbushShot getOrDefault [_case get "lane", -1];
				private _since = if (_first < 0) then { -1 } else { _now - _first };
				private _living = _team select { alive _x };
				if (!("combatS" in _case) && { _first >= 0 } && { behaviour _lead == "COMBAT" }) then { _case set ["combatS", _since] };
				if (!("downS" in _case) && { _first >= 0 } && { _living isNotEqualTo [] } && { ({ stance _x != "STAND" } count _living) * 2 >= count _living }) then {
					_case set ["downS", _since];
				};
				{
					private _u = _x;
					private _idx = _forEachIndex;
					private _alive = alive _u;
					([_u, _ambushers] call _sight) params ["_sees", "_seen"];
					if (!_alive) then { _sees = false; _seen = false; };
					private _task = ([_u] call bcombat_fnc_task_get_name) select [12];
					if (_alive && { _task == "task_move_to_cover" } && { _since >= 0 } && { _since <= 10 }) then { (_case get "moved") pushBackUnique _idx; };
					if (_alive && { _since >= 0 } && { _since <= 10 }) then {
						_case set ["n10", (_case get "n10") + 1];
						if (_seen) then { _case set ["exposed10", (_case get "exposed10") + 1]; };
						if (_sees) then { _case set ["sight10", (_case get "sight10") + 1]; };
					};
					if (_trace) then {
						private _note = _u getVariable ["bcombat_cover_decision", []];
						private _know = selectMax (_ambushers apply { _u knowsAbout _x });
						diag_log format ["[BCB_FC] %1", [
							_name, _case get "lane", _idx, _t toFixed 2, stance _u, (vectorMagnitude velocity _u) toFixed 1,
							currentCommand _u, _task, [0, 1] select ([_u, "move"] call bcombat_fnc_owner_holds),
							_note param [1, ""], ((_note param [0, -1]) - BCB_fcT0) toFixed 1, getForcedSpeed _u,
							_u getVariable ["bcombat_debug_danger_state", ""], behaviour _u,
							_u getVariable ["bcombat_suppression_level", 0], [0, 1] select _sees, [0, 1] select _seen, _know toFixed 2,
							count (BCB_fcShots getOrDefault [netId _u, []]), count (BCB_fcPasses getOrDefault [netId _u, []]),
							count (BCB_fcTaken getOrDefault [netId _u, []]), [0, 1] select _alive, unitPos _u,
							(getPosATL _u select 0) toFixed 1, (getPosATL _u select 1) toFixed 1,
							[0, 1] select (_u getVariable ["bcombat_fire_stopped", false]), [0, 1] select (!isNull assignedTarget _u)
						]];
					};
				} forEach _team;
				if (_t >= _fight - 0.5 && { !("sightEnd" in _case) }) then {
					private _l = _team select { alive _x };
					_case set ["sightEnd", { ([_x, _ambushers] call _sight) select 0 } count _l];
					_case set ["exposedEnd", { ([_x, _ambushers] call _sight) select 1 } count _l];
				};
			} forEach _cases;
		};
	};
	{
		private _case = _x;
		private _team = _case get "team";
		private _ambushers = _case get "ambushers";
		private _first = BCB_fcAmbushShot getOrDefault [_case get "lane", -1];
		private _f = { if (isNil "_this") then { "na" } else { _this toFixed 2 } };
		private _countIn = {
			params ["_map", "_units", "_lo", "_hi"];
			private _n = 0;
			{ _n = _n + ({ _x >= _lo && { _x < _hi } } count (_map getOrDefault [netId _x, []])) } forEach _units;
			_n
		};
		private _firsts = [];
		{
			private _times = (BCB_fcShots getOrDefault [netId _x, []]) select { _x >= _first };
			if (_first >= 0 && { _times isNotEqualTo [] }) then { _firsts pushBack ((_times select 0) - _first); };
		} forEach _team;
		private _deadBy = { params ["_s", ["_units", _team]]; { (BCB_fcDeaths getOrDefault [netId _x, 1e9]) < _first + _s } count _units };
		private _pairs = [["firstAmbush", ["na", (_first - BCB_fcT0) toFixed 2] select (_first >= 0)]];
		if (_first >= 0) then {
			private _none = _firsts isEqualTo [];
			_pairs append [
				["first", if (_none) then { "na" } else { (selectMin _firsts) toFixed 2 }],
				["firers10", { _x <= 10 } count _firsts],
				["firstMean", if (_none) then { "na" } else { (_firsts call BIS_fnc_arithmeticMean) toFixed 2 }],
				["firedN", count _firsts],
				["shots10", [BCB_fcShots, _team, _first, _first + 10] call _countIn],
				["shots30", [BCB_fcShots, _team, _first, _first + 30] call _countIn],
				["shots60", [BCB_fcShots, _team, _first, _first + 60] call _countIn],
				["hits10", [BCB_fcHits, _ambushers, _first, _first + 10] call _countIn],
				["hits30", [BCB_fcHits, _ambushers, _first, _first + 30] call _countIn],
				["hits60", [BCB_fcHits, _ambushers, _first, _first + 60] call _countIn],
				["taken10", [BCB_fcTaken, _team, _first, _first + 10] call _countIn],
				["taken30", [BCB_fcTaken, _team, _first, _first + 30] call _countIn],
				["taken60", [BCB_fcTaken, _team, _first, _first + 60] call _countIn],
				["dead10", [10] call _deadBy], ["dead30", [30] call _deadBy], ["dead60", [60] call _deadBy],
				["combatS", (_case get "combatS") call _f], ["downS", (_case get "downS") call _f],
				["exposed10", ((_case get "exposed10") / ((_case get "n10") max 1)) toFixed 3],
				["sight10", ((_case get "sight10") / ((_case get "n10") max 1)) toFixed 3],
				["moved10", count (_case get "moved")],
				["sightEnd", _case getOrDefault ["sightEnd", 0]], ["exposedEnd", _case getOrDefault ["exposedEnd", 0]],
				["standing0", _case get "standing0"], ["speed0", (_case get "speed0") toFixed 2],
				["kills10", [10, _ambushers] call _deadBy], ["kills30", [30, _ambushers] call _deadBy], ["kills60", [60, _ambushers] call _deadBy],
				["clearS", if (([60, _ambushers] call _deadBy) == count _ambushers) then {
					((selectMax (_ambushers apply { BCB_fcDeaths get netId _x })) - _first) toFixed 2
				} else { "na" }]
			];
		};
		[_name, _case get "lane", _pairs] call BCB_emit;
		// Each soldier's rounds, passes and hits taken, in seconds from the ambushers' first round.
		// One line per soldier and kind, at most 80 times a line: [scenario, lane, soldier, kind, part, times].
		{
			private _u = _x;
			private _idx = _forEachIndex;
			{
				_x params ["_kind", "_map"];
				private _times = ((_map getOrDefault [netId _u, []]) select { _x >= _first - 1 }) apply { round ((_x - _first) * 100) / 100 };
				for "_part" from 0 to ((floor ((count _times - 1) / 80)) max 0) do {
					diag_log format ["[BCB_FCU] %1", [_name, _case get "lane", _idx, _kind, _part, _times select [80 * _part, 80]]];
				};
			} forEach [["shot", BCB_fcShots], ["pass", BCB_fcPasses], ["taken", BCB_fcTaken]];
			if (netId _u in BCB_fcDeaths) then {
				diag_log format ["[BCB_FCU] %1", [_name, _case get "lane", _idx, "death", 0, [round (((BCB_fcDeaths get netId _u) - _first) * 100) / 100]]];
			};
		} forEach _team;
		// The decision log of each soldier, one entry a line: [time from the first round, activity, phase, trigger, outcome, reason].
		{
			private _idx = _forEachIndex;
			{
				_x params ["_time", "_activity", "_phase", ["_trigger", ""], ["_outcome", ""], ["_reason", ""]];
				if (_time >= BCB_fcT0 - 1) then {
					diag_log format ["[BCB_FCL] %1", [_name, _case get "lane", _idx, (_time - _first) toFixed 2, _activity, _phase, _trigger, _outcome, (format ["%1", _reason]) select [0, 160]]];
				};
			} forEach (_x getVariable ["bcombat_owner_log", []]);
		} forEach _team;
		[_team + _ambushers] call BCT_cleanup;
		{ deleteVehicle _x } forEach (_case get "objects");
	} forEach _cases;
	if (_sides isEqualTo []) then { call _unwrap; };
	if (_bare) then {
		bcombat_fnc_danger_fallback_may_stop = BCB_fcFallbackStop;
		BCB_fcFallbackStop = nil;
	};
	[_name] call BCB_endIsolationCheck;
	{ missionNamespace setVariable [_x, nil] } forEach ["BCB_fcShots", "BCB_fcPasses", "BCB_fcTaken", "BCB_fcHits", "BCB_fcDeaths", "BCB_fcAmbushShot", "BCB_fcScenario", "BCB_fcT0"];
} forEach _scenarios;
bcombat_owner_log_size = _savedLogSize;
bcombat_allow_cover = _savedCover;
bcombat_allowed_sides = _savedSides;
bcombat_degradation_distance = _savedDetail;
