// A/B benchmark: where a halted squad stands while it waits in combat (halt posture).
// Each trial is a four-man group in LINE formation facing north, halted with no waypoint, and an unarmed, passive
// enemy 100 m north of the leader, in view. Two 8 m stone walls run east-west 4 m behind the line, one either side
// of the leader, so the soldiers on their slots stand in the open with cover a short walk south. Every soldier is
// passive (no damage, hold fire, no AUTOCOMBAT), so nothing fires: what changes is only where the squad waits. The
// engine's own formation logic in COMBAT may take a member into cover too; the bench counts that as well. Trials sit
// 3 km apart so no soldier perceives another trial's enemy. Metrics per trial, over the three members:
//   exposedHold   fraction of member samples exposed to the enemy (BCB_isExposed) from 10 s in until the leader is
//                 ordered on (or the window ends)
//   exposedEnd    members exposed when that phase ends, out of 3
//   coverMoves    bCombat cover moves started by the members (decision-log "moving" entries)
//   startDist     mean metres from each member to where it stood when sampling began, when that phase ends
//                 (formationPosition is no use here: it returns a held soldier's own position)
//   tFollow       seconds from the leader's order until every member has moved 3 m from where it stood ("na" if
//                 not all did, or no order)
//   endDistLeader mean metres from each member to the leader at the end of the window
//   leaderMoved   metres the leader moved from its start (fixture check: ~0 unless ordered to move)
//   aiOnly        members offered AI-only combat actions in a player stand-in trial (out of 3)
//   haltHolds     completed Halt arrivals (decision-log "holding" entries)
//   claimsEnd     members with a movement claim still active after the stand-in leader moved on
// The stand-in is AI to raw isPlayer checks. An older build can therefore dispatch Halt via AI-only maintenance.
// Read aiOnly alongside coverMoves. Neither metric alone establishes behaviour with a human in command.
call compile preprocessFileLineNumbers "bench\helpers.sqf";

private _savedDetail = bcombat_degradation_distance;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;

// [id, window (s), trials, options]
// Options: "leaderMoveAt"/"leaderMoveTo" order the leader (doMove) to an offset from its start that many seconds in.
private _scenarios = [
	["halt_hold_60s", 60, 4, createHashMap],
	["halt_then_move", 60, 4, createHashMapFromArray [["leaderMoveAt", 40], ["leaderMoveTo", [0, -40]]]],
	["halt_player_off", 45, 4, createHashMapFromArray [["playerHalt", false], ["leaderMoveAt", 30], ["leaderMoveTo", [0, -40]]]],
	["halt_player_on", 45, 4, createHashMapFromArray [["playerHalt", true], ["leaderMoveAt", 30], ["leaderMoveTo", [0, -40]]]],
	["halt_openings", 50, 8, createHashMap]
];

{
	_x params ["_name", "_window", "_trials", "_opts"];
	if !([_name] call BCB_runScenario) then { continue; };
	if (_name == "halt_openings") then {
		#include "halt_openings.sqf"
		continue;
	};
	private _row = _forEachIndex;
	private _moveAt = _opts getOrDefault ["leaderMoveAt", -1];
	private _moveTo = _opts getOrDefault ["leaderMoveTo", []];
	private _holdEnd = [_window, _moveAt] select (_moveAt >= 0);
	private _playerCase = "playerHalt" in _opts;
	private _savedPlayerHalt = missionNamespace getVariable ["bcombat_allow_player_group_halt_cover", false];
	if (_playerCase) then {
		call BCB_beginIsolationCheck;
		bcombat_allow_player_group_halt_cover = _opts get "playerHalt";
		BCB_originalPlayerLed = bcombat_fnc_is_player_led;
		BCB_originalCombatActions = bcombat_fnc_try_combat_actions;
		bcombat_fnc_is_player_led = {
			(leader (_this select 0)) getVariable ["BCB_playerLeader", false] || { _this call BCB_originalPlayerLed }
		};
		bcombat_fnc_try_combat_actions = {
			private _actor = _this select 0;
			if ((leader _actor) getVariable ["BCB_playerLeader", false]) then { _actor setVariable ["BCB_aiOnly", true]; };
			_this call BCB_originalCombatActions
		};
	};

	private _cases = [];
	for "_t" from 0 to (_trials - 1) do {
		private _base = [1500 + (_t mod 2) * 3000, 2200 + (floor (_t / 2)) * 3000 + _row * 250, 0];
		private _walls = [[-7.5, -4], [7.5, -4]] apply {
			private _w = createVehicle ["Land_Stone_8m_F", _base vectorAdd [_x select 0, _x select 1, 0], [], 0, "CAN_COLLIDE"];
			_w setDir 0;
			_w
		};
		private _enemy = [east, _base vectorAdd [0, 100, 0]] call BCT_spawnUnit;
		[_enemy] call BCB_prepUnarmed;
		_enemy disableAI "ALL";
		_enemy setDir 180;

		private _grp = createGroup [west, true];
		private _leader = _grp createUnit ["B_Soldier_F", _base, [], 0, "NONE"];
		if (_playerCase) then { _leader setVariable ["BCB_playerLeader", true]; };
		_leader setPosATL _base;
		_leader setDir 0;
		_grp setFormation "LINE";
		_grp setFormDir 0;
		private _members = [];
		for "_m" from 1 to 3 do {
			private _pos = _base vectorAdd [([-5, 5] select (_m mod 2)) * (ceil (_m / 2)), 0, 0];
			private _unit = _grp createUnit ["B_Soldier_F", _pos, [], 0, "NONE"];
			_unit setPosATL _pos;
			_unit setDir 0;
			_members pushBack _unit;
		};
		{ [_x] call BCB_prepPassive; } forEach (_members + [_leader]);
		if (_playerCase) then { { [_x, _t] call BCB_watchTrialUnit; } forEach (_members + [_leader, _enemy]); };
		_cases pushBack [_leader, _members, _enemy, _walls, _base];
	};

	private _ready = true;
	{
		_x params ["_leader", "_members", "_enemy"];
		{ if !([_x, 8] call BCT_waitUnitInit) then { _ready = false; }; } forEach (_members + [_leader, _enemy]);
	} forEach _cases;
	[_ready, format ["%1: fixture units should initialize", _name]] call BCT_assertTrue;

	{
		_x params ["_leader", "_members", "_enemy"];
		{ _x doFollow _leader; _x reveal [_enemy, 4]; } forEach _members;
		_leader reveal [_enemy, 4];
	} forEach _cases;
	sleep 3;
	{
		_x params ["_leader", "_members", "_enemy"];
		[behaviour _leader == "COMBAT" && { ({ _x distance2D _leader < 25 } count _members) == 3 }, format ["%1 trial %2: the squad should stand together in COMBAT", _name, _forEachIndex]] call BCT_assertTrue;
	} forEach _cases;

	// [log entries seen, cover moves, exposed samples, samples, exposed at hold end, start distance at hold end,
	//  member positions at the order, follow time, member positions at the start]
	private _stats = _cases apply { [[], 0, 0, 0, -1, -1, [], -1, (_x select 1) apply { getPosATL _x }] };
	private _t0 = time;
	private _ordered = false;
	private _holdSampled = false;

	while { time - _t0 < _window } do {
		private _elapsed = time - _t0;
		if (!_holdSampled && { _elapsed >= _holdEnd - 0.05 || { _elapsed >= _window - 0.15 } }) then {
			_holdSampled = true;
			{
				_x params ["_leader", "_members", "_enemy"];
				private _st = _stats select _forEachIndex;
				_st set [4, { [_x, _enemy] call BCB_isExposed } count _members];
				private _start = _st select 8;
				private _gone = 0;
				{ _gone = _gone + (_x distance2D (_start select _forEachIndex)); } forEach _members;
				_st set [5, _gone / 3];
			} forEach _cases;
		};
		if (!_ordered && { _moveAt >= 0 } && { _elapsed >= _moveAt }) then {
			_ordered = true;
			{
				_x params ["_leader", "_members", "", "", "_base"];
				(_stats select _forEachIndex) set [6, _members apply { getPosATL _x }];
				_leader doMove (_base vectorAdd [_moveTo select 0, _moveTo select 1, 0]);
			} forEach _cases;
		};
		{
			_x params ["_leader", "_members", "_enemy"];
			if (_playerCase) then { (_members + [_leader, _enemy]) call BCB_sampleTrialTargets; };
			private _st = _stats select _forEachIndex;
			private _seen = _st select 0;
			{
				private _unit = _x;
				{
					private _entry = [_unit, _x];
					if ((_seen findIf { _x isEqualTo _entry }) < 0) then {
						_seen pushBack _entry;
						_x params ["_when", "_activity", "_phase"];
						if (_activity == "cover" && { _phase == "moving" } && { _when >= _t0 }) then { _st set [1, (_st select 1) + 1]; };
					};
				} forEach (_unit getVariable ["bcombat_owner_log", []]);
				if (_elapsed >= 10 && { _elapsed < _holdEnd }) then {
					_st set [2, (_st select 2) + ([0, 1] select ([_unit, _enemy] call BCB_isExposed))];
					_st set [3, (_st select 3) + 1];
				};
			} forEach _members;
			private _from = _st select 6;
			if (_ordered && { (_st select 7) < 0 } && { _from isNotEqualTo [] }) then {
				// findIf inherits the outer trial index. Pair each member with its own position at the order.
				private _allMoved = true;
				{
					if (_x distance2D (_from select _forEachIndex) < 3) exitWith { _allMoved = false; };
				} forEach _members;
				if (_allMoved) then {
					_st set [7, _elapsed - _moveAt];
				};
			};
		} forEach _cases;
		sleep 0.1;
	};

	{
		_x params ["_leader", "_members", "_enemy", "_walls", "_base"];
		(_stats select _forEachIndex) params ["", "_coverMoves", "_exp", "_n", "_expEnd", "_startDist", "", "_tFollow"];
		private _distLeader = 0;
		{ _distLeader = _distLeader + (_x distance2D _leader); } forEach _members;
		private _pairs = [
			["exposedHold", (_exp / (_n max 1)) toFixed 2],
			["exposedEnd", _expEnd],
			["coverMoves", _coverMoves],
			["startDist", _startDist toFixed 1],
			["tFollow", ["na", _tFollow toFixed 1] select (_tFollow >= 0)],
			["endDistLeader", (_distLeader / 3) toFixed 1],
			["leaderMoved", (_leader distance2D _base) toFixed 1]
		];
		if (_playerCase) then {
			_pairs pushBack ["aiOnly", { _x getVariable ["BCB_aiOnly", false] } count _members];
			private _entries = (_stats select _forEachIndex) select 0;
			_pairs pushBack ["haltHolds", { ((_x select 1) select [1, 3]) isEqualTo ["cover", "holding", "halt"] } count _entries];
			_pairs pushBack ["claimsEnd", { [_x, "move"] call bcombat_fnc_owner_holds } count _members];
		};
		[_name, _forEachIndex, _pairs] call BCB_emit;

		[_members + [_leader, _enemy]] call BCT_cleanup;
		{ deleteVehicle _x; } forEach _walls;
	} forEach _cases;
	if (_playerCase) then {
		bcombat_fnc_is_player_led = BCB_originalPlayerLed;
		bcombat_fnc_try_combat_actions = BCB_originalCombatActions;
		BCB_originalPlayerLed = nil;
		BCB_originalCombatActions = nil;
		bcombat_allow_player_group_halt_cover = _savedPlayerHalt;
		[_name] call BCB_endIsolationCheck;
	};
	sleep 0.5;
} forEach _scenarios;

bcombat_degradation_distance = _savedDetail;
bcombat_player_positions_until = -1;
