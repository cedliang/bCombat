// Cover moves coexist with an engine ATTACK (lib/task.sqf bcombat_fnc_cover_travel).
// Under an ATTACK the engine buries doMove without moving the soldier, so the cover move runs as a moveTo, and the
// ATTACK is no order that replaces it.
// K1 and K2 run in nine squads side by side. One soldier's moveTo under an ATTACK is no promise. The ATTACK has a point
// of its own beyond the enemy, and its plan takes about a quarter of these legs over within a second. bCombat gives the
// moveTo again at once. Before it did, a fifth of these soldiers never arrived. That was no rate for fights, where it
// happened to about 1% of cover moves (docs/research/cover_under_attack.md).
//   K1: a RED subordinate in ATTACK, sent to a spot 16 m off (no hop), walks toward it by moveTo, is not abandoned as
//       "order replaced", and gives TARGET/AUTOTARGET back; a hold's hand-back (doFollow) leaves no STOP. Six of the
//       nine arrive; the others say why they gave up.
//   K2: preempting such a moveTo mid-run stops the soldier short of the spot, ends the cover move, and he does not
//       come back to the spot in the next 14 s: the ATTACK must not walk the abandoned leg after the stop.
//       K2o: an order a mission gave meanwhile, hidden under the ATTACK, is left to him.
//       K2p: in a player's squad the ATTACK may be the player's Engage and is not interrupted.
//   K3: halt cover takes a standing ATTACK subordinate to cover near where it stands, in a squad whose
//       leader stands in an engine ATTACK too (a stalled attack halts the squad).
//   K4: in a player's squad, where the ATTACK may be the player's Engage order, cover still goes first: the cover move
//       runs as a moveTo and the ATTACK is still the soldier's command after it (the harness has no player:
//       is_player_led is stubbed for the squad).
//   K5: a moveTo that runs out of time under the ATTACK keeps its spot blacklisted and may retry after 2 s.
//   K6: a moveTo the ATTACK drags away from the spot (stood in for by a forced classifier result) is given
//       up at once as "dragged off by the attack", long before its deadline; unlike K5 its spot is not blacklisted
//       (the drag is no fault of the spot), the retry opens as in K5 and the cover move is over.

private _savedDetail = bcombat_degradation_distance;
private _savedDanger = bcombat_danger_max_distance;
private _savedSides = +bcombat_allowed_sides;
private _savedHop = bcombat_allow_driven_movement;
private _savedSmoke = bcombat_allow_smoke_grenades;
private _savedHalt = bcombat_allow_halt_cover;
private _savedInitiative = bcombat_allow_initiative;
private _savedMode = bcombat_cover_mode;
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allowed_sides = [west];
bcombat_allow_smoke_grenades = false;
// Exercise the engine fallback even on the short halt move. Hop guards cover the direct route under ATTACK.
bcombat_allow_driven_movement = false;
bcombat_allow_initiative = false;
bcombat_allow_halt_cover = false;
bcombat_cover_mode = 1;

private _cleanup = [];
private _logHas = {
	params ["_u", "_phase", ["_outcome", ""], ["_reasonPart", ""]];
	(([_u] call BCT_ownerEntries) findIf {
		(_x select 2) == _phase && { _outcome == "" || { (_x select 4) == _outcome } } && { _reasonPart == "" || { _reasonPart in (_x select 5) } }
	}) >= 0
};
// A RED squad of four (leader pinned, so the squad stands, in its own engine ATTACK) and a harmless, invulnerable enemy 90 m north.
private _mkFight = {
	params ["_base", ["_enemyDist", 90]];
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
	private _e = [east, _base vectorAdd [4, _enemyDist, 0]] call BCT_spawnUnit;
	_e allowDamage false;
	_e disableAI "FIREWEAPON";
	_e disableAI "MOVE";
	_e setUnitPos "UP";
	_cleanup append [_e, group _e];
	_cleanup pushBack _grp;
	[_grp, _e]
};
private _waitAttackers = {
	params ["_grp", "_n", "_secs"];
	private _found = [];
	[{
		_found = (units _grp) select { _x != leader _grp && { [_x] call bcombat_fnc_in_engine_attack } };
		count _found >= _n
	}, _secs, 0.1] call BCT_waitUntil;
	_found
};
private _restored = {
	params ["_u"];
	_u checkAIFeature "TARGET" && { _u checkAIFeature "AUTOTARGET" } && { _u checkAIFeature "MOVE" } && { _u checkAIFeature "PATH" }
		&& { isNil { _u getVariable "bcombat_task_ai_state" } }
};

// The engine keeps state tied to a place after a fight there. On ground where earlier tests of its shard fought
// it left subordinates out of the ATTACK this test needs (docs/research/suite_reliability.md). The two fights of K3 to
// K6 and the retry soldier therefore stand near the west edge, at least 340 m from any other test's soldiers.
private _kBase = [350, 1750, 0];
private _hBase = _kBase vectorAdd [400, 0, 0];
([_kBase] call _mkFight) params ["_kGrp", "_kEnemy"];
([_hBase, 120] call _mkFight) params ["_hGrp", "_hEnemy"];
{ [_x, 8] call BCT_waitUnitInit; } forEach (units _kGrp + units _hGrp);
{ _x reveal [_kEnemy, 4]; } forEach units _kGrp;
{ _x reveal [_hEnemy, 4]; } forEach units _hGrp;

// Deterministic movement samples separate transient divergence from a sustained takeover.
private _goal = [111, 111, 0];
private _objective = [165, 150, 0];
private _leg = [0, 0, 10, false, -1, 0, 10];
private _action = "";
private _sample = {
	params ["_t", "_dist", "_ep", "_want", "_case", ["_active", true], ["_at", []]];
	if (_at isEqualTo []) then { _at = _goal vectorAdd [_dist,0,0]; };
	([_leg, _t, _dist, _goal, _objective, _ep, _active, 5, _at] call bcombat_fnc_cover_leg_sample) params ["_next", "_lost", "_recommendation"];
	_action = _recommendation;
	_leg = _next;
	[_lost, _want, "Leg classification " + _case] call BCT_assertEqual;
};
[2.2, 16, _objective, false, "stale startup"] call _sample;
[3.3, 18, _objective, false, "never matched"] call _sample;
[3.5, 17, _goal, false, "entrance detour"] call _sample;
[4.1, 18, _objective, false, "first divergence"] call _sample;
[4.3, 19, [], false, "absent plan"] call _sample;
[5.5, 19, [120, 130, 0], false, "intermediate point"] call _sample;
[6.0, 20, _objective, false, "unrelated command", false] call _sample;
[6.2, 20, _objective, false, "transient replacement"] call _sample;
[6.7, 18, _objective, false, "recovering"] call _sample;
[7.3, 19, _objective, false, "not yet sustained after recovery"] call _sample;
[7.8, 21, _objective, true, "sustained takeover"] call _sample;
_leg set [1, 8];
_leg set [4, -1];
[9.8, 24, _objective, false, "reissue grace"] call _sample;

_leg = [0,0,10,false,-1,0,10];
[1,10,_goal,false,"initial match"] call _sample;
[2,10,_objective,false,"replacement begins"] call _sample;
[3,14,_objective,false,"jogging away"] call _sample;
[_action,"wait","Do not reissue just before crossing five metres"] call BCT_assertEqual;
[3.1,13.99,_objective,false,"animation wobble"] call _sample;
[3.4,15.1,_objective,true,"wobble is not recovery"] call _sample;

{
	_objective = _x;
	_leg = [0,0,10,false,-1,0,10];
	[1,10,_goal,false,"prior match before replan"] call _sample;
	[2,16,_goal,false,"legitimate detour"] call _sample;
	[3,16,[150,110,0],false,"a new plan inherits no distance loss"] call _sample;
	[4,20,[152,110,0],false,"give a replan longer to settle"] call _sample;
	[_action,"wait","Observe a new destination before repeating the move"] call BCT_assertEqual;
	[5.1,22,[157,110,0],true,"sustained new plan carries the soldier away"] call _sample;
} forEach [[165,150,0],_goal,[0,0,0],[]];
_leg = [0,0,10,true,-1,0,10];
[2,10,[150,110,0],false,"stationary replacement"] call _sample;
[3.1,10,[150,110,0],false,"stationary mismatch cannot prove drag"] call _sample;
[_action,"reissue","A stationary mismatch still permits bounded reissue"] call BCT_assertEqual;

// Exercise the controller gate as well as the classifier. An accepted but
// replaced plan used to get the full stationary startup delay a second time.
[[_action,_leg,3.1,0,10] call bcombat_fnc_cover_reissue_due,"Retry the replacement before 9.5 s"] call BCT_assertTrue;
[["wait",_leg,12,0,10] call bcombat_fnc_cover_reissue_due,"Never interrupt an observation window"] call BCT_assertFalse;
[3.2,10,_goal,false,"accepted stationary plan"] call _sample;
[[_action,_leg,9.4,0,10] call bcombat_fnc_cover_reissue_due,"Give a matching plan time to start"] call BCT_assertFalse;
[[_action,_leg,9.5,0,10] call bcombat_fnc_cover_reissue_due,"Recover a stationary stall after startup"] call BCT_assertTrue;
[[_action,_leg,10,8,10] call bcombat_fnc_cover_reissue_due,"A recent step prevents a stall retry"] call BCT_assertFalse;
_leg set [1,9.5];
[[_action,_leg,10,0,10] call bcombat_fnc_cover_reissue_due,"A recent issue prevents a stall retry"] call BCT_assertFalse;

// Live wall trace. The plan changed to the point the soldier had just passed.
// Five metres lost while moving farther from both goals is not a takeover.
_goal = [1206,5000,0];
_objective = [700.8,5160.2,0];
_leg = [0,0,6.2,false,-1,0,6.2];
[1,6.2,_goal,false,"wall plan accepted",true,[1200.2,5002.27,0]] call _sample;
[2.8,8.6,[1200.48,5006.62,0],false,"corner",true,[1200.48,5006.62,0]] call _sample;
[5.1,13.7,[1200.48,5006.62,0],false,"corner behind soldier",true,[1200.5,5012.59,0]] call _sample;

// ============================================================================
// K1, K2: cover moves under ATTACK, nine squads side by side
// ============================================================================
// Along the south edge, where no other test has soldiers within 250 m, and 800 m apart.
BCT_attackLogHas = _logHas;
BCT_attackWait = _waitAttackers;
BCT_attackRestored = _restored;
BCT_attackLane = {
	params ["_slot"];
	private _logHas = BCT_attackLogHas;
	private _grp = _slot get "grp";
	private _enemy = _slot get "enemy";
	private _found = [_grp, 2, 25] call BCT_attackWait;
	_slot set ["attackers", count _found];
	// Command, behaviour, mode, knowledge of the enemy, assigned target and speed of each soldier.
	_slot set ["squad", (units _grp) apply {
		[currentCommand _x, behaviour _x, unitCombatMode _x, (_x knowsAbout _enemy) toFixed 1, assignedTarget _x == _enemy, (vectorMagnitude velocity _x) toFixed 1]
	}];
	if (count _found < 2) exitWith {};
	_found params ["_k1", "_k2"];
	private _send = {
		params ["_u", "_offset"];
		private _dest = (getPosATL _u) vectorAdd [_offset, -2, 0];
		_dest set [2, 0];
		_u setVariable ["bcombat_owner_log", []];
		private _started = [_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_dest, objNull, 2, createHashMap], _enemy, "request"]] call bcombat_fnc_task_set;
		[_started, _dest]
	};

	// --- K1 ---
	([_k1, -16] call _send) params ["_started", "_dest"];
	_slot set ["k1started", _started];
	_slot set ["k1at", time toFixed 1];
	_slot set ["k1moveTo", [{ [_k1, "moving", "moveTo"] call _logHas }, 3, 0.05] call BCT_waitUntil];
	private _trace = [];
	private _gaps = [];
	private _done = [{
		// The dev overlay must mark the cover spot for the whole move (seen in a playtest, December 2026).
		if ([_k1] call bcombat_fnc_cover_moving) then {
			private _mi = ([_k1] call bcombat_fnc_debug_unit_sample) param [2, []];
			if !(_mi isEqualType [] && { (_mi param [1, ""]) in ["cover", "cover moveTo", "hop", "direct route"] }) then { _gaps pushBack [time toFixed 1, _mi]; };
		};
		(expectedDestination _k1) params [["_ep", []], ["_em", ""]];
		if (count _trace < 60) then { _trace pushBack format ["%1:%2/%3/%4/v%5/c%6f%7/%8", time toFixed 1, currentCommand _k1, _em, (if (_ep isEqualType [] && { count _ep >= 2 }) then { _ep distance2D _dest } else { -1 }) toFixed 1, (vectorMagnitude velocity _k1) toFixed 1, moveToCompleted _k1, moveToFailed _k1, (_k1 distance2D _dest) toFixed 1]; };
		!([_k1] call bcombat_fnc_has_task)
	}, 30, 0.5] call BCT_waitUntil;
	_slot set ["k1done", _done];
	_slot set ["k1trace", _trace];
	_slot set ["k1gaps", _gaps];
	_slot set ["k1left", (_k1 distance2D _dest) toFixed 1];
	_slot set ["k1arrived", _done && { [_k1, "holding"] call _logHas || { [_k1, "arrived"] call _logHas } }];
	_slot set ["k1gaveUp", ["timed out", "dragged off by the attack", "moveTo fell short"] findIf { [_k1, "abandoned", "", _x] call _logHas } >= 0];
	_slot set ["k1restored", [_k1] call BCT_attackRestored];
	// The hold ends (its deadlines moved into the past); the hand-back clears the buried STOP and the ATTACK goes on.
	if (([_k1] call bcombat_fnc_cover_hold) isNotEqualTo []) then {
		[_k1, time - 1, time - 1] call bcombat_fnc_cover_hold_begin;
		[_k1] call bcombat_fnc_task_rejoin;
	};
	_slot set ["k1released", [{ [_k1, "released"] call _logHas }, 5, 0.1] call BCT_waitUntil];
	_slot set ["k1command", currentCommand _k1];
	_slot set ["k1log", [_k1] call BCT_ownerEntries];

	// --- K2 ---
	private _case = _slot get "case";
	if !([_k2] call bcombat_fnc_in_engine_attack) then { [{ [_k2] call bcombat_fnc_in_engine_attack }, 10, 0.1] call BCT_waitUntil; };
	if (_case == "player") then { BCT_attackPlayerGrp = _grp; };
	([_k2, 16] call _send) params ["_started", "_dest"];
	_slot set ["k2started", _started];
	// Preempt while most of the way is still ahead, so that a moveTo running on would plainly reach the spot.
	// Speed alone can belong to an earlier attack step before moveTo starts. Test a real mid-run interruption.
	// The two guard cases read only what the preemption itself does, so they need no running soldier.
	private _running = [{
		private _distance = _k2 distance2D _dest;
		_distance >= 9 && { _distance < 17 } && { [_k2, "moving", "moveTo"] call _logHas }
			&& { ((expectedDestination _k2) param [0, [0,0,0]]) distance2D _dest <= 2.5 }
			&& { _case != "" || { _distance < 15 && { ((velocity _k2) vectorDotProduct (_dest vectorDiff getPosATL _k2)) > 1.5 * _distance } } }
	}, 16, 0.05] call BCT_waitUntil;
	_slot set ["k2running", _running];
	if (!_running) exitWith { _slot set ["k2log", [_k2] call BCT_ownerEntries]; };
	private _mode = unitCombatMode _k2;
	private _at = [time, _k2 distance2D _dest, (velocity _k2) vectorDotProduct (vectorNormalized (_dest vectorDiff getPosATL _k2)), animationState _k2];
	private _order = (getPosATL _k2) vectorAdd [-25, 0, 0];
	isNil {
		if (_case == "order") then { _k2 doMove _order; };
		_slot set ["k2before", [currentCommand _k2, moveToCompleted _k2, [_k2, "move"] call bcombat_fnc_owner_holds, [_k2] call bcombat_fnc_can_reposition]];
		[_k2] call bcombat_fnc_task_clear;
		_slot set ["k2after", [currentCommand _k2, unitCombatMode _k2 == _mode, [_k2, "move"] call bcombat_fnc_owner_holds]];
	};
	// Resumed movement can follow doStop immediately. Require a stop or a turn away from the old goal.
	private _stopped = [{
		vectorMagnitude (velocity _k2) < 0.5 || { (velocity _k2) vectorDotProduct (_dest vectorDiff getPosATL _k2) <= 0 }
	}, 3, 0.05] call BCT_waitUntil;
	private _left = _k2 distance2D _dest;
	_slot set ["k2stop", [_stopped && { _left > 6 }, format ["%1 m left; preempted %2 m out at %3 m/s in %4, stopped %5 s later, cmd=%6 anim=%7",
		_left toFixed 1, (_at select 1) toFixed 1, (_at select 2) toFixed 1, _at select 3, (time - (_at select 0)) toFixed 2, currentCommand _k2, animationState _k2]]];
	// A fire task may take the soldier at once and hold TARGET/AUTOTARGET of its own; the cover move's are back.
	_slot set ["k2over", !([_k2] call bcombat_fnc_cover_moving) && { _k2 checkAIFeature "MOVE" } && { _k2 checkAIFeature "PATH" }
		&& { ((_k2 getVariable ["bcombat_task", []]) param [1, ""]) != "bcombat_fnc_task_move_to_cover" }];
	// The ATTACK has him again and may send him anywhere but on to the spot he was called off. Without
	// bcombat_fnc_cover_end_leg he stands and sets off for it again 3.7 to 7.9 s later: 84 of 106 soldiers came within
	// 4 m of it in 14 s (docs/plans/cover_leg_end.md). With it none of 102 came within 7 m, though the attack itself
	// takes some of them a few metres that way. A window of 6 s missed half of those who go on.
	private _nearest = _k2 distance2D _dest;
	private _path = [];
	private _next = 0;
	private _until = time + 14;
	while { time < _until } do {
		_nearest = _nearest min (_k2 distance2D _dest);
		if (time >= _next) then {
			_next = time + 1;
			private _plan = (expectedDestination _k2) param [0, []];
			_path pushBack [(time - (_at select 0)) toFixed 1, currentCommand _k2, (_k2 distance2D _dest) toFixed 1,
				if (_plan isEqualTo []) then { -1 } else { (_plan distance2D _dest) toFixed 1 }];
		};
		sleep 0.1;
	};
	_slot set ["k2nearest", _nearest];
	_slot set ["k2from", _at select 1];
	_slot set ["k2path", _path];
	_slot set ["k2log", [_k2] call BCT_ownerEntries];
};

private _origPlayerLed = bcombat_fnc_is_player_led;
private _savedPlayerCover = bcombat_allow_player_group_cover;
BCT_attackPlayerGrp = grpNull;
bcombat_fnc_is_player_led = { params [["_u", objNull]]; !isNull _u && { group _u == BCT_attackPlayerGrp } };
bcombat_allow_player_group_cover = true;
private _slots = [];
{
	([[1500 + 800 * _forEachIndex, 60, 0]] call _mkFight) params ["_grp", "_enemy"];
	_slots pushBack createHashMapFromArray [["case", _x], ["grp", _grp], ["enemy", _enemy]];
} forEach ["", "", "", "", "", "", "", "order", "player"];
{
	private _enemy = _x get "enemy";
	{ [_x, 8] call BCT_waitUnitInit; _x reveal [_enemy, 4]; } forEach units (_x get "grp");
} forEach _slots;
private _lanes = _slots apply { [_x] spawn BCT_attackLane };
waitUntil { sleep 0.25; _lanes findIf { !scriptDone _x } < 0 };
BCT_attackPlayerGrp = nil;
bcombat_fnc_is_player_led = _origPlayerLed;
bcombat_allow_player_group_cover = _savedPlayerCover;

private _taken = _slots select { (_x getOrDefault ["attackers", 0]) >= 2 };
[count _taken >= 7, format ["K: the RED subordinates should take an engine ATTACK in at least 7 of 9 squads (%1: %2)", count _taken,
	(_slots - _taken) apply { _x getOrDefault ["squad", []] }]] call BCT_assertTrue;
private _late = [];
{
	private _slot = _x;
	private _lane = format ["squad %1", _slots find _slot];
	private _log = _slot getOrDefault ["k1log", []];
	[_slot getOrDefault ["k1started", false], format ["K1 the cover task should start (%1)", _lane]] call BCT_assertTrue;
	[_slot getOrDefault ["k1moveTo", false], format ["K1 the move should run as a moveTo (%1, log=%2)", _lane, _log]] call BCT_assertTrue;
	if !(_slot getOrDefault ["k1arrived", false]) then {
		_late pushBack [_lane, _slot getOrDefault ["k1left", "?"], _log];
		{ diag_log format ["[attack cover K1 trace] %1 %2", _lane, _x]; } forEach (_slot getOrDefault ["k1trace", []]);
		[_slot getOrDefault ["k1done", false] && { _slot getOrDefault ["k1gaveUp", false] }, format ["K1 a move that does not arrive should be given up as out of time, short or dragged off (%1, log=%2)", _lane, _log]] call BCT_assertTrue;
	};
	[(_slot getOrDefault ["k1gaps", []]) isEqualTo [], format ["K1 the overlay should mark the cover spot throughout the move (%1, gaps=%2)", _lane, _slot getOrDefault ["k1gaps", []]]] call BCT_assertTrue;
	[_log findIf { (_x select 2) == "abandoned" && { "order replaced" in (_x select 5) } } < 0, format ["K1 the ATTACK must not count as an order that replaced the move (%1, log=%2)", _lane, _log]] call BCT_assertTrue;
	[_slot getOrDefault ["k1restored", false], format ["K1 TARGET/AUTOTARGET must be back after the move (%1)", _lane]] call BCT_assertTrue;
	[_slot getOrDefault ["k1released", false], format ["K1 the move or its hold should be released (%1, cmd=%2 log=%3)", _lane, _slot getOrDefault ["k1command", ""], _log]] call BCT_assertTrue;
	[_slot getOrDefault ["k1command", "STOP"] != "STOP", format ["K1 no STOP may be left after the hand-back (%1)", _lane]] call BCT_assertTrue;
} forEach _taken;
diag_log format ["[BCOMBAT_TEST] INFO K1 %1 of %2 arrived (sent at, arrived, metres left: %3)", count _taken - count _late, count _taken,
	_taken apply { [_x getOrDefault ["k1at", ""], _x getOrDefault ["k1arrived", false], _x getOrDefault ["k1left", ""]] }];
// About 3 in a hundred do not arrive (280 of 288 did), so fewer than six of nine is not chance.
// With bcombat_cover_attack_prompt off 21 to 24 in a hundred do not. A doMove under the ATTACK instead gets none there.
[count _taken - count _late >= 6, format ["K1 at least six soldiers should arrive (%1 of %2 did; the others: %3)", count _taken - count _late, count _taken, _late]] call BCT_assertTrue;

private _ran = _taken select { _x getOrDefault ["k2running", false] };
// The engine's attack keeps some soldiers from setting off within 16 s, which is no concern of this check. Three
// runners are enough for it: without the fix four in five walk on (87 of 106 came within 6 m).
[{ (_x get "case") == "" } count _ran >= 3, format ["K2 the moveTo should get at least three soldiers running (%1 of 7, logs=%2)", { (_x get "case") == "" } count _ran, (_taken - _ran) apply { _x getOrDefault ["k2log", []] }]] call BCT_assertTrue;
{
	private _slot = _x;
	private _lane = format ["squad %1", _slots find _slot];
	private _log = _slot get "k2log";
	(_slot get "k2after") params ["_command", "_modeKept", "_held"];
	private _pulse = _log findIf { (_x select 1) == "attack" };
	[_modeKept, format ["K2 his combat mode must be back at once (%1)", _lane]] call BCT_assertTrue;
	[_slot get "k2over", format ["K2 the cover move must be over after preemption (%1)", _lane]] call BCT_assertTrue;
	if ((_slot get "case") == "order") then {
		[_command == "MOVE" && { !_held } && { _log findIf { (_x select 2) == "abandoned" && { (_x select 4) == "none" } && { (_x select 5) == "order under attack" } } >= 0 },
			format ["K2o a mission's order hidden by the ATTACK should be left to the soldier (%1, cmd=%2 claim=%3 log=%4)", _lane, _command, _held, _log]] call BCT_assertTrue;
	} else {
		[_log findIf { (_x select 2) == "abandoned" && { (_x select 4) == "doStop" } && { (_x select 5) == "interrupted" } } >= 0, format ["K2 cleanup should stop the owned moveTo (%1, log=%2, command/completed/claim/free to move before it=%3)", _lane, _log, _slot get "k2before"]] call BCT_assertTrue;
		(_slot get "k2stop") params ["_ok", "_how"];
		[_ok, format ["K2 preemption should stop the moveTo short of the spot (%1, %2)", _lane, _how]] call BCT_assertTrue;
	};
	if ((_slot get "case") == "player") then {
		[_pulse < 0, format ["K2p a player's Engage must not be interrupted (%1, log=%2)", _lane, _log]] call BCT_assertTrue;
	} else {
		[(_slot get "k2nearest") > 6, format ["K2 he must not walk on to the abandoned spot (%1, called off %2 m out, came within %3 m in 14 s, log=%4, seconds/command/left/plan error=%5)", _lane, (_slot get "k2from") toFixed 1, (_slot get "k2nearest") toFixed 1, _log, _slot get "k2path"]] call BCT_assertTrue;
	};
} forEach _ran;
{
	private _case = _x;
	[_ran findIf { (_x get "case") == _case } >= 0, format ["K2 the %1 case should get its moveTo", _case]] call BCT_assertTrue;
} forEach ["order", "player"];
diag_log format ["[BCOMBAT_TEST] INFO K2 case, metres left when called off and at the nearest: %1", _ran apply { [_x get "case", (_x get "k2from") toFixed 1, (_x get "k2nearest") toFixed 1] }];
BCT_attackLane = nil;
BCT_attackLogHas = nil;
BCT_attackWait = nil;
BCT_attackRestored = nil;

// ============================================================================
// K3: halt cover takes a standing ATTACK subordinate to cover
// ============================================================================
// Put the wall next to an already stationary attacker. A member still
// advancing to its bound could leave the wall behind before halt admission.
private _hAttackers = [];
[{
	_hAttackers = (units _hGrp) select {
		_x != leader _hGrp && { [_x] call bcombat_fnc_in_engine_attack }
			&& { vectorMagnitude velocity _x < 0.5 } && { [_x, _hEnemy] call bcombat_fnc_fresh_contact }
	};
	count _hAttackers > 0
}, 25, 0.1] call BCT_waitUntil;
[count _hAttackers >= 1, "K3 a subordinate should take an engine ATTACK"] call BCT_assertTrue;
if (count _hAttackers >= 1) then {
	private _h = _hAttackers select 0;
	// A low wall west of it, its lee within the halt leash (8 m). Two of sixteen soldiers only paused and then went on
	// with their attack by 4 or 5 m, which left the wall out of reach. The wall is then put beside him where he stands
	// next, with his search clock cleared. The search and the move are bCombat's own either way.
	private _wall = objNull;
	private _wallAt = [];
	private _walls = 0;
	private _placeWall = {
		if (_wallAt isNotEqualTo [] && { _h distance2D _wallAt < 1.5 || { vectorMagnitude velocity _h >= 0.5 } }) exitWith {};
		deleteVehicle _wall;
		_wallAt = getPosATL _h;
		_wall = createVehicle ["Land_BagFence_Long_F", _wallAt vectorAdd [-6, 3, 0], [], 0, "CAN_COLLIDE"];
		_wall setDir 0;
		_walls = _walls + 1;
		_h setVariable ["bcombat_halt_next", nil];
	};
	call _placeWall;
	_h setVariable ["bcombat_owner_log", []];
	bcombat_allow_halt_cover = true;
	private _res = "";
	// Each answer halt_try gave, with how often, to say why it never moved him.
	private _answers = createHashMap;
	private _hMoved = [{
		if ([_h] call bcombat_fnc_in_engine_attack && { !([_h] call bcombat_fnc_has_task) }) then {
			call _placeWall;
			_res = [_h, _hEnemy, false] call bcombat_fnc_halt_try;
			_answers set [str _res, (_answers getOrDefault [str _res, 0]) + 1];
		};
		_res == "move" || { [_h, "requested"] call _logHas }
	}, 25, 0.25] call BCT_waitUntil;
	_cleanup pushBack _wall;
	[_hMoved, format ["K3 halt cover should move the stalled attacker (cmd=%1 v=%2 halt=%3 ldr=%4/%5/%6 log=%7 halt_try=%8 walls=%9)", currentCommand _h, (vectorMagnitude velocity _h) toFixed 1, [_hGrp] call bcombat_fnc_group_halt_state, currentCommand leader _hGrp, unitReady leader _hGrp, (vectorMagnitude velocity leader _hGrp) toFixed 1, [_h] call BCT_ownerEntries, [(keys _answers) apply { [_x, _answers get _x] },
		// halt_try's own gates, in its order: retry clock, block, cover permission, age of the sighting.
		((_h getVariable ["bcombat_halt_next", -1]) - time) toFixed 1, [_h] call bcombat_fnc_halt_block, [_h] call bcombat_fnc_can_move_to_cover,
		((([_h targetKnowledge _hEnemy, time] call bcombat_fnc_knowledge_from_raw) param [1, -1]) toFixed 1), bcombat_halt_threat_fresh, (_h distance2D _wall) toFixed 1], _walls]] call BCT_assertTrue;
	bcombat_allow_halt_cover = false;
	if (_hMoved) then {
		private _hTrace = [];
		private _hDest = [_h] call bcombat_fnc_cover_target;
		private _hDone = [{
			if (count _hTrace < 200) then { _hTrace pushBack format ["%1:%2/%3/v%4/c%5f%6/%7", time toFixed 1, currentCommand _h, (if (_hDest isEqualTo []) then { -1 } else { _h distance2D _hDest }) toFixed 1, (vectorMagnitude velocity _h) toFixed 1, moveToCompleted _h, moveToFailed _h, animationState _h]; };
			!([_h] call bcombat_fnc_has_task)
		}, 30, 0.5] call BCT_waitUntil;
		private _hOk = _hDone && { [_h, "moving", "moveTo"] call _logHas } && { [_h, "holding"] call _logHas || { [_h, "arrived"] call _logHas } };
		if (!_hOk) then { { diag_log format ["[attack cover K3 trace] %1", _x]; } forEach _hTrace; };
		[_hOk, format ["K3 the attacker should reach the cover by moveTo (log=%1 trace=%2)", [_h] call BCT_ownerEntries, _hTrace]] call BCT_assertTrue;
	};
};

// ============================================================================
// K4: a player's squad: cover goes first, then the ATTACK (Engage) resumes
// ============================================================================
BCT_attackPlayerGrp = _hGrp;
bcombat_fnc_is_player_led = { params [["_u", objNull]]; !isNull _u && { group _u == BCT_attackPlayerGrp } };
bcombat_allow_player_group_cover = true;
{ [_x] call bcombat_fnc_task_clear; } forEach units _hGrp;
private _pAttackers = [_hGrp, 1, 15] call _waitAttackers;
if (count _pAttackers >= 1) then {
	private _p = _pAttackers select 0;
	private _pDest = (getPosATL _p) vectorAdd [12, -3, 0];
	_pDest set [2, 0];
	_p setVariable ["bcombat_owner_log", []];
	[[_p, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_pDest, objNull, 2, createHashMap], _hEnemy, "request"]] call bcombat_fnc_task_set, "K4 the cover task should start"] call BCT_assertTrue;
	private _pEnded = [{ !([_p] call bcombat_fnc_has_task) }, 25, 0.1] call BCT_waitUntil;
	[_pEnded && { [_p, "moving", "moveTo"] call _logHas } && { !([_p, "abandoned", "", "order replaced"] call _logHas) }, format ["K4 the cover move should go ahead over the player's ATTACK (log=%1)", [_p] call BCT_ownerEntries]] call BCT_assertTrue;
	[[_p] call bcombat_fnc_in_engine_attack, format ["K4 the ATTACK should still be the soldier's command after the move (cmd=%1)", currentCommand _p]] call BCT_assertTrue;
} else {
	["K4 a subordinate should take an engine ATTACK"] call BCT_fail;
};
bcombat_fnc_is_player_led = _origPlayerLed;
bcombat_allow_player_group_cover = _savedPlayerCover;
BCT_attackPlayerGrp = nil;

// ============================================================================
// K5: a moveTo out of time keeps its spot blacklisted and may retry after 2 s
// ============================================================================
private _savedExtra = bcombat_cover_attack_extra_time;
{ [_x] call bcombat_fnc_task_clear; } forEach units _kGrp;
private _tAttackers = [_kGrp, 1, 15] call _waitAttackers;
if (count _tAttackers >= 1) then {
	private _t = _tAttackers select 0;
	private _tDest = (getPosATL _t) vectorAdd [0, -30, 0];
	_tDest set [2, 0];
	// The 10 s outdoor deadline minus 9.5: the move runs out of time half a second in.
	bcombat_cover_attack_extra_time = -9.5;
	_t setVariable ["bcombat_owner_log", []];
	_t setVariable ["bcombat_move_to_cover_checktime",time + 10];
	[[_t, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_tDest, objNull, 2, createHashMap], _kEnemy, "request"]] call bcombat_fnc_task_set, "K5 the cover task should start"] call BCT_assertTrue;
	private _tEnded = [{ [_t, "abandoned"] call _logHas }, 5, 0.05] call BCT_waitUntil;
	private _tWhen = time;
	bcombat_cover_attack_extra_time = _savedExtra;
	[_tEnded && { [_t, "abandoned", "", "timed out"] call _logHas }, format ["K5 the moveTo should run out of time (log=%1)", [_t] call BCT_ownerEntries]] call BCT_assertTrue;
	private _tASL = AGLToASL _tDest;
	private _tListed = (((group _t) getVariable ["bcombat_cover_blacklist", []]) findIf { ((_x select 0) distance2D _tASL) < 0.5 }) >= 0;
	[_tListed, "K5 the unreached spot should stay blacklisted"] call BCT_assertTrue;
	private _tCheck = _t getVariable ["bcombat_move_to_cover_checktime", -1];
	[abs (_tCheck - (_tWhen + 1)) < 0.6, format ["K5 the retry should open 2 s on (checktime %1, now %2)", _tCheck, _tWhen]] call BCT_assertTrue;
} else {
	["K5 a subordinate should take an engine ATTACK"] call BCT_fail;
};
bcombat_cover_attack_extra_time = _savedExtra;

// ============================================================================
// K6: a moveTo dragged away from its spot is given up early
// ============================================================================
private _savedClassifier = bcombat_fnc_cover_leg_sample;
{ [_x] call bcombat_fnc_task_clear; } forEach units _kGrp;
private _dAttackers = [_kGrp, 1, 15] call _waitAttackers;
if (count _dAttackers >= 1) then {
	private _d = _dAttackers select 0;
	private _dDest = (getPosATL _d) vectorAdd [-16, -2, 0];
	_dDest set [2, 0];
	_d setVariable ["bcombat_owner_log", []];
	[[_d, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_dDest, objNull, 2, createHashMap], _kEnemy, "request"]] call bcombat_fnc_task_set, "K6 the cover task should start"] call BCT_assertTrue;
	private _dMoving = [{ [_d, "moving", "moveTo"] call _logHas }, 3, 0.05] call BCT_waitUntil;
	[_dMoving, format ["K6 the move should run as a moveTo (cmd=%1 log=%2)", currentCommand _d, [_d] call BCT_ownerEntries]] call BCT_assertTrue;
	// The drag itself is the engine's and cannot be staged reliably (a setPos mid-moveTo is undone the next frame).
	// Isolate cleanup from the classifier. Only the subject's leg receives the forced outcome.
	BCT_lostDest = _dDest;
	BCT_savedClassifier = _savedClassifier;
	bcombat_fnc_cover_leg_sample = {
		if ((_this select 3) isEqualTo BCT_lostDest) exitWith { [_this select 0, true, "wait"] };
		_this call BCT_savedClassifier
	};
	private _dAt = time;
	private _dEnded = [{ [_d, "abandoned"] call _logHas }, 3, 0.05] call BCT_waitUntil;
	private _dWhen = time;
	bcombat_fnc_cover_leg_sample = _savedClassifier;
	BCT_savedClassifier = nil;
	BCT_lostDest = nil;
	[isNil { _d getVariable "bcombat_cover_retry" }, "K6 an explicit request must not schedule a reaction"] call BCT_assertTrue;
	[_dEnded && { [_d, "abandoned", "", "dragged off by the attack"] call _logHas }, format ["K6 the dragged move should be given up at once (%1 s, log=%2)", (_dWhen - _dAt) toFixed 1, [_d] call BCT_ownerEntries]] call BCT_assertTrue;
	private _dASL = AGLToASL _dDest;
	private _dListed = (((group _d) getVariable ["bcombat_cover_blacklist", []]) findIf { ((_x select 0) distance2D _dASL) < 0.5 }) >= 0;
	[!_dListed, "K6 the spot it was dragged from should not be blacklisted"] call BCT_assertTrue;
	private _dCheck = _d getVariable ["bcombat_move_to_cover_checktime", -1];
	[abs (_dCheck - (_dWhen + 1)) < 0.6, format ["K6 the retry should open as for other lost moves (checktime %1, now %2)", _dCheck, _dWhen]] call BCT_assertTrue;
	// A fire task may take the soldier at once and hold TARGET/AUTOTARGET of its own; the cover move must be over.
	[!([_d] call bcombat_fnc_cover_moving) && { _d checkAIFeature "MOVE" } && { _d checkAIFeature "PATH" } && { ((_d getVariable ["bcombat_task", []]) param [1, ""]) != "bcombat_fnc_task_move_to_cover" }, format ["K6 the cover move must be over (task=%1)", (_d getVariable ["bcombat_task", []]) param [1, ""]]] call BCT_assertTrue;
} else {
	["K6 a subordinate should take an engine ATTACK"] call BCT_fail;
};
bcombat_fnc_cover_leg_sample = _savedClassifier;

// A released leg's timer runs the real adapter once, without a bullet. Isolate the engine ATTACK
// and knowledge clocks so a random attack ending cannot turn this into a test of Arma's timing.
private _retry = [west, _kBase vectorAdd [-200, -150, 0]] call BCT_spawnUnit;
_cleanup append [_retry, group _retry];
[_retry, 8] call BCT_waitUnitInit;
(group _retry) setCombatMode "BLUE";
_retry setVariable ["bcombat_move_to_cover_checktime", time + 1];
BCT_retryUnit = _retry;
BCT_retrySeen = AGLToASL (_kBase vectorAdd [-200, -50, 1.5]);
private _retryPoint = _kBase vectorAdd [-180, -150, 0];
BCT_retryAttack = bcombat_fnc_in_engine_attack;
BCT_retryKnowledge = bcombat_fnc_get_target_knowledge;
bcombat_fnc_in_engine_attack = { (_this select 0) == BCT_retryUnit || { _this call BCT_retryAttack } };
bcombat_fnc_get_target_knowledge = {
	if ((_this select 0) == BCT_retryUnit) exitWith { [true, 1, 1, BCT_retrySeen] };
	_this call BCT_retryKnowledge
};
[_retry, _kEnemy, "hit", _retryPoint] call bcombat_fnc_cover_retry_schedule;
[!isNil { (group _retry) getVariable "bcombat_owner_watch" }, "A retry watches orders even without an earlier STOP"] call BCT_assertTrue;
private _old = _retry getVariable ["bcombat_cover_retry", []];
[_retry, _kEnemy, "incoming fire", _retryPoint] call bcombat_fnc_cover_retry_schedule;
[_retry, _old] call bcombat_fnc_cover_retry_check;
[!isNil { _retry getVariable "bcombat_cover_retry" }, "An obsolete callback must not clear the current retry"] call BCT_assertTrue;
private _evaluated = [{ !isNil { _retry getVariable "bcombat_cover_decision" } }, 5, 0.05] call BCT_waitUntil;
[_evaluated, "A lost reactive move should reconsider without a new incoming event"] call BCT_assertTrue;
[isNil { _retry getVariable "bcombat_cover_retry" }, "A check consumes its token"] call BCT_assertTrue;
// A cleanup doStop may briefly hide the ATTACK that displaced the soldier.
isNil {
	private _savedAttack = bcombat_fnc_in_engine_attack;
	bcombat_fnc_in_engine_attack = {false};
	[_retry, _kEnemy, "hit", _retryPoint, true] call bcombat_fnc_cover_retry_schedule;
	[!isNil { _retry getVariable "bcombat_cover_retry" }, "Pre-cleanup attack can still schedule the single review"] call BCT_assertTrue;
	_retry setVariable ["bcombat_cover_retry", nil];
	bcombat_fnc_in_engine_attack = _savedAttack;
};
[_retry, _kEnemy, "reconsider", _retryPoint] call bcombat_fnc_cover_retry_schedule;
[isNil { _retry getVariable "bcombat_cover_retry" }, "A reconsidered leg cannot chain"] call BCT_assertTrue;
[_retry, _kEnemy, "hit", _retryPoint] call bcombat_fnc_cover_retry_schedule;
bcombat_fnc_in_engine_attack = BCT_retryAttack;
bcombat_fnc_get_target_knowledge = BCT_retryKnowledge;
BCT_retryUnit = nil;
BCT_retrySeen = nil;
BCT_retryAttack = nil;
BCT_retryKnowledge = nil;
doStop _retry;
[group _retry] call bcombat_fnc_owner_on_command_changed;
[isNil { _retry getVariable "bcombat_cover_retry" }, "New order cancels the pending check"] call BCT_assertTrue;

{ [_x] call bcombat_fnc_task_clear; } forEach (units _kGrp + units _hGrp);
bcombat_degradation_distance = _savedDetail;
bcombat_danger_max_distance = _savedDanger;
bcombat_allowed_sides = _savedSides;
bcombat_allow_driven_movement = _savedHop;
bcombat_allow_smoke_grenades = _savedSmoke;
bcombat_allow_halt_cover = _savedHalt;
bcombat_allow_initiative = _savedInitiative;
bcombat_cover_mode = _savedMode;
[_cleanup] call BCT_cleanup;
