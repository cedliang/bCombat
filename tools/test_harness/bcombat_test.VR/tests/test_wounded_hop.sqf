// A wounded soldier and the direct hop (bcombat_fnc_hop_wounded in lib/predicates.sqf), with the dev feature Body off
// and on. A body wound is overall damage with the legs put back to sound, as a soldier hit in the chest or arms has it.
//   W1: Off, a body wound of 0.5 or more refuses the hop as "wounded", and so do hurt legs: the rule as it was.
//   W2: On, a body wound refuses nothing, up to a soldier who is nearly dead. Hurt legs still refuse him, alone or with
//       a body wound, from leg damage 0.5.
//   W3: Off, the cover move of a soldier with a body wound is a walk, and its decision log says why.
//   W4: On, the same soldier's cover move runs as a direct hop, arrives at the spot and gives every override back.
//   W5: On, a soldier with hurt legs still walks.
//   W6: A body hit in the middle of a hop. Off it ends the hop as "wounded" and the walk takes over. On the hop runs on
//       and arrives.
//   W7: On, a leg hit in the middle of a hop still ends it as "wounded", the walk takes over and nothing stays locked.

private _savedDetail = bcombat_degradation_distance;
private _savedAllowSmoke = bcombat_allow_smoke_grenades;
private _savedAllowHop = bcombat_allow_direct_hop;
private _savedSides = +bcombat_allowed_sides;
private _savedDev = bcombat_dev_body;

bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_smoke_grenades = false;
bcombat_allow_direct_hop = true;
bcombat_allowed_sides = [west];

private _cleanup = [];
private _base = [7320, 6240, 0];
private _spawnSubject = {
	params ["_pos"];
	private _s = [west, _pos] call BCT_spawnUnit;
	_s allowDamage false;
	_s allowFleeing 0;
	_s setDir 90;
	// A wounded soldier who carries a first aid kit may stop to treat himself, and a treatment is no hop.
	_s removeItems "FirstAidKit";
	(group _s) setBehaviour "AWARE";
	(group _s) setCombatMode "BLUE";
	_cleanup pushBack _s;
	_s
};
// allowDamage false blocks a scripted wound too. One frame, so that no check of a running hop sees the legs at the
// overall figure that setDamage gives every hit point.
private _wound = {
	params ["_v", "_body", ["_legs", 0]];
	isNil {
		_v allowDamage true;
		_v setDamage _body;
		_v setHitPointDamage ["HitLegs", _legs];
		_v allowDamage false;
	};
};
private _why = { params ["_v", "_dest"]; ([_v, _dest] call bcombat_fnc_hop_probe) get "why" };
private _logHas = {
	params ["_v", "_outcome", "_reasonPart"];
	(([_v] call BCT_ownerEntries) findIf { (_x select 4) == _outcome && { _reasonPart in (_x select 5) } }) >= 0
};
private _restored = {
	params ["_v"];
	_v checkAIFeature "MOVE" && { _v checkAIFeature "PATH" } && { _v checkAIFeature "TARGET" } && { _v checkAIFeature "AUTOTARGET" }
		&& { getForcedSpeed _v == -1 }
		&& { isNil { _v getVariable "bcombat_hop" } } && { isNil { _v getVariable "bcombat_hop_ai_state" } }
};

// Every subject first, so their inits overlap: the soldier the dry runs ask, then one for each cover move.
private _u = [_base] call _spawnSubject;
private _labels = ["W3 off, body wound", "W4 on, body wound", "W5 on, hurt legs", "W6 off, body hit in mid-hop", "W6 on, body hit in mid-hop", "W7 on, leg hit in mid-hop"];
private _subjects = [];
{
	private _p = _base vectorAdd [0, 12 * (_forEachIndex + 1), 0];
	_subjects pushBack [[_p] call _spawnSubject, _p vectorAdd [7, 0, 0]];
} forEach _labels;
[[_u, 8] call BCT_waitUnitInit, "W1 unit init"] call BCT_assertTrue;
{ [[_x select 0, 8] call BCT_waitUnitInit, format ["%1: unit init", _labels select _forEachIndex]] call BCT_assertTrue; } forEach _subjects;

// ============================================================================
// W1/W2: the dry run
// ============================================================================
private _clear = _base vectorAdd [5, 0, 0];
// [overall damage, leg damage, refused with the dev feature off, refused with it on]
{
	_x params ["_body", "_legs", "_offRefused", "_onRefused"];
	[_u, _body, _legs] call _wound;
	private _state = format ["damage %1, legs %2, canMove %3", damage _u, _u getHitPointDamage "HitLegs", canMove _u];
	[damage _u, _body, 0.02, format ["W1 fixture: the overall damage asked for (%1)", _state]] call BCT_assertNear;
	[_u getHitPointDamage "HitLegs", _legs, 0.02, format ["W1 fixture: the leg damage asked for (%1)", _state]] call BCT_assertNear;
	bcombat_dev_body = false;
	[[_u, _clear] call _why, ["", "wounded"] select _offRefused, format ["W1 the dev feature off (%1)", _state]] call BCT_assertEqual;
	bcombat_dev_body = true;
	[[_u, _clear] call _why, ["", "wounded"] select _onRefused, format ["W2 the dev feature on (%1)", _state]] call BCT_assertEqual;
} forEach [
	[0, 0, false, false],
	[0.45, 0, false, false],
	[0.5, 0, true, false],
	[0.7, 0, true, false],
	[0.95, 0, true, false],
	[0.7, 0.45, true, false],
	[0, 0.45, false, false],
	[0, 0.5, true, true],
	[0, 0.6, true, true],
	[0.7, 0.6, true, true],
	[0.3, 0.9, true, true]
];
// What the engine itself reports for ruined legs, for the record: the hop's rule reads canMove as well.
[_u, 0, 1] call _wound;
diag_log text format ["[BCOMBAT_TEST] INFO test_wounded_hop legs 1: canMove=%1 canStand=%2 damage=%3 legs=%4 lifeState=%5", canMove _u, canStand _u, damage _u, _u getHitPointDamage "HitLegs", lifeState _u];
bcombat_dev_body = true;
[([_u, _clear] call _why) in ["wounded", "cannot reposition"], format ["W2 ruined legs must refuse the hop (%1)", [_u, _clear] call _why]] call BCT_assertTrue;
[_u, 0, 0] call _wound;
bcombat_dev_body = false;

// ============================================================================
// W3-W7: the cover move
// ============================================================================
private _startMove = {
	params ["_s", "_dest"];
	_s setVariable ["bcombat_owner_log", []];
	isNil {
		_s switchMove "AmovPercMstpSrasWrflDnon";
		_s setDir 90;
	};
	[_s, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_dest, objNull, 2], objNull, "incoming fire"]] call bcombat_fnc_task_set
};
private _log = { params ["_s"]; _s getVariable ["bcombat_owner_log", []] };
private _endMove = {
	params ["_s", "_label"];
	[_s] call bcombat_fnc_task_clear;
	[[{ !([_s] call bcombat_fnc_has_task) }, 4, 0.05] call BCT_waitUntil, format ["%1: the cover task should end", _label]] call BCT_assertTrue;
	sleep 0.2;
	[[_s] call _restored, format ["%1: MOVE, PATH, TARGET, AUTOTARGET and the speed must be back (MOVE=%2 speed=%3 hop=%4)", _label, _s checkAIFeature "MOVE", getForcedSpeed _s, [_s] call bcombat_fnc_hop_active]] call BCT_assertTrue;
};
// Walks: the first order of the cover move is a doMove that names the wound, and no hop runs.
private _walks = {
	params ["_s", "_dest", "_label"];
	[[_s, _dest] call _startMove, format ["%1: the cover move should start", _label]] call BCT_assertTrue;
	private _walked = [{ [_s, "doMove", "no hop (wounded)"] call _logHas }, 4, 0.05] call BCT_waitUntil;
	[_walked, format ["%1: the move should be a doMove that names the wound (log=%2)", _label, [_s] call _log]] call BCT_assertTrue;
	[[_s] call bcombat_fnc_hop_active, format ["%1: no hop may run", _label]] call BCT_assertFalse;
	[[_s, "direct hop", ""] call _logHas, format ["%1: no hop may have been ordered", _label]] call BCT_assertFalse;
	[_s, _label] call _endMove;
};
// Hops: returns the running hop's record, or an empty one when none began.
private _hops = {
	params ["_s", "_dest", "_label"];
	[[_s, _dest] call _startMove, format ["%1: the cover move should start", _label]] call BCT_assertTrue;
	private _running = [{ [_s] call bcombat_fnc_hop_active && { vectorMagnitude (velocity _s) > 1 } }, 5, 0.03] call BCT_waitUntil;
	[_running, format ["%1: the move should run as a hop (log=%2)", _label, [_s] call _log]] call BCT_assertTrue;
	if (_running) then { _s getVariable "bcombat_hop" } else { createHashMap }
};
// Arrives: the hop ends at the spot, and the walk never names a wound.
private _arrives = {
	params ["_s", "_dest", "_label", "_hop"];
	private _ended = [{ (_hop get "result") != "" }, 8, 0.03] call BCT_waitUntil;
	[_ended && { (_hop get "result") == "arrived" }, format ["%1: the hop should arrive (result=%2 log=%3)", _label, _hop get "result", [_s] call _log]] call BCT_assertTrue;
	private _held = [{ ([_s] call BCT_ownerEntries) findIf { (_x select 2) in ["arrived", "holding"] } >= 0 }, 4, 0.05] call BCT_waitUntil;
	[_held, format ["%1: the cover move should end at the cover (log=%2)", _label, [_s] call _log]] call BCT_assertTrue;
	[_s distance2D _dest <= 2, format ["%1: he should stand at the spot (%2 m)", _label, (_s distance2D _dest) toFixed 2]] call BCT_assertTrue;
	[(([_s] call BCT_ownerEntries) findIf { "wounded" in (_x select 5) }) < 0, format ["%1: nothing in the move should name a wound (log=%2)", _label, [_s] call _log]] call BCT_assertTrue;
};

// W3: off, a body wound walks.
(_subjects select 0) params ["_s3", "_d3"];
[_s3, 0.7] call _wound;
bcombat_dev_body = false;
[_s3, _d3, _labels select 0] call _walks;

// W4: on, the same wound hops and arrives.
(_subjects select 1) params ["_s4", "_d4"];
[_s4, 0.7] call _wound;
bcombat_dev_body = true;
private _hop4 = [_s4, _d4, _labels select 1] call _hops;
if (count _hop4 > 0) then {
	[_s4, _d4, _labels select 1, _hop4] call _arrives;
	[damage _s4, 0.7, 0.02, "W4: he is as wounded at the cover as he was"] call BCT_assertNear;
};
[_s4, _labels select 1] call _endMove;

// W5: on, hurt legs walk.
(_subjects select 2) params ["_s5", "_d5"];
[_s5, 0.7, 0.6] call _wound;
bcombat_dev_body = true;
[_s5, _d5, _labels select 2] call _walks;

// W6: a body hit in the middle of a hop, off and then on.
{
	_x params ["_i", "_dev"];
	(_subjects select _i) params ["_s", "_dest"];
	private _label = _labels select _i;
	bcombat_dev_body = _dev;
	private _hop = [_s, _dest, _label] call _hops;
	if (count _hop > 0) then {
		[_s, 0.7] call _wound;
		if (_dev) then {
			[_s, _dest, _label, _hop] call _arrives;
		} else {
			private _ended = [{ (_hop get "result") != "" }, 2, 0.03] call BCT_waitUntil;
			[_ended && { (_hop get "result") == "wounded" }, format ["%1: the hop should end as wounded (result=%2)", _label, _hop get "result"]] call BCT_assertTrue;
			private _fallback = [{ [_s, "doMove", "after hop (wounded)"] call _logHas }, 2, 0.05] call BCT_waitUntil;
			[_fallback, format ["%1: the move should go on as a doMove (log=%2)", _label, [_s] call _log]] call BCT_assertTrue;
		};
	};
	[_s, _label] call _endMove;
} forEach [[3, false], [4, true]];

// W7: on, a leg hit in the middle of a hop.
(_subjects select 5) params ["_s7", "_d7"];
bcombat_dev_body = true;
private _hop7 = [_s7, _d7, _labels select 5] call _hops;
if (count _hop7 > 0) then {
	[_s7, 0.3, 0.7] call _wound;
	private _ended = [{ (_hop7 get "result") != "" }, 2, 0.03] call BCT_waitUntil;
	[_ended && { (_hop7 get "result") == "wounded" }, format ["W7: the hop should end as wounded (result=%1)", _hop7 get "result"]] call BCT_assertTrue;
	[isNil { _s7 getVariable "bcombat_hop" } && { isNil { _s7 getVariable "bcombat_hop_ai_state" } }, "W7: the hop must leave no state behind"] call BCT_assertTrue;
	private _fallback = [{ [_s7, "doMove", "after hop (wounded)"] call _logHas }, 2, 0.05] call BCT_waitUntil;
	[_fallback, format ["W7: the move should go on as a doMove (log=%1)", [_s7] call _log]] call BCT_assertTrue;
};
[_s7, _labels select 5] call _endMove;

[_cleanup] call BCT_cleanup;
bcombat_dev_body = _savedDev;
bcombat_allowed_sides = _savedSides;
bcombat_allow_direct_hop = _savedAllowHop;
bcombat_allow_smoke_grenades = _savedAllowSmoke;
bcombat_degradation_distance = _savedDetail;
bcombat_player_positions_until = -1;
