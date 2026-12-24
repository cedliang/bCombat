// The end of a cover hold must not wipe a mission's order (bcombat_fnc_task_rejoin).
// Under an engine ATTACK a personal doMove is buried: it neither shows in currentCommand nor moves him until the ATTACK
// ends, and no CommandChanged tells of it. The hold's doFollow would clear it. So the hand-back has to ask what the ATTACK
// covers, and give no command over an order that is not bCombat's.
// Ten squads, one case each, with up to two soldiers. Each soldier in an engine ATTACK gets a cover hold, a mission's
// doMove 45 m off, and then the hold ends. Afterwards the enemy dies, which ends the ATTACK and shows what is left.
//   cap, reassessment, initiative, grenade, leader: the hold's deadline, the wake-up of the first reassessment, the
//       initiative layer's own decision, a grenade beside him, and a leader far off. The order must be his command, and
//       he must walk to it.
//   pause: no hold but an overwatch pause of the fire task, which ends with a doFollow of its own
//       (bcombat_fnc_stop_clear). The order must outlast it too. The test interrupts the ATTACK right after it: nothing of
//       bCombat's does so here, and an order that an ATTACK covers is often lost by the engine itself when the target dies.
//   own: the doMove below the ATTACK is bCombat's own, from the same cover move. It is no order to keep: the ordinary
//       doFollow, and he does not run on.
//   none: no order. The hold ends with the ordinary doFollow and he does not stay in bCombat's STOP.
//   player, waypoint: a player's squad, whose ATTACK may be the player's Engage, and a squad on a HOLD waypoint. There
//       the ATTACK must not be interrupted, and the hand-back stays the ordinary one.

private _savedDetail = bcombat_degradation_distance;
private _savedDanger = bcombat_danger_max_distance;
private _savedSides = +bcombat_allowed_sides;
private _savedHop = bcombat_allow_direct_hop;
private _savedSmoke = bcombat_allow_smoke_grenades;
private _savedHalt = bcombat_allow_halt_cover;
private _savedInitiative = bcombat_allow_initiative;
private _savedMode = bcombat_cover_mode;
private _savedPlayerCover = bcombat_allow_player_group_cover;
private _origPlayerLed = bcombat_fnc_is_player_led;
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allowed_sides = [west];
bcombat_allow_direct_hop = false;
bcombat_allow_smoke_grenades = false;
bcombat_allow_halt_cover = false;
bcombat_allow_initiative = false;
bcombat_cover_mode = 1;
bcombat_allow_player_group_cover = true;
// The harness has no player.
bcombat_fnc_is_player_led = { params [["_u", objNull]]; !isNull _u && { (group _u) getVariable ["BCT_playerLed", false] } };

private _cleanup = [];
private _slots = [];
// Where the lanes stand. An ATTACK and enemies who die can leave the engine's side memory on a place, which bends
// routes up to about 600 m round it (docs/research/used_ground.md). The band from y 250 to 1000 is test_attack_codex's.
// The lanes keep over 750 m from the other tests that need Arma's attack order. No place inside the map is 750 m from
// every other test: cap, reassessment, initiative, grenade, leader and own were put where the most room was left,
// about 400 to 600 m from the nearest, and about 1 km or more from each other and from this test's other lanes.
// Check the map before moving one.
{
	_x params ["_case", "_base"];
	private _grp = createGroup [west, true];
	for "_i" from 0 to 3 do {
		private _u = _grp createUnit ["B_Soldier_F", _base vectorAdd [_i * 4, 0, 0], [], 0, "NONE"];
		_u allowDamage false;
		_u allowFleeing 0;
		_u setDir 0;
		_cleanup pushBack _u;
	};
	(leader _grp) disableAI "PATH";
	_grp setBehaviour "COMBAT";
	_grp setCombatMode "RED";
	if (_case == "player") then { _grp setVariable ["BCT_playerLed", true]; };
	if (_case == "waypoint") then {
		private _wp = _grp addWaypoint [_base, 0];
		_wp setWaypointType "HOLD";
	};
	private _enemy = [east, _base vectorAdd [4, 90, 0]] call BCT_spawnUnit;
	_enemy disableAI "FIREWEAPON";
	_enemy disableAI "MOVE";
	_enemy setUnitPos "UP";
	_enemy allowDamage false;
	_cleanup append [_enemy, group _enemy, _grp];
	_slots pushBack createHashMapFromArray [["case", _x select 0], ["grp", _grp], ["enemy", _enemy], ["base", _base]];
} forEach [
	["cap", [400, 2850, 0]], ["reassessment", [7350, 6300, 0]], ["initiative", [400, 7100, 0]], ["grenade", [6500, 1700, 0]],
	["leader", [6750, 7800, 0]], ["none", [500, 3950, 0]], ["player", [7750, 3500, 0]], ["waypoint", [7750, 2000, 0]],
	["pause", [300, 6030, 0]], ["own", [5800, 3950, 0]]
];
{
	private _enemy = _x get "enemy";
	{ [_x, 8] call BCT_waitUnitInit; _x reveal [_enemy, 4]; } forEach units (_x get "grp");
} forEach _slots;

BCT_handbackSoldier = {
	params ["_u", "_slot", "_index", "_row"];
	private _case = _slot get "case";
	private _enemy = _slot get "enemy";
	private _leader = leader _u;
	private _goal = (getPosATL _u) vectorAdd [-40, -20 - 6 * _index, 0];
	_goal set [2, 0];
	_row set ["goal", _goal];
	_u setVariable ["bcombat_owner_log", []];
	private _hold = [];
	if (_case in ["pause", "own"]) then {
		// As task_fire_engage does, never over a pause that already stands: the second snapshot would keep its speed of 0.
		if (_case == "pause") then {
			private _set = false;
			[{
				isNil {
					if (isNil { _u getVariable "bcombat_stop_ai_state" } && { !([_u] call bcombat_fnc_has_task) }) then {
						[_u, "bcombat_stop_ai_state", ["TARGET"], true, 0] call bcombat_fnc_save_ai_state;
						_u forceSpeed 0;
						_u setVariable ["bcombat_stop_overwatch", true];
						_set = true;
					};
				};
				_set
			}, 20, 0.05] call BCT_waitUntil;
		};
	} else {
		isNil {
			private _p = getPosATL _u;
			[_u, _leader, _p, []] call bcombat_fnc_cover_claim_move;
			[_u, _p, "STOP"] call bcombat_fnc_owner_move_order;
			[_u, time + 60, time + 60, 60, _enemy] call bcombat_fnc_cover_hold_begin;
		};
		_hold = [_u] call bcombat_fnc_cover_hold;
	};
	sleep 0.5;
	// The doStop can end the ATTACK for a moment. Give the order while it stands.
	private _under = false;
	[{
		isNil {
			if ([_u] call bcombat_fnc_in_engine_attack) then {
				_under = true;
				if (_case == "own") then {
					[_u, _leader, _goal, []] call bcombat_fnc_cover_claim_move;
					[_u, _goal] call bcombat_fnc_cover_issue_move;
					[_u, _goal, "MOVE"] call bcombat_fnc_owner_move_order;
					// Now and then a doMove ends the ATTACK at once, and nothing lies under it: hand back and try again.
					if !([_u] call bcombat_fnc_in_engine_attack) then {
						_under = false;
						[_u, true] call bcombat_fnc_task_rejoin;
						_u setVariable ["bcombat_owner_log", []];
					};
				};
				if !(_case in ["none", "own"]) then { _u doMove _goal; };
			};
		};
		_under || { !(_case in ["pause", "own"]) && { !([_u, "move"] call bcombat_fnc_owner_holds) } }
	}, 12, 0.05] call BCT_waitUntil;
	_row set ["under", _under];
	if (!_under) exitWith {};
	// bCombat's maintenance would soon hand back a claim that has neither a hold nor a task.
	if (_case != "own") then { sleep 0.5; };
	private _last = currentCommand _u;
	switch (_case) do {
		case "reassessment": {
			isNil {
				_last = currentCommand _u;
				_hold set [4, time - 1];
				private _review = [[], "recover"];
				(([_u] call bcombat_fnc_owner_record) get "cover") set ["review", _review];
				[_u, _review] call bcombat_fnc_cover_expire;
			};
		};
		case "initiative"; case "own": { isNil { _last = currentCommand _u; [_u, true] call bcombat_fnc_task_rejoin; }; };
		case "grenade": {
			private _grenade = createVehicle ["Land_HelipadEmpty_F", getPosATL _u, [], 0, "CAN_COLLIDE"];
			isNil { _last = currentCommand _u; [_u, _grenade, _enemy, 3] call bcombat_fnc_grenade_evade; };
			sleep 0.5;
			deleteVehicle _grenade;
		};
		case "pause": {
			isNil {
				_last = currentCommand _u;
				_row set ["paused", _u getVariable ["bcombat_stop_overwatch", false]];
				[_u] call bcombat_fnc_stop_clear;
				[_u] call bcombat_fnc_attack_pulse;
			};
		};
		case "leader": { if (_index == 0) then { _leader setPosATL ((_slot get "base") vectorAdd [-100, 20, 0]); }; };
		default { _hold set [4, time - 1]; };
	};
	// A fire task he is in runs on past the cap: one took 10 s.
	private _released = [{
		if ([_u, "move"] call bcombat_fnc_owner_holds) then { _last = currentCommand _u; false } else { true }
	}, 30, 0] call BCT_waitUntil;
	_row set ["released", _released];
	_row set ["before", _last];
	_row set ["after", currentCommand _u];
};

BCT_handbackLane = {
	params ["_slot"];
	private _grp = _slot get "grp";
	private _enemy = _slot get "enemy";
	private _found = [];
	private _by = time + 25;
	[{
		_found = (units _grp) select { _x != leader _grp && { [_x] call bcombat_fnc_in_engine_attack } };
		count _found >= 2 || { count _found >= 1 && { time > _by - 12 } }
	}, 25, 0.1] call BCT_waitUntil;
	private _rows = (_found select [0, 2]) apply { createHashMapFromArray [["unit", _x]] };
	_slot set ["rows", _rows];
	private _scripts = [];
	{ _scripts pushBack ([_x get "unit", _slot, _forEachIndex, _x] spawn BCT_handbackSoldier); } forEach _rows;
	waitUntil { sleep 0.1; _scripts findIf { !scriptDone _x } < 0 };
	// The target dies: the ATTACK ends and what it covered shows.
	_enemy allowDamage true;
	_enemy setDamage 1;
	private _until = time + 40;
	waitUntil {
		sleep 0.1;
		{
			private _u = _x get "unit";
			private _goal = _x get "goal";
			if (currentCommand _u == "MOVE" && { ((expectedDestination _u) param [0, [0,0,0]]) distance2D _goal < 2 }) then { _x set ["shown", true]; };
			if (currentCommand _u != "STOP" && { !([_u] call bcombat_fnc_in_engine_attack) }) then { _x set ["free", true]; };
			// The nearest he came: once there he goes back to his formation.
			_x set ["left", (_x getOrDefault ["left", 1e6]) min (_u distance2D _goal)];
			private _trace = _x getOrDefault ["trace", [], true];
			private _now = [currentCommand _u, [_u] call bcombat_fnc_task_get_name, getForcedSpeed _u, _u checkAIFeature "PATH" && { _u checkAIFeature "MOVE" }];
			if (_trace isEqualTo [] || { (_trace select -1) select 1 isNotEqualTo _now }) then { _trace pushBack [time toFixed 1, _now, (_u distance2D _goal) toFixed 1]; };
		} forEach _rows;
		time > _until || {
			if (_slot get "case" in ["none", "own", "player", "waypoint"]) then { _rows findIf { !("free" in _x) } < 0 } else { _rows findIf { (_x get "left") > 5 } < 0 }
		}
	};
	{
		_x set ["last", currentCommand (_x get "unit")];
		_x set ["log", [_x get "unit"] call BCT_ownerEntries];
	} forEach _rows;
};

private _lanes = _slots apply { [_x] spawn BCT_handbackLane };
waitUntil { sleep 0.25; _lanes findIf { !scriptDone _x } < 0 };
BCT_handbackLane = nil;
BCT_handbackSoldier = nil;
bcombat_fnc_is_player_led = _origPlayerLed;
bcombat_allow_player_group_cover = _savedPlayerCover;

{
	private _case = _x get "case";
	private _rows = (_x getOrDefault ["rows", []]) select { _x getOrDefault ["under", false] };
	[_rows isNotEqualTo [], format ["%1: a soldier should get his order under an engine ATTACK (squad %2)", _case,
		(units (_x get "grp")) apply { [currentCommand _x, behaviour _x] }]] call BCT_assertTrue;
	{
		private _log = _x get "log";
		private _state = format ["%1, soldier %2: before/after the release %3/%4, nearest %5 m, last command %6, log=%7, seconds/[command, task, forced speed, free to move]/metres left after it=%8", _case, _forEachIndex,
			_x get "before", _x get "after", (_x get "left") toFixed 1, _x get "last", _log, _x get "trace"];
		private _release = _log select { (_x select 1) == "cover" && { (_x select 2) == "released" } };
		private _pulsed = _log findIf { (_x select 1) == "attack" && { (_x select 2) in ["interrupted", "yielded"] } } >= 0;
		diag_log format ["[BCOMBAT_TEST] INFO hand-back %1", _state];
		if (_case == "pause") then {
			[_x getOrDefault ["paused", false], format ["The overwatch pause should stand until the test ends it (%1)", _state]] call BCT_assertTrue;
		} else {
			[_x get "released" && { count _release > 0 }, format ["The hold should end (%1)", _state]] call BCT_assertTrue;
		};
		if (_case in ["none", "own", "player", "waypoint"]) then {
			[((_release param [0, ["", "", "", "", ""]]) select 4) find "doFollow" == 0, format ["The ordinary hand-back should be given (%1)", _state]] call BCT_assertTrue;
			[_x getOrDefault ["free", false] && { (_x get "last") != "STOP" }, format ["He must not be left in bCombat's STOP (%1)", _state]] call BCT_assertTrue;
			if (_case == "own") then {
				[_log findIf { (_x select 1) == "attack" && { (_x select 2) == "interrupted" } && { (_x select 4) == "MOVE" } } >= 0, format ["bCombat's own doMove should lie under the ATTACK (%1)", _state]] call BCT_assertTrue;
				[_x getOrDefault ["shown", false], format ["He must not run on with bCombat's own doMove (%1)", _state]] call BCT_assertFalse;
			};
			if (_case in ["player", "waypoint"]) then { [_pulsed, format ["The ATTACK must not be interrupted here (%1)", _state]] call BCT_assertFalse; };
		} else {
			[_x getOrDefault ["shown", false], format ["The mission's order must be his command once the ATTACK is over (%1)", _state]] call BCT_assertTrue;
			[(_x get "left") <= 5, format ["He must walk to where the mission sent him (%1)", _state]] call BCT_assertTrue;
		};
	} forEach _rows;
} forEach _slots;

[_cleanup] call BCT_cleanup;
bcombat_cover_mode = _savedMode;
bcombat_allow_initiative = _savedInitiative;
bcombat_allow_halt_cover = _savedHalt;
bcombat_allow_smoke_grenades = _savedSmoke;
bcombat_allow_direct_hop = _savedHop;
bcombat_allowed_sides = _savedSides;
bcombat_danger_max_distance = _savedDanger;
bcombat_degradation_distance = _savedDetail;
bcombat_player_positions_until = -1;
