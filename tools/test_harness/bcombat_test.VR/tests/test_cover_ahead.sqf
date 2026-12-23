// Cover ahead on the route (Experimental: Cover Ahead on the Route, lib/cover.sqf route term).
//   R1: the route term itself. With a duty straight toward the threat a spot 10 m ahead no longer pays the "closer"
//       penalty and earns 10 points; one behind pays 1.5 per metre; the credit is capped; the terms add up; and with
//       no duty the score is the old one.
//   R2: protection stays decisive. With a duty, a soft spot ahead loses to a hard spot to the side, and a low spot far
//       ahead loses to a full one close by.
//   G1: who has a duty (bcombat_fnc_cover_route_duty). The leader of an AI-led squad walking a Move waypoint is bound to
//       the head of his squad on the way to it (bcombat_cover_route_lead from his men), a member behind his formation
//       place to that place. None with the setting off, on a HOLD waypoint, after a
//       doStop of the leader, for a member already level with his place, or once the waypoint is done.
//   C1: the comparison on a walking leader under fire (situation, held options, choose; no commands): with a wall 12 m
//       to his side and one about 13 m ahead, the side wall wins with the setting off and the wall ahead with it on.
//   E1: the existing cover task carries him to the wall ahead (arrival read from the owner log: with no shot fired at
//       him the hold may end at once) and hands him back to his waypoint, moved after he got there: he plans the new
//       point, holds no movement claim and no STOP is left behind.
// Ground: x 4700-4900, y 300-460 (one free 250 m cell, December 2026).
private _savedDetail = bcombat_degradation_distance;
private _savedRadius = bcombat_cover_radius;
private _savedSmoke = bcombat_allow_smoke_grenades;
private _savedMode = bcombat_cover_mode;
private _savedAhead = bcombat_allow_cover_ahead;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_cover_radius = [40, 25];
bcombat_cover_mode = 1;
bcombat_allow_smoke_grenades = false;
bcombat_allow_cover_ahead = true;

private _cleanup = [];

// --- R1: the route term.
private _u = [0, 0, 0];
private _threat = [0, 100, 0];
private _score = {
	params ["_cand", ["_duty", []], ["_class", "hard"], ["_height", "full"], ["_terms", 0]];
	[_u, _cand, _threat, true, _class, _height, false, 0, true, [[], 0, [], _duty], _terms] call bcombat_fnc_cover_score
};
private _ahead = [[0, 100, 0], 1];
[([[0, 10, 0], _ahead] call _score) - ([[0, 10, 0]] call _score), 30, 0.001,
	"R1: with a duty toward the threat, 10 m ahead should lose the 20-point closer penalty and earn 10"] call BCT_assertNear;
[([[0, -10, 0]] call _score) - ([[0, -10, 0], _ahead] call _score), 15, 0.001,
	"R1: 10 m back should cost 1.5 per metre with a duty"] call BCT_assertNear;
private _far = createHashMap;
[[0, 30, 0], _ahead, "hard", "full", _far] call _score;
[_far getOrDefault ["route", -1], bcombat_cover_route_cap, 0.001, "R1: the route credit should be capped at bcombat_cover_route_cap metres"] call BCT_assertNear;
private _terms = createHashMap;
private _sum = [[0, 10, 0], _ahead, "hard", "full", _terms] call _score;
private _termSum = 0;
{ _termSum = _termSum + _y; } forEach _terms;
[_termSum, _sum, 0.001, format ["R1: the named terms should add up to the score (%1)", _terms]] call BCT_assertNear;
[_terms getOrDefault ["route", -1], 10, 0.001, "R1: the route term should be named"] call BCT_assertNear;
// A duty across the threat line: closing on the threat off the route still pays.
private _east = [[100, 0, 0], 1];
[([[0, 10, 0], _east] call _score) - ([[0, 10, 0]] call _score), -0.75, 0.05,
	"R1: 10 m toward the threat but not along the duty should keep the closer penalty"] call BCT_assertNear;

// --- R2: protection stays decisive.
[([[0, 10, 0], _ahead, "soft", "low"] call _score) < ([[10, 0, 0], _ahead, "hard", "low"] call _score),
	"R2: a soft spot ahead should lose to a hard spot to the side"] call BCT_assertTrue;
[([[0, 4, 0], _ahead, "hard", "low"] call _score) < ([[3, 0, 0], _ahead, "hard", "full"] call _score),
	"R2: a low spot 4 m ahead should lose to a full one 3 m to the side"] call BCT_assertTrue;

// --- Live fixture: a two-man AI-led squad walking north to a Move waypoint, an unarmed enemy 70 m north.
private _base = [4800, 300, 0];
private _walls = [
	["Land_CncWall4_F", [0, 19.5, 0]],  // ahead: its lee is about 18 m from the start
	["Land_CncWall4_F", [13, 6.5, 0]]   // to the side of where the leader decides
];
private _objs = [];
{
	_x params ["_cls", "_off"];
	private _o = createVehicle [_cls, _base vectorAdd _off, [], 0, "CAN_COLLIDE"];
	_o setDir 0;
	_objs pushBack _o;
} forEach _walls;
_cleanup append _objs;

private _grp = createGroup [west, true];
private _lead = _grp createUnit ["B_Soldier_TL_F", _base, [], 0, "NONE"];
private _mate = _grp createUnit ["B_Soldier_F", _base vectorAdd [-3, -4, 0], [], 0, "NONE"];
{
	_x setPosATL (getPosATL _x);
	_x setDir 0;
	_x allowDamage false;
	_x allowFleeing 0;
	removeAllWeapons _x;
	_x disableAI "AUTOCOMBAT";
} forEach [_lead, _mate];
_mate setPosATL (_base vectorAdd [-3, -4, 0]);
_lead setPosATL _base;
private _e = [east, _base vectorAdd [0, 70, 0]] call BCT_spawnUnit;
_e allowDamage false;
_e disableAI "ALL";
_e setDir 180;
_cleanup append [_lead, _mate, _e];
{ [[_x, 8] call BCT_waitUnitInit, "fixture should initialize"] call BCT_assertTrue; } forEach [_lead, _mate, _e];
_grp setBehaviour "AWARE";
_grp setCombatMode "YELLOW";
_grp setFormation "COLUMN";
_grp setSpeedMode "NORMAL";
private _wp = _grp addWaypoint [_base vectorAdd [0, 150, 0], 0];
_wp setWaypointType "MOVE";
_lead reveal [_e, 4];

private _planned = [{
	(expectedDestination _lead) params [["_p", []], ["_m", ""]];
	_m == "LEADER PLANNED" && { (_lead distance2D _base) > 3 } && { speed _lead > 3 }
}, 20] call BCT_waitUntil;
[_planned, "fixture: the leader should walk his Move waypoint"] call BCT_assertTrue;

// --- G1: who has a duty.
private _wpPos = waypointPosition _wp;
private _dutyLead = [_lead] call bcombat_fnc_cover_route_duty;
private _headOk = (_dutyLead param [1, ""]) == "leader" && {
	private _head = _dutyLead select 0;
	(_head distance2D _mate) <= bcombat_cover_route_lead + 0.5 && { (_head distance2D _wpPos) < (_mate distance2D _wpPos) - 10 }
};
[_headOk, format ["G1: the walking leader should be bound to the head of his squad toward the waypoint (%1, mate at %2)", _dutyLead, getPosATL _mate]] call BCT_assertTrue;
private _dutyMate = [{ ([_mate] call bcombat_fnc_cover_route_duty) isNotEqualTo [] }, 8] call BCT_waitUntil;
private _slotDuty = [_mate] call bcombat_fnc_cover_route_duty;
[_dutyMate && { (_slotDuty select 1) == "follower" }, format ["G1: a member behind his place should be bound to it (%1, slot %2, at %3)", _slotDuty, formationPosition _mate, getPosATL _mate]] call BCT_assertTrue;
bcombat_allow_cover_ahead = false;
[[_lead] call bcombat_fnc_cover_route_duty, [], "G1: no duty with the setting off"] call BCT_assertEqual;
bcombat_allow_cover_ahead = true;

// --- C1: the comparison on the walking leader (no commands; three decisions at the same instant).
private _decide = {
	_lead setVariable ["bcombat_move_to_cover_checktime", -100];
	_lead setVariable ["bcombat_suppression_level", 15];
	private _s = [_lead, _e, true, "incoming fire", 10, bcombat_task_prio_cover] call bcombat_fnc_cover_situation;
	private _r = [_s, [_s] call bcombat_fnc_cover_held] call bcombat_fnc_cover_choose;
	_r params ["_best", "", "_cover"];
	private _pos = if ((_best select 0) == "cover") then { (_best select 2) select 0 } else { [] };
	[_best select 0, _pos, _s get "duty", _r select 1 apply { [_x select 0, round (_x select 1)] }]
};
private _c = [];
isNil {
	bcombat_allow_cover_ahead = false;
	_c pushBack (call _decide);
	bcombat_allow_cover_ahead = true;
	_c pushBack (call _decide);
	_c pushBack getPosATL _lead;
};
_c params ["_off", "_on", "_at"];
private _isAhead = { params ["_p"]; _p isNotEqualTo [] && { (_p select 1) > (_at select 1) + 5 } && { abs ((_p select 0) - (_base select 0)) < 4 } };
private _isSide = { params ["_p"]; _p isNotEqualTo [] && { (_p select 0) > (_base select 0) + 8 } };
[(_off select 0) == "cover" && { [_off select 1] call _isSide }, format ["C1: with the setting off the side wall should win (%1, leader at %2)", _off, _at]] call BCT_assertTrue;
[(_on select 0) == "cover" && { [_on select 1] call _isAhead }, format ["C1: with the setting on the wall ahead should win (%1, leader at %2)", _on, _at]] call BCT_assertTrue;

// A member already at his place gets no pull forward.
private _keep = getPosATL _mate;
_mate setPosATL (formationPosition _mate);
private _level = [_mate] call bcombat_fnc_cover_route_duty;
_mate setPosATL _keep;
[_level, [], "G1: a member level with his place should have no duty"] call BCT_assertEqual;

// --- E1: the real task carries him there and hands him back to a moved waypoint.
_lead setVariable ["bcombat_move_to_cover_checktime", -100];
_lead setVariable ["bcombat_evasive_cover", nil];
_lead setVariable ["bcombat_suppression_level", 15];
private _t0 = time;
private _r = [_lead, _e, true, false, [], "", 10] call bcombat_fnc_evasive_cover;
private _target = [_lead] call bcombat_fnc_cover_target;
[_r == "move" && { [_target] call _isAhead }, format ["E1: the cover move should head for the wall ahead (%1, %2)", _r, _target]] call BCT_assertTrue;
// With no shot fired at him the hold can end on the frame it starts, so read the arrival from the owner log.
private _landed = { ((_lead getVariable ["bcombat_owner_log", []]) findIf {
	(_x select 0) >= _t0 && { (_x select 1) == "cover" } && { (_x select 2) in ["arrived", "holding", "abandoned"] } }) >= 0 };
private _arrived = [_landed, 20, 0.05] call BCT_waitUntil;
private _landing = _lead distance2D _target;
private _log = _lead getVariable ["bcombat_owner_log", []];
diag_log format ["[BCOMBAT_TEST] INFO cover ahead E1 landing %1 m, owner log %2", _landing, _log];
[_arrived && { _landing < 2.5 } && { (_log findIf { (_x select 0) >= _t0 && { (_x select 2) == "abandoned" } }) < 0 },
	format ["E1: he should reach the wall ahead (%1 m away, %2, log %3)", _landing, currentCommand _lead, _log]] call BCT_assertTrue;
private _moved = _base vectorAdd [60, 150, 0];
[_grp, currentWaypoint _grp] setWaypointPosition [_moved, 0];
private _back = [{
	!([_lead, "move"] call bcombat_fnc_owner_holds) && { currentCommand _lead != "STOP" }
		&& { (expectedDestination _lead) params [["_p", []]]; count _p >= 2 && { _p distance2D _moved < 5 } }
}, 30] call BCT_waitUntil;
[_back, format ["E1: he should be handed back to the moved waypoint (cmd %1, plan %2, log %3)", currentCommand _lead, expectedDestination _lead, _lead getVariable ["bcombat_owner_log", []]]] call BCT_assertTrue;

// --- G1, the rest: guards that end the duty.
_wp setWaypointType "HOLD";
[[_lead] call bcombat_fnc_cover_route_duty, [], "G1: no duty on a HOLD waypoint"] call BCT_assertEqual;
_wp setWaypointType "MOVE";
doStop _lead;
[{ currentCommand _lead == "STOP" }, 3] call BCT_waitUntil;
[[_lead] call bcombat_fnc_cover_route_duty, [], "G1: no duty after a doStop of the leader"] call BCT_assertEqual;
[[_mate] call bcombat_fnc_cover_route_duty, [], "G1: no duty for a member while his leader is stopped"] call BCT_assertEqual;
deleteWaypoint [_grp, currentWaypoint _grp];
[[_lead] call bcombat_fnc_cover_route_duty, [], "G1: no duty once the waypoint is gone"] call BCT_assertEqual;

{ if ([_x] call bcombat_fnc_has_task) then { [_x] call bcombat_fnc_task_clear; }; } forEach [_lead, _mate];
bcombat_allow_cover_ahead = _savedAhead;
bcombat_degradation_distance = _savedDetail;
bcombat_cover_radius = _savedRadius;
bcombat_allow_smoke_grenades = _savedSmoke;
bcombat_cover_mode = _savedMode;
[_cleanup] call BCT_cleanup;
