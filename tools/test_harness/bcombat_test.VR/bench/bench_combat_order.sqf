// A/B benchmark: what a squad does once a fight is over, and how it meets the next one.
// Six riflemen in AWARE walk north on a MOVE waypoint. Two opponents 170 m to the north-east fire on them for 25 s
// (no damage either way). Then:
//   after_contact            the opponents are gone. The squad walks on for 150 s
//   after_contact_nostride   the same with Long Strides off
//   lull_ambush              the opponents are gone. 80 s later three ambushers open fire from 110 m, 35 degrees right of
//                            the route, and the squad can be hurt for 45 s. Each soldier finds a low barrier 4 m toward
//                            them, placed when the ambush starts
//   lull_hidden              the same, but the first two only step behind a wall 30 m east and stay alive through the
//                            lull. They come back with the third ambusher
//   *_vanilla                the squad without bCombat (bcombat_allowed_sides = [east]): plain Arma, for reference
// Metrics, times in seconds from the end of the first contact unless stated:
//   ordered   the leader carried an order for COMBAT when the contact ended (bCombat's, as no one else gives one here)
//   alarmS    Arma's own alarm lapsed (combatBehaviour of the group)    orderS  the leader's ordered behaviour left COMBAT
//   leftS     the leader's behaviour left COMBAT                        lullCombat  share of lull samples the leader read COMBAT
//   meanNorth, leastNorth  metres north after the contact (after_*: to the end, lull_*: to the ambush)
//   fourMoving  share of samples with four or more walking north at 1 m/s or more    spread  farthest from the leader at the end
//   from the ambush: behAmbush (leader read COMBAT), standing (soldiers standing), firstShotS, combatS, downS (half of the
//   living not standing), exposed and exposed10 (share of living soldier samples in a living ambusher's view, all and the
//   first 10 s), cover (living and out of view at the end), dead, damage, shots, hits (rounds that struck an ambusher)
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _scenarios = [
	["after_contact", 175, 4, false, []],
	["after_contact_nostride", 175, 4, false, []],
	["after_contact_vanilla", 175, 4, false, [east]],
	["lull_ambush", 150, 4, true, []],
	["lull_ambush_vanilla", 150, 4, true, [east]],
	["lull_hidden", 150, 4, true, []]
];
private _savedStrides = bcombat_allow_long_strides;
private _savedSides = +bcombat_allowed_sides;
private _savedDetail = bcombat_degradation_distance;
bcombat_degradation_distance = -1;
private _contact = 25;
private _lull = 80;
{
	_x params ["_name", "_window", "_trials", "_ambush", "_sides"];
	if !([_name] call BCB_runScenario) then { continue };
	bcombat_allowed_sides = +_sides;
	bcombat_allow_long_strides = _name != "after_contact_nostride";
	private _hidden = _name == "lull_hidden";
	call BCB_beginIsolationCheck;
	BCB_shots = createHashMap;
	BCB_lastShot = createHashMap;
	private _cases = [];
	for "_lane" from 0 to (_trials - 1) do {
		private _base = [1400 + 3000 * _lane, 1800, 0];
		private _g = createGroup [west, true];
		private _team = [];
		{
			private _pos = _base vectorAdd _x;
			private _class = ["B_Soldier_TL_F", "B_Soldier_AR_F"] param [_forEachIndex, "B_Soldier_F"];
			private _u = _g createUnit [_class, _pos, [], 0, "NONE"];
			[_u, _lane] call BCB_watchTrialUnit;
			[_u] call BCB_trackShots;
			_u setPosATL _pos;
			_u setDir 0;
			_u allowDamage false;
			_u allowFleeing 0;
			_team pushBack _u;
		} forEach [[0,0,0],[5,-5,0],[-5,-5,0],[10,-10,0],[-10,-10,0],[15,-15,0]];
		_g setBehaviour "AWARE";
		_g setCombatMode "YELLOW";
		private _eg = createGroup [east, true];
		private _opposition = [];
		{
			private _pos = _base vectorAdd _x;
			private _u = _eg createUnit ["O_Soldier_F", _pos, [], 0, "NONE"];
			[_u, _lane] call BCB_watchTrialUnit;
			_u setPosATL _pos;
			_u setDir 225;
			_u allowDamage false;
			_u allowFleeing 0;
			_u disableAI "PATH";
			_opposition pushBack _u;
		} forEach [[120,120,0],[132,112,0]];
		_eg setBehaviour "COMBAT";
		_eg setCombatMode "YELLOW";
		// A wall running north to south 150 m east hides the pair in lull_hidden from anywhere on the route.
		private _objects = [];
		if (_hidden) then {
			for "_y" from 92 to 148 step 4 do {
				private _o = createVehicle ["Land_CncWall4_F", _base vectorAdd [150, _y, 0], [], 0, "CAN_COLLIDE"];
				_o setDir 90;
				_objects pushBack _o;
			};
		};
		_cases pushBack (createHashMapFromArray [["team", _team], ["g", _g], ["base", _base], ["opp", _opposition], ["objects", _objects],
			["lane", _lane], ["ambushers", []], ["samples", 0], ["four", 0], ["lullCombat", 0], ["lullSamples", 0],
			["exposed", 0], ["exposedN", 0], ["exposed10", 0], ["exposed10N", 0]]);
	};
	{
		// Soldiers outside bcombat_allowed_sides never initialise bCombat.
		{
			if (_sides isEqualTo [] || { side _x in _sides }) then { [[_x, 8] call BCT_waitUnitInit, "fixture soldier initialized"] call BCT_assertTrue };
		} forEach ((_x get "team") + (_x get "opp"));
	} forEach _cases;
	{
		private _team = _x get "team";
		private _wp = (_x get "g") addWaypoint [(_x get "base") vectorAdd [0, 1400, 0], 0];
		_wp setWaypointType "MOVE";
		// Contact in every lane at the same moment.
		// They know him, he does not know them: their rounds, not a sighting, start it, as in most ambushes.
		{ private _o = _x; { _o reveal [_x, 4] } forEach _team } forEach (_x get "opp");
		_x set ["lastN", _team apply { getPosATL _x select 1 }];
	} forEach _cases;

	private _start = time;
	private _last = _start;
	private _ended = false;
	private _ambushAt = _start + _contact + _lull;
	private _ambushed = false;
	while { time - _start < _window } do {
		sleep 0.5;
		private _now = time;
		private _t = _now - _start;
		private _dt = _now - _last;
		// End of the first contact: gone, or behind the wall.
		if (!_ended && { _t >= _contact }) then {
			_ended = true;
			{
				private _case = _x;
				_case set ["n0", (_case get "team") apply { getPosATL _x select 1 }];
				_case set ["lastN", +(_case get "n0")];
				_case set ["ordered", parseNumber (combatBehaviour leader (_case get "g") == "COMBAT")];
				if (_hidden) then {
					{ _x setPosATL (((_case get "base") vectorAdd [160, 108 + 8 * _forEachIndex, 0])) } forEach (_case get "opp");
				} else {
					[_case get "opp"] call BCT_cleanup;
					_case set ["opp", []];
				};
			} forEach _cases;
		};
		if (_ambush && { !_ambushed } && { _now >= _ambushAt }) then {
			_ambushed = true;
			{
				private _case = _x;
				private _team = (_case get "team") select { alive _x };
				private _lead = leader (_case get "g");
				private _bearing = 35;
				private _spot = _lead getPos [110, _bearing];
				_case set ["nAmbush", (_case get "team") apply { getPosATL _x select 1 }];
				_case set ["behAmbush", parseNumber (behaviour _lead == "COMBAT")];
				_case set ["standing", { stance _x == "STAND" } count _team];
				// A low barrier 4 m from each soldier toward the ambush.
				{
					private _o = createVehicle ["Land_CncBarrier_F", (_x getPos [4, _bearing]) getPos [1.5, _bearing + 90], [], 0, "CAN_COLLIDE"];
					_o setDir _bearing;
					(_case get "objects") pushBack _o;
				} forEach _team;
				private _ag = if (_hidden) then { group ((_case get "opp") select 0) } else { createGroup [east, true] };
				private _ambushers = +(_case get "opp");
				for "_k" from (count _ambushers) to 2 do {
					private _u = _ag createUnit ["O_Soldier_F", _spot, [], 0, "NONE"];
					[_u, _case get "lane"] call BCB_watchTrialUnit;
					_u allowDamage false;
					_u allowFleeing 0;
					_u disableAI "PATH";
					_ambushers pushBack _u;
				};
				{
					private _p = _spot getPos [6 * (_forEachIndex - 1), _bearing + 90];
					_x setPosATL [_p select 0, _p select 1, 0];
					_x setDir (_bearing + 180);
					_x setSkill 0.3;
					_x setSkill ["aimingAccuracy", 0.15];
					_x setVariable ["BCB_hits", 0];
					_x addEventHandler ["HitPart", {
						private _hit = (_this select 0) select 0;
						_hit setVariable ["BCB_hits", (_hit getVariable ["BCB_hits", 0]) + 1];
					}];
					private _a = _x;
					{ _a reveal [_x, 4] } forEach _team;
				} forEach _ambushers;
				_ag setBehaviour "COMBAT";
				_ag setCombatMode "RED";
				{ _x allowDamage true } forEach _team;
				_case set ["ambushers", _ambushers];
				_case set ["shots0", _team apply { BCB_shots getOrDefault [netId _x, 0] }];
			} forEach _cases;
		};
		{
			private _case = _x;
			private _team = _case get "team";
			private _g = _case get "g";
			private _lead = leader _g;
			(_team + (_case get "opp") + (_case get "ambushers")) call BCB_sampleTrialTargets;
			if (_ended) then {
				private _since = _now - (_start + _contact);
				if (!("alarmS" in _case) && { combatBehaviour _g != "COMBAT" }) then { _case set ["alarmS", _since] };
				if (!("orderS" in _case) && { combatBehaviour _lead != "COMBAT" }) then { _case set ["orderS", _since] };
				if (!("leftS" in _case) && { behaviour _lead != "COMBAT" }) then { _case set ["leftS", _since] };
				if (!_ambushed) then {
					private _north = _team apply { getPosATL _x select 1 };
					private _moving = 0;
					{ if ((_north select _forEachIndex) - _x > _dt) then { _moving = _moving + 1 } } forEach (_case get "lastN");
					_case set ["lastN", _north];
					_case set ["samples", (_case get "samples") + 1];
					if (_moving >= 4) then { _case set ["four", (_case get "four") + 1] };
					_case set ["lullSamples", (_case get "lullSamples") + 1];
					if (behaviour _lead == "COMBAT") then { _case set ["lullCombat", (_case get "lullCombat") + 1] };
				};
			};
			if (_ambushed) then {
				private _since = _now - _ambushAt;
				private _living = _team select { alive _x };
				private _shooters = (_case get "ambushers") select { alive _x };
				private _exp = { private _u = _x; (_shooters findIf { [_u, _x] call BCB_isExposed }) >= 0 } count _living;
				_case set ["exposed", (_case get "exposed") + _exp];
				_case set ["exposedN", (_case get "exposedN") + count _living];
				if (_since <= 10) then {
					_case set ["exposed10", (_case get "exposed10") + _exp];
					_case set ["exposed10N", (_case get "exposed10N") + count _living];
				};
				private _fired = (_team findIf { (BCB_lastShot getOrDefault [netId _x, -1]) >= _ambushAt }) >= 0;
				if (!("firstShotS" in _case) && { _fired }) then {
					_case set ["firstShotS", (selectMin ((_team select { (BCB_lastShot getOrDefault [netId _x, -1]) >= _ambushAt }) apply { BCB_lastShot get netId _x })) - _ambushAt];
				};
				if (!("combatS" in _case) && { behaviour _lead == "COMBAT" }) then { _case set ["combatS", _since] };
				if (!("downS" in _case) && { _living isNotEqualTo [] } && { ({ stance _x != "STAND" } count _living) * 2 >= count _living }) then { _case set ["downS", _since] };
				_case set ["coverEnd", { private _u = _x; (_shooters findIf { [_u, _x] call BCB_isExposed }) < 0 } count _living];
			};
		} forEach _cases;
		_last = _now;
	};
	{
		private _case = _x;
		private _team = _case get "team";
		private _g = _case get "g";
		private _lead = leader _g;
		private _n0 = _case get "n0";
		private _nEnd = _case getOrDefault ["nAmbush", _team apply { getPosATL _x select 1 }];
		private _gain = [];
		{ _gain pushBack (_x - (_n0 select _forEachIndex)) } forEach _nEnd;
		private _f = { if (isNil "_this") then { "na" } else { _this toFixed 1 } };
		private _pairs = [
			["ordered", _case getOrDefault ["ordered", 0]], ["alarmS", (_case get "alarmS") call _f], ["orderS", (_case get "orderS") call _f], ["leftS", (_case get "leftS") call _f],
			["meanNorth", ((_gain call BIS_fnc_arithmeticMean)) toFixed 1], ["leastNorth", (selectMin _gain) toFixed 1],
			["fourMoving", ((_case get "four") / ((_case get "samples") max 1)) toFixed 3],
			["lullCombat", ((_case get "lullCombat") / ((_case get "lullSamples") max 1)) toFixed 3]
		];
		if (_ambush) then {
			private _shots0 = _case get "shots0";
			private _shots = 0;
			{ _shots = _shots + (BCB_shots getOrDefault [netId _x, 0]) - (_shots0 select _forEachIndex) } forEach _team;
			private _hits = 0;
			{ _hits = _hits + (_x getVariable ["BCB_hits", 0]) } forEach (_case get "ambushers");
			private _damage = 0;
			{ _damage = _damage + ([damage _x, 1] select !alive _x) } forEach _team;
			_pairs append [
				["behAmbush", _case get "behAmbush"], ["standing", _case get "standing"],
				["firstShotS", (_case get "firstShotS") call _f], ["combatS", (_case get "combatS") call _f], ["downS", (_case get "downS") call _f],
				["exposed", ((_case get "exposed") / ((_case get "exposedN") max 1)) toFixed 3],
				["exposed10", ((_case get "exposed10") / ((_case get "exposed10N") max 1)) toFixed 3],
				["cover", _case getOrDefault ["coverEnd", 0]], ["dead", { !alive _x } count _team], ["damage", _damage toFixed 2],
				["shots", _shots], ["hits", _hits]
			];
		} else {
			_pairs pushBack ["spread", (selectMax ((_team select { alive _x }) apply { _x distance2D _lead })) toFixed 1];
		};
		[_name, _case get "lane", _pairs] call BCB_emit;
		[_team + (_case get "opp") + (_case get "ambushers")] call BCT_cleanup;
		{ deleteVehicle _x } forEach (_case get "objects");
	} forEach _cases;
	[_name] call BCB_endIsolationCheck;
	BCB_shots = nil;
	BCB_lastShot = nil;
} forEach _scenarios;
bcombat_allow_long_strides = _savedStrides;
bcombat_allowed_sides = _savedSides;
bcombat_degradation_distance = _savedDetail;
