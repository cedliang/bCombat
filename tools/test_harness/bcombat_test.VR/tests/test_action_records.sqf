// The action records (lib/action.sqf) against soldiers whose course the test knows beforehand.
//   R0: at level 0 a cover move writes no line, adds no handler and leaves no variable on the soldier.
//   R1: a soldier outside the end of a wall runs behind it: won, one id, at least one LEG, "arrived", an EFF after 3 s
//       that finds him protected, and the hit he took on the way.
//   R2: his cover is reserved between the choice and the dispatch: "refused", place reserved, no LEG.
//   R3: a new order on the way: "called off", with the order named.
//   R4: killed on the way: "dead", once.
//   R5: a hop, then a walk: one id, two LEGs. Its first 0.5 m and 2 m nearer the cover agree with the test's own
//       per-frame track of the soldier.
//   R6: PATH locked: a count ("not looked"), no id.
//   R7: no cover near: a count ("nothing eligible"), no id.
//   R8: already behind good cover: a count, "lost" to "stay", with the margin the test reads from the comparison.
//   R9: a walk a reaction takes over keeps its id: one "taken over".
//   R10: a follower who arrives holds: "arrived", "holding".
//   Level 2 adds one OPT line for each option. At the end opened equals closed, no ending is "no reason given" and
//   no watcher is left.

private _savedLevel = bcombat_action_record;
private _savedDetail = bcombat_degradation_distance;
private _savedRadius = bcombat_cover_radius;
private _savedSmoke = bcombat_allow_smoke_grenades;
private _savedSteady = bcombat_allow_steady_travel;
private _savedHop = bcombat_allow_driven_movement;
// The soldiers at the wall decide only when the test asks them: no cover of their own accord meanwhile.
private _savedOwn = [bcombat_allow_halt_cover, bcombat_allow_contact_cover, bcombat_allow_initiative];
bcombat_allow_halt_cover = false;
bcombat_allow_contact_cover = false;
bcombat_allow_initiative = false;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_cover_radius = [40, 25];
bcombat_allow_smoke_grenades = false;
bcombat_allow_steady_travel = false;
bcombat_allow_driven_movement = true;

BCT_actLines = [];
private _tap = ["bcombat_actionLine", { BCT_actLines pushBack _this }] call CBA_fnc_addEventHandler;
private _kind = { params ["_name"]; BCT_actLines select { (_x select 0) == _name } };
private _opens = { params ["_u"]; BCT_actLines select { (_x select 0) == "OPEN" && { (_x select 3) == netId _u } } };
private _of = { params ["_name", "_id"]; BCT_actLines select { (_x select 0) == _name && { (_x select 1) isEqualTo _id } } };
// [id, LEG lines, CLOSE lines] of the soldier's _n-th action, or ["", [], []].
private _action = {
	params ["_u", ["_n", 0]];
	private _open = ([_u] call _opens) param [_n, []];
	if (_open isEqualTo []) exitWith { ["", [], []] };
	[_open select 1, ["LEG", _open select 1] call _of, ["CLOSE", _open select 1] call _of]
};

private _o = [7825, 2025, 0];
private _cleanup = [];
private _subject = {
	params ["_offset", ["_group", grpNull]];
	private _s = [west, _o vectorAdd _offset] call BCT_spawnUnit;
	if (!isNull _group) then { [_s] joinSilent _group; };
	_s allowDamage false;
	_s allowFleeing 0;
	_s setDir 90;
	(group _s) setBehaviour "AWARE";
	(group _s) setCombatMode "BLUE";
	_cleanup pushBack _s;
	_s
};
private _startCover = {
	params ["_u", "_dest", "_trigger", ["_priority", bcombat_task_prio_cover], ["_enemy", objNull]];
	_u setVariable ["bcombat_move_to_cover_checktime", time + 60];
	[_u, "bcombat_fnc_task_move_to_cover", _priority, [[_dest, objNull, 2, createHashMap], _enemy, _trigger, -1]] call bcombat_fnc_task_set
};

// The wall of R1, R2, R6 and R8, and its shooter to the north.
private _wall = createVehicle ["Land_Stone_8m_F", _o, [], 0, "CAN_COLLIDE"];
_wall setDir 0;
private _sheltered = [west, _o vectorAdd [-1, -1.2, 0]] call BCT_spawnUnit;
private _exposed = [west, _o vectorAdd [6, -1.2, 0]] call BCT_spawnUnit;
private _open = [west, _o vectorAdd [50, -45, 0]] call BCT_spawnUnit;
private _shooter = [east, _o vectorAdd [0, 19, 0]] call BCT_spawnUnit;
private _reactors = [_sheltered, _exposed, _open];
{
	_x allowDamage false;
	_x allowFleeing 0;
	removeAllWeapons _x;
	_x disableAI "AUTOCOMBAT";
	(group _x) setBehaviour "COMBAT";
	(group _x) setCombatMode "BLUE";
	_cleanup pushBack _x;
} forEach (_reactors + [_shooter]);
_shooter disableAI "ALL";

private _u0 = [[-55, -45, 0]] call _subject;
private _u3 = [[-55, 45, 0]] call _subject;
private _u4 = [[-55, -30, 0]] call _subject;
private _u5 = [[-55, 30, 0]] call _subject;
private _u9 = [[-55, 15, 0]] call _subject;
private _lead = [[-55, 0, 0]] call _subject;
private _u10 = [[-52, -3, 0], group _lead] call _subject;
private _dest5 = _o vectorAdd [-31, 30, 0];
private _wall5 = createVehicle ["Land_Stone_8m_F", _dest5 vectorAdd [0, 1.5, 0], [], 0, "CAN_COLLIDE"];
{ [[_x, 8] call BCT_waitUnitInit, "fixture should initialize"] call BCT_assertTrue; } forEach _cleanup;
{ _x reveal [_shooter, 4]; } forEach _reactors;

// ---------------------------------------------------------------- R0: level 0
[0] call bcombat_fnc_action_set;
BCT_actLines = [];
[[_u0, _o vectorAdd [-45, -45, 0], "hit"] call _startCover, "R0 the cover task should start"] call BCT_assertTrue;
// His move runs on unrecorded when the level is raised below: an action is recorded from its request or not at all.
sleep 0.3;
[[_u0] call bcombat_fnc_has_task, "R0 the move should be under way"] call BCT_assertTrue;
[BCT_actLines, [], "R0 level 0 writes no line"] call BCT_assertEqual;
[bcombat_action_pfh < 0, "R0 level 0 adds no handler"] call BCT_assertTrue;
[isNil { _u0 getVariable "bcombat_action" } && { isNil { _u0 getVariable "bcombat_action_pending" } }, "R0 level 0 leaves no variable on the soldier"] call BCT_assertTrue;

// ---------------------------------------------------------------- level 2: one OPT for each option
private _react = {
	params ["_u", ["_trigger", "incoming fire"]];
	_u setVariable ["bcombat_evasive_cover", nil];
	_u setVariable ["bcombat_move_to_cover_checktime", -10];
	[_u, _shooter, true, true, [], _trigger] call bcombat_fnc_evasive_cover
};
// What the comparison returned last, for the margins the test computes itself.
BCT_actChoice = [];
private _choose = bcombat_fnc_cover_choose;
private _bound = bcombat_fnc_cover_move_bound;
isNil {
	[2, "trace"] call bcombat_fnc_action_set;
	[[_sheltered] call _react, "stay", "level 2: the wall should keep the sheltered soldier"] call BCT_assertEqual;
	private _opt = ["OPT"] call _kind;
	[_opt findIf { (_x select 5) == "stay" } >= 0 && { _opt findIf { (_x select 5) == "press" } >= 0 },
		format ["level 2 should write one OPT line for each option (%1)", _opt]] call BCT_assertTrue;
	[1, "test_action_records"] call bcombat_fnc_action_set;
};
private _def = BCT_actLines select { (_x select 0) == "DEF" };
[count _def, 2, "each level set writes one DEF"] call BCT_assertEqual;
[(_def select -1) select [1, 4], [bcombat_action_version, clientOwner, 1, "test_action_records"], "DEF names version, machine, level and label"] call BCT_assertEqual;
[count (["FLD"] call _kind) >= 2 * count bcombat_action_fields, "the fields of every line are named after each DEF"] call BCT_assertTrue;
BCT_actLines = [];

// ---------------------------------------------------------------- the lanes, all at once
private _taken = false;
isNil {
	[[_u3, _o vectorAdd [-30, 45, 0], "hit"] call _startCover, "R3 the cover task should start"] call BCT_assertTrue;
	[[_u4, _o vectorAdd [-30, -30, 0], "hit"] call _startCover, "R4 the cover task should start"] call BCT_assertTrue;
	[[_u5, _dest5, "incoming fire"] call _startCover, "R5 the cover task should start"] call BCT_assertTrue;
	BCT_actTrack = [_u5, _dest5, time, _u5 distance2D _dest5, -1, -1];
	// A voluntary walk that a reaction takes over before it has given its first order.
	_taken = [_u9, _o vectorAdd [-45, 15, 0], "contact", bcombat_task_prio_initiative, _shooter] call _startCover;
	if (_taken) then { [_u9, "incoming fire", _shooter, getPosASL _shooter] call bcombat_fnc_task_adopt_cover; };
	[[_u10, _o vectorAdd [-42, -3, 0], "hit"] call _startCover, "R10 the cover task should start"] call BCT_assertTrue;
};
[_taken, "R9 the voluntary walk should start"] call BCT_assertTrue;
private _track = addMissionEventHandler ["EachFrame", {
	BCT_actTrack params ["_u", "_dest", "_t0", "_d0", "_half", "_two"];
	private _gain = _d0 - (_u distance2D _dest);
	if (_half < 0 && { _gain >= 0.5 }) then { BCT_actTrack set [4, time - _t0]; };
	if (_two < 0 && { _gain >= 2 }) then { BCT_actTrack set [5, time - _t0]; };
}];

// What the records cost, measured here and logged, not judged: one check of a site at level 0, and one frame of the
// watcher over the five open moves taken three times. Mission time stands still inside the block, so the extra
// rounds change no record, and the block is kept well under one frame so no other test in the mission feels it.
isNil {
	private _rounds = 10000;
	private _t0 = diag_tickTime;
	for "_i" from 1 to _rounds do { };
	private _t1 = diag_tickTime;
	bcombat_action_record = 0;
	for "_i" from 1 to _rounds do { if (bcombat_action_record > 0) then { [objNull] call bcombat_fnc_action_hit; }; };
	bcombat_action_record = 1;
	private _t2 = diag_tickTime;
	private _moves = bcombat_action_moves;
	bcombat_action_moves = _moves + _moves + _moves;
	private _watched = count bcombat_action_moves;
	for "_i" from 1 to 500 do { call bcombat_fnc_action_watch; };
	private _t3 = diag_tickTime;
	bcombat_action_moves = _moves;
	diag_log format ["[BCOMBAT_TEST] INFO action records cost: a site at level 0 %1 us, the watcher over %2 open moves %3 us a frame",
		((((_t2 - _t1) - (_t1 - _t0)) / _rounds * 1e6) max 0) toFixed 3, _watched, ((_t3 - _t2) / 500 * 1e6) toFixed 1];
};

// ---------------------------------------------------------------- R6, R7, R8, R2: decisions at the wall
private _margin8 = -1;
private _reserved = "";
isNil {
	bcombat_fnc_cover_choose = { BCT_actChoice = _this call _choose; BCT_actChoice };
	_exposed disableAI "PATH";
	[[_exposed] call _react, "", "R6 a soldier with PATH locked takes no cover"] call BCT_assertEqual;
	_exposed enableAI "PATH";
	[[_open] call _react, "", "R7 a soldier with no cover near takes none"] call BCT_assertEqual;

	// The comparison skips the search when what he holds beats the best a move could score. Make it look.
	bcombat_fnc_cover_move_bound = { 1e6 };
	[[_sheltered] call _react, "stay", "R8 the wall should keep the sheltered soldier"] call BCT_assertEqual;
	bcombat_fnc_cover_move_bound = _bound;
	BCT_actChoice params ["_best", "", "_cover"];
	if (_cover isNotEqualTo []) then { _margin8 = (_best select 1) - (_cover select 1); };

	// R2: someone of his squad reserves the place between his choice and the dispatch.
	bcombat_fnc_cover_choose = {
		BCT_actChoice = _this call _choose;
		private _best = BCT_actChoice select 0;
		if ((_best select 0) == "cover") then { [group ((_this select 0) get "unit"), (_best select 2) select 0, 30] call bcombat_fnc_cover_blacklist_add; };
		BCT_actChoice
	};
	_reserved = [_exposed] call _react;
	bcombat_fnc_cover_choose = _choose;
	(group _exposed) setVariable ["bcombat_cover_blacklist", nil];
};
[_reserved, "", "R2 a reserved place should refuse the move"] call BCT_assertEqual;
([_exposed, 0] call _action) params ["_id2", "_legs2", "_close2"];
[_id2 != "" && { _legs2 isEqualTo [] } && { count _close2 == 1 }, format ["R2 one id, no LEG, one CLOSE (%1 %2 %3)", _id2, _legs2, _close2]] call BCT_assertTrue;
[(_close2 param [0, []]) select [3, 2], ["refused", "place reserved"], "R2 refused, place reserved"] call BCT_assertEqual;
[((([_exposed] call _opens) select 0) select 6) isEqualType 0, "R2 a choice carries the winner's score"] call BCT_assertTrue;

// ---------------------------------------------------------------- R1: the run behind the wall
private _move1 = "";
isNil {
	_move1 = [_exposed] call _react;
	// A hit on the way is counted on the open action. The decision it asks for finds him running.
	[_exposed, _shooter, 0.2, _shooter] call bcombat_fnc_eh_hit;
};
[_move1, "move", "R1 the exposed soldier should run for the wall"] call BCT_assertEqual;

// ---------------------------------------------------------------- R3, R4: ended on the way
private _base3 = _o vectorAdd [-55, 45, 0];
[[{ _u3 distance2D _base3 > 3 }, 10, 0.05] call BCT_waitUntil, "R3 the soldier should be on his way"] call BCT_assertTrue;
_u3 doMove (_base3 vectorAdd [0, 30, 0]);
[[{ _u4 distance2D (_o vectorAdd [-55, -30, 0]) > 2 }, 10, 0.05] call BCT_waitUntil, "R4 the soldier should be on his way"] call BCT_assertTrue;
_u4 allowDamage true;
_u4 setDamage 1;

private _ended = {
	params ["_u", ["_n", 0]];
	count (([_u, _n] call _action) select 2) > 0
};
[[{ !([_u0] call bcombat_fnc_has_task) && { [_exposed, 1] call _ended } && { [_u3] call _ended } && { [_u4] call _ended } && { [_u5] call _ended } && { [_u9] call _ended } && { [_u10] call _ended } }, 30, 0.1] call BCT_waitUntil,
	format ["every action should end (R1 %1, R3 %2, R4 %3, R5 %4, R9 %5, R10 %6)", [_exposed, 1] call _action, [_u3] call _action, [_u4] call _action,
		[_u5] call _action, [_u9] call _action, [_u10] call _action]] call BCT_assertTrue;
removeMissionEventHandler ["EachFrame", _track];

([_exposed, 1] call _action) params ["_id1", "_legs1", "_close1"];
[count _legs1 >= 1 && { count _close1 == 1 }, format ["R1 at least one LEG and one CLOSE (%1 %2)", _legs1, _close1]] call BCT_assertTrue;
[(_close1 param [0, []]) param [3, ""], "arrived", "R1 arrived"] call BCT_assertEqual;
[(_close1 param [0, []]) param [8, -1], 1, "R1 the hit on the way is counted"] call BCT_assertEqual;
[_id1 != _id2, "R1 a second action of the same soldier has its own id"] call BCT_assertTrue;
[[{ count (["EFF", _id1] call _of) > 0 }, 6, 0.1] call BCT_waitUntil, "R1 the effect is written after its window"] call BCT_assertTrue;
private _eff1 = (["EFF", _id1] call _of) param [0, []];
[_eff1 param [3, -1], 1, format ["R1 protected at landing (%1)", _eff1]] call BCT_assertEqual;
[_eff1 param [4, -1], 1, format ["R1 protected after the window (%1)", _eff1]] call BCT_assertEqual;
[(_eff1 param [2, 0]) >= 3, "R1 the effect is read after 3 s"] call BCT_assertTrue;

([_u3] call _action) params ["", "_legs3", "_close3"];
[count _close3, 1, "R3 one CLOSE"] call BCT_assertEqual;
[(_close3 param [0, []]) param [3, ""] == "called off" && { ((_close3 select 0) select 4) in ["order replaced", "move order dropped", "stopped by another order"] },
	format ["R3 called off, with the order named (%1)", _close3]] call BCT_assertTrue;
[count _legs3 >= 1, "R3 was admitted before the order came"] call BCT_assertTrue;

([_u4] call _action) params ["", "", "_close4"];
[count _close4, 1, "R4 one CLOSE"] call BCT_assertEqual;
[(_close4 param [0, []]) param [3, ""], "dead", "R4 dead"] call BCT_assertEqual;

([_u5] call _action) params ["_id5", "_legs5", "_close5"];
[count ([_u5] call _opens), 1, "R5 one id"] call BCT_assertEqual;
[_legs5 apply { [_x select 3, _x select 4] }, [[1, "direct hop"], [2, "doMove"]], format ["R5 a hop, then a walk (%1)", _legs5]] call BCT_assertEqual;
[(_close5 param [0, []]) param [3, ""], "arrived", "R5 arrived"] call BCT_assertEqual;
private _body5 = (_close5 param [0, []]) param [5, [-1, -1, -1]];
// The watcher and the test read the same body in the same frame, or one frame apart.
if ((_body5 select [0, 3]) findIf { !(_x isEqualType 0) } >= 0) then {
	[format ["R5 the body's first 0.5 m and 2 m should be measured (%1)", _body5]] call BCT_fail;
} else {
	[_body5 select 1, BCT_actTrack select 4, 0.11, "R5 the first 0.5 m nearer agrees with the test's own track"] call BCT_assertNear;
	[_body5 select 2, BCT_actTrack select 5, 0.11, "R5 the first 2 m nearer agrees with the test's own track"] call BCT_assertNear;
	[(_body5 select 1) > 0 && { (_body5 select 2) > (_body5 select 1) }, format ["R5 the body's times are in order (%1)", _body5]] call BCT_assertTrue;
};

([_u9] call _action) params ["", "_legs9", "_close9"];
[count ([_u9] call _opens), 1, "R9 one id"] call BCT_assertEqual;
[(([_u9] call _opens) param [0, []]) select [4, 2], ["contact cover", "contact"], "R9 counted under the action it began as"] call BCT_assertEqual;
[_legs9 select { (_x select 4) == "taken over" } apply { _x select 6 }, ["incoming fire"], format ["R9 one LEG taken over, with the new trigger (%1)", _legs9]] call BCT_assertEqual;
[count _legs9 >= 2 && { count _close9 == 1 }, format ["R9 it went on to its own orders and one ending (%1 %2)", _legs9, _close9]] call BCT_assertTrue;

([_u10] call _action) params ["", "", "_close10"];
[(_close10 param [0, []]) select [3, 2], ["arrived", "holding"], "R10 a follower who arrives holds"] call BCT_assertEqual;

// ---------------------------------------------------------------- the end: counts and conservation
isNil { [_savedLevel, "suite"] call bcombat_fnc_action_set; };
private _end = (["END"] call _kind) param [0, []];
private _opened = ["OPEN"] call _kind;
private _closed = ["CLOSE"] call _kind;
[[_end param [3, -1], _end param [4, -1]], [count _opened, count _closed], "END counts the lines"] call BCT_assertEqual;
[count _opened, count _closed, "opened equals closed"] call BCT_assertEqual;
[_opened findIf { private _id = _x select 1; count (_closed select { (_x select 1) == _id }) != 1 } < 0, "every id is closed exactly once"] call BCT_assertTrue;
[_closed select { (_x select 4) == "no reason given" || { (_x select 3) == "open at end" } }, [], "no ending without a reason, none left open"] call BCT_assertEqual;
[bcombat_action_moves, [], "no open move is left"] call BCT_assertEqual;
if (_savedLevel == 0) then { [bcombat_action_pfh < 0, "no watcher is left"] call BCT_assertTrue; };
[_cleanup findIf { !isNil { _x getVariable "bcombat_action" } || { !isNil { _x getVariable "bcombat_action_pending" } } } < 0, "no record is left on a soldier"] call BCT_assertTrue;

// squad, trigger, answer -> [winner, count, sum of margins]
private _counts = createHashMap;
{
	_x params ["", "", "", "", "_squad", "_entries"];
	{
		// A window can end between two decisions: add up.
		private _key = [_squad, _x select 1, _x select 2];
		private _had = _counts getOrDefault [_key, ["", 0, 0]];
		_counts set [_key, [_x select 3, (_had select 1) + (_x select 4), (_had select 2) + (_x select 5)]];
	} forEach _entries;
} forEach (["WIN"] call _kind);
private _count = { params ["_u", "_answer"]; _counts getOrDefault [[netId group _u, "incoming fire", _answer], []] };
[[_exposed, "not looked"] call _count, ["locked", 1, 0], "R6 PATH locked is counted as not looked"] call BCT_assertEqual;
[count ([_open] call _opens), 0, "R7 no id without a choice"] call BCT_assertEqual;
[[_open, "nothing eligible"] call _count, ["press", 1, 0], "R7 no cover near is counted as nothing eligible"] call BCT_assertEqual;
[count ([_sheltered] call _opens), 0, "R8 no id without a choice"] call BCT_assertEqual;
[_margin8 >= 0, "R8 the fixture should score a cover that loses to staying"] call BCT_assertTrue;
private _lost = [_sheltered, "lost"] call _count;
[_lost select [0, 2], ["stay", 1], format ["R8 lost to stay (%1)", _lost]] call BCT_assertEqual;
[_lost param [2, -1], _margin8, 0.01, "R8 the margin is the one the comparison gave"] call BCT_assertNear;
// R2 and R1 both won. The hit on the way found him running.
[([_exposed, "won"] call _count) param [1, 0], 2, "R1 and R2 are counted as won"] call BCT_assertEqual;
[_counts getOrDefault [[netId group _exposed, "hit", "not looked"], []], ["running", 1, 0], "R1 a decision during the run is counted as not looked"] call BCT_assertEqual;

["bcombat_actionLine", _tap] call CBA_fnc_removeEventHandler;
BCT_actLines = nil;
BCT_actChoice = nil;
BCT_actTrack = nil;
bcombat_allow_initiative = _savedOwn select 2;
bcombat_allow_contact_cover = _savedOwn select 1;
bcombat_allow_halt_cover = _savedOwn select 0;
bcombat_allow_driven_movement = _savedHop;
bcombat_allow_steady_travel = _savedSteady;
bcombat_allow_smoke_grenades = _savedSmoke;
bcombat_cover_radius = _savedRadius;
bcombat_degradation_distance = _savedDetail;
bcombat_player_positions_until = -1;
[_cleanup] call BCT_cleanup;
{ deleteVehicle _x; } forEach [_wall, _wall5];
