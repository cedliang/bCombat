// A/B benchmark: the first seconds of a meeting engagement (alertness vs suppression). Two fire teams of four
// riflemen (or, in the duel, two lone riflemen) stand in the open, facing each other, in AWARE with no waypoints and no reveal:
// each soldier has to spot the enemy himself, so the engine's own first-contact danger event fires. Damage is on.
// Metrics per trial, per side ("w" = west, "e" = east):
//   <side>FirstShot  seconds from the start until the side's first round ("na" if none)
//   <side>FirstHit   seconds from the start until the side's first hit on an enemy ("na" if none)
//   <side>Hits15     hits the side scored in the 15 s after its first round
//   <side>Hits       hits the side scored in the whole window
//   <side>Shots      rounds fired per soldier
//   <side>Acc        hits per round fired over the window
//   <side>Sup        mean bcombat_suppression_level of the side's living soldiers over the 20 s after its first
//                    round (before alertness was split from suppression, casualties and a lone soldier's first
//                    contact added suppression too)
//   <side>SupFirst   mean bcombat_suppression_level of the side's living soldiers at the sample in which it first
//                    fired: what contact alone did to them before the exchange
//   <side>Alert      mean alertness (bcombat_fnc_alertness) of the side's living soldiers from its first round to the
//                    end of the window: whether the fight keeps them alert
//   <side>Alive      soldiers alive at the end
// Before that split the first-contact penalty only applied to a soldier who knew no other live enemy, so in the team
// scenarios it hardly ever fires: there contact, casualties and heard gunfire arrive together. The duel isolates it.
// In the "vanilla" scenario only west runs bCombat (bcombat_allowed_sides = [west]), so west's numbers compare
// the two builds against an unchanged opponent.
call compile preprocessFileLineNumbers "bench\helpers.sqf";

private _savedDetail = bcombat_degradation_distance;
private _savedDanger = bcombat_danger_max_distance;
private _savedSides = +bcombat_allowed_sides;
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;

// [id, window (s), trials, separation (m), bCombat sides ([] = both), soldiers per side]
call compile preprocessFileLineNumbers "bench\morale.sqf";
private _scenarios = [
	["open_200m", 45, 3, 200, [], 4],
	["vanilla_200m", 45, 3, 200, [west], 4],
	["duel_120m", 40, 3, 120, [], 1]
];

{
	_x params ["_name", "_window", "_trials", "_sep", "_sides", "_size"];
	if !([_name] call BCB_runScenario) then { continue; };
	private _row = _forEachIndex;
	bcombat_allowed_sides = +_sides;

	call BCB_beginIsolationCheck;
	call BCB_moraleBegin;
	private _cases = [];
	for "_t" from 0 to (_trials - 1) do {
		private _base = [1500 + _t * 3000, 4600 + _row * 900, 0];
		private _teams = [];
		{
			_x params ["_side", "_cls", "_dy", "_dir"];
			private _grp = createGroup [_side, true];
			private _units = [];
			for "_i" from 0 to (_size - 1) do {
				private _u = _grp createUnit [_cls, (_base vectorAdd [-2 * (_size - 1) + _i * 4, _dy, 0]), [], 0, "NONE"];
				[_u, _t] call BCB_watchTrialUnit;
				_u setDir _dir;
				_u allowFleeing 0;
				_units pushBack _u;
			};
			_grp setBehaviour "AWARE";
			_grp setCombatMode "YELLOW";
			_teams pushBack _units;
		} forEach [[west, "B_Soldier_F", 0, 0], [east, "O_Soldier_F", _sep, 180]];
		_cases pushBack _teams;
	};

	private _ready = true;
	{
		{
			if (_sides isEqualTo [] || { side _x in _sides }) then {
				if !([_x, 8] call BCT_waitUnitInit) then { _ready = false; };
			};
		} forEach ((_x select 0) + (_x select 1));
	} forEach _cases;
	[_ready, format ["%1: fixture units should initialize", _name]] call BCT_assertTrue;

	BCB_shots = createHashMap;
	BCB_lastShot = createHashMap;
	// Per trial and side key: list of hit times on the enemy.
	BCB_contactHits = createHashMap;
	{
		private _trial = _forEachIndex;
		{
			[_x] call BCB_trackShots;
			_x setVariable ["BCB_key", format ["%1%2", _trial, ["e", "w"] select (side group _x == west)]];
			_x addEventHandler ["Hit", {
				params ["_unit", "_source", "", "_instigator"];
				private _who = [_source, _instigator] select (!isNull _instigator);
				if (isNull _who || { side group _who == side group _unit }) exitWith {};
				private _key = _who getVariable ["BCB_key", ""];
				if (_key == "") exitWith {};
				(BCB_contactHits getOrDefault [_key, [], true]) pushBack time;
			}];
		} forEach ((_x select 0) + (_x select 1));
	} forEach _cases;

	// Per trial and side key: [first shot time, suppression sum, samples, suppression at the first shot, alertness sum,
	// alertness samples]
	private _side = createHashMap;
	private _t0 = time;
	while { time - _t0 < _window } do {
		sleep 0.5;
		{
			_x params ["_w", "_e"];
			private _trial = _forEachIndex;
			{
				_x params ["_mine", "_key"];
				private _k = format ["%1%2", _trial, _key];
				private _st = _side getOrDefault [_k, [-1, 0, 0, -1, 0, 0], true];
				_mine call BCB_sampleTrialTargets;
				_mine call BCB_moraleSample;
				if ((_st select 0) < 0 && { (_mine findIf { (BCB_shots getOrDefault [netId _x, 0]) > 0 }) >= 0 }) then {
					_st set [0, time];
					private _living = _mine select { alive _x };
					private _sum = 0;
					{ _sum = _sum + (_x getVariable ["bcombat_suppression_level", 0]); } forEach _living;
					_st set [3, _sum / ((count _living) max 1)];
				};
				if ((_st select 0) >= 0) then {
					{
						if (alive _x) then {
							_st set [4, (_st select 4) + ([_x] call bcombat_fnc_alertness)];
							_st set [5, (_st select 5) + 1];
						};
					} forEach _mine;
				};
				if ((_st select 0) >= 0 && { time - (_st select 0) <= 20 }) then {
					{
						if (alive _x) then {
							_st set [1, (_st select 1) + (_x getVariable ["bcombat_suppression_level", 0])];
							_st set [2, (_st select 2) + 1];
						};
					} forEach _mine;
				};
			} forEach [[_w, "w"], [_e, "e"]];
		} forEach _cases;
	};

	{
		_x params ["_w", "_e"];
		private _trial = _forEachIndex;
		private _pairs = [];
		{
			_x params ["_units", "_key"];
			private _k = format ["%1%2", _trial, _key];
			(_side getOrDefault [_k, [-1, 0, 0, -1, 0, 0]]) params ["_firstShotT", "_supSum", "_supN", "_supFirst", "_alertSum", "_alertN"];
			private _hits = BCB_contactHits getOrDefault [_k, []];
			private _shots = 0;
			{ _shots = _shots + (BCB_shots getOrDefault [netId _x, 0]); } forEach _units;
			private _hits15 = if (_firstShotT < 0) then { 0 } else { { _x - _firstShotT <= 15 } count _hits };
			_pairs append [
				[_key + "FirstShot", if (_firstShotT < 0) then { "na" } else { (_firstShotT - _t0) toFixed 1 }],
				[_key + "FirstHit", if (_hits isEqualTo []) then { "na" } else { ((selectMin _hits) - _t0) toFixed 1 }],
				[_key + "Hits15", _hits15],
				[_key + "Hits", count _hits],
				[_key + "Shots", (_shots / _size) toFixed 1],
				[_key + "Acc", ((count _hits) / (_shots max 1)) toFixed 3],
				[_key + "Sup", if (_supN == 0) then { "na" } else { (_supSum / _supN) toFixed 1 }],
				[_key + "SupFirst", if (_supFirst < 0) then { "na" } else { _supFirst toFixed 1 }],
				[_key + "Alert", if (_alertN == 0) then { "na" } else { (_alertSum / _alertN) toFixed 1 }],
				[_key + "Alive", { alive _x } count _units]
			];
		} forEach [[_w, "w"], [_e, "e"]];
		[_name, _trial, _pairs] call BCB_emit;
		[_w + _e] call BCT_cleanup;
	} forEach _cases;
	call BCB_moraleEnd;
	[_name] call BCB_endIsolationCheck;
	sleep 0.5;
} forEach _scenarios;

BCB_shots = nil;
BCB_lastShot = nil;
BCB_contactHits = nil;
bcombat_allowed_sides = _savedSides;
bcombat_degradation_distance = _savedDetail;
bcombat_danger_max_distance = _savedDanger;
bcombat_player_positions_until = -1;
